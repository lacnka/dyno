#!/usr/bin/env python3
"""The real Control Centre media card, compact and large: its parts on one grid.
usage: media_card_test.py [--python PY]

What this proves: the same inset on all four sides; the artwork, the text block and (compact) the
playback controls share one centre line; the progress bar is as far below the content as the inset;
nothing overlaps. It does not prove what a real cover looks like."""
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
STEPS = 3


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

    work = Path(tempfile.mkdtemp(prefix="media-card-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        template = (HERE / "MediaCard.qml.tmpl").read_text()
        (work / "Test.qml").write_text(template.replace("PREFS_PROPS", preference_lines()))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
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
    for name, r in steps.items():
        art, info, ctl, bar = r["art"], r["info"], r["controls"], r["progress"]
        inset = art["x"]
        sides = {"top": art["y"], "left": art["x"], "progress left": bar["x"],
                 "progress right": r["w"] - bar["x"] - bar["w"], "bottom": r["h"] - bar["y"] - bar["h"]}
        if not r["large"]:
            sides["controls right"] = r["w"] - ctl["x"] - ctl["w"]
        for side, value in sides.items():
            if abs(value - inset) > 0.5:
                problems.append(f"{name}: {side} inset {value}, expected {inset}")
        centre = art["y"] + art["h"] / 2
        parts = {"text": info} if r["large"] else {"text": info, "controls": ctl}
        for part, b in parts.items():
            if abs(b["y"] + b["h"] / 2 - centre) > 1:
                problems.append(f"{name}: {part} centre {b['y'] + b['h'] / 2}, artwork centre {centre}")
        content_bottom = (ctl["y"] + ctl["h"]) if r["large"] else (art["y"] + art["h"])
        gap = bar["y"] - content_bottom
        if abs(gap - inset) > 0.5:
            problems.append(f"{name}: progress bar {gap} px below the content, expected {inset}")
        if r["large"] and ctl["y"] < art["y"] + art["h"]:
            problems.append(f"{name}: the controls overlap the artwork")
        if info["x"] < art["x"] + art["w"] or (not r["large"] and info["x"] + info["w"] > ctl["x"]):
            problems.append(f"{name}: the text overlaps the artwork or the controls")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" media-card: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
