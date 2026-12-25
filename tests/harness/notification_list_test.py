#!/usr/bin/env python3
"""Runs the real NotificationsPopup (the notification centre in the island) with a stand-in manager and checks how its
list is sized and where its edge mask is. usage: notification_list_test.py [--python PY]

What this proves: the panel is as tall as its rows plus the application headers
(no row cut off for a short list), the list gets a layer and an edge mask only when
it can scroll, and the fade at each edge grows with the scroll distance (none at the
start, full in the middle, none at the end), and the panel has the palette's surface colour. It does not prove how the mask looks
on a real compositor; that was checked by rendering."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
STEPS = 9


def preference_lines() -> str:
    shell = (PROJECT / "shell.qml").read_text()
    block = shell[shell.index("JsonAdapter {"):]
    props = re.findall(r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M)
    return "\n".join(f"        property {kind} {name}: {default}" for kind, name, default in props)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="notification-list-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        subprocess.run([sys.executable, "-I", str(HERE / "gen_mocks.py"), str(PROJECT), str(work / "mocks")],
                       check=True, stdout=subprocess.DEVNULL)
        template = (HERE / "NotificationList.qml.tmpl").read_text()
        (work / "Test.qml").write_text(template.replace("PREFS_PROPS", preference_lines()))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "40"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []
    tol = 0.6

    def get(name):
        record = steps.get(name)
        if record is None:
            problems.append(f"step '{name}' missing")
        return record

    for name in ("none", "one", "three-in-two-apps", "five-in-three-apps", "back-to-few"):
        r = get(name)
        if r is None:
            continue
        # The list shows everything it holds: nothing is cut off, so nothing scrolls.
        if r["content"] > r["viewport"] + 1:
            problems.append(f"{name}: content {r['content']} is taller than the viewport {r['viewport']} "
                            "(a row is cut off)")
        if r["maskActive"] or r["layered"]:
            problems.append(f"{name}: edge mask/layer is on although the list does not scroll")

    r = get("many-at-top")
    if r:
        if not (r["maskActive"] and r["layered"]):
            problems.append("many-at-top: the list scrolls but has no edge mask")
        if abs(r["topFade"]) > tol:
            problems.append(f"many-at-top: fade at the top {r['topFade']}, expected 0")
        if abs(r["bottomFade"] - r["fadeSize"]) > tol:
            problems.append(f"many-at-top: fade at the bottom {r['bottomFade']}, expected {r['fadeSize']}")
    before, after = get("many-in-middle"), get("one-away-in-middle")
    if before and after and (before["contentY"] < 50 or abs(after["contentY"] - before["contentY"]) > 1):
        problems.append(f"R75: one notification gone: the list moved from {before['contentY']} to {after['contentY']}")
    r = get("many-in-middle")
    if r:
        for side in ("topFade", "bottomFade"):
            if abs(r[side] - r["fadeSize"]) > tol:
                problems.append(f"many-in-middle: {side} {r[side]}, expected {r['fadeSize']}")
    r = get("many-at-end")
    if r:
        if abs(r["bottomFade"]) > tol:
            problems.append(f"many-at-end: fade at the bottom {r['bottomFade']}, expected 0")
        if abs(r["topFade"] - r["fadeSize"]) > tol:
            problems.append(f"many-at-end: fade at the top {r['topFade']}, expected {r['fadeSize']}")
    for name, r in steps.items():
        # The panel must be the palette's surface colour (it was black for every theme
        # because channels were read from a hex string).
        for got, want, channel in zip(r["panel_rgba"][:3], r["expected_rgb"], "rgb"):
            if abs(got - want) > 0.01:
                problems.append(f"{name}: panel {channel} is {got:.2f}, the palette surface has {want:.2f}")
                break
        if abs(r["panel_rgba"][3] - 1.0) > 0.01:
            problems.append(f"{name}: panel opacity {r['panel_rgba'][3]:.2f}, expected an opaque popup surface")
        # The newest notification carries two actions; both must reach its row.
        # (-1: scrolled to the end, the first row is not created.)
        if r["count"] > 0 and r["firstActions"] != 2 and not (name == "many-at-end" and r["firstActions"] == -1):
            problems.append(f"{name}: the first row has {r['firstActions']} actions, expected 2")
        # With nothing to show the popup says so and offers no Clear all.
        if (r["count"] == 0) != r["empty"]:
            problems.append(f"{name}: empty={r['empty']} with {r['count']} notifications")
        if r["clearAllVisible"] == (r["count"] == 0):
            problems.append(f"{name}: Clear all visible={r['clearAllVisible']} with {r['count']} notifications")
    for name, r in steps.items():
        if r["maskActive"] and abs(r["maskW"] - 0) < 0.5:
            problems.append(f"{name}: mask has no size")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" notification-list: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
