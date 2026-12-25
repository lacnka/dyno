#!/usr/bin/env python3
"""Runs the real PopupInputGrab against a stand-in for Quickshell's
HyprlandFocusGrab (stubs/Quickshell/Hyprland). usage: popup_grab_test.py [--python PY]

What this proves: the grab follows "a popup is open", a click outside (the
compositor clearing the grab) is reported once and only while a popup is open,
and the grab can start again. It does not prove what Hyprland does with the
protocol."""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="popup-grab-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "PopupGrab.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
            capture_output=True, text=True, timeout=90)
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

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record[key] != want:
                problems.append(f"{step}: {key} = {record[key]!r}, expected {want!r}")

    expect("idle-no-grab", grabbed=False, dismissals=0, windows=2)
    expect("popup-opens-grab-starts", grabbed=True, activations=1, dismissals=0)
    expect("popup-switch-keeps-grab", grabbed=True, activations=1, dismissals=0)
    expect("click-outside-dismisses", grabbed=False, dismissals=1)
    expect("shell-closes-popup", grabbed=False, dismissals=1)
    expect("second-click-is-ignored", dismissals=1)
    expect("reopen-grabs-again", grabbed=True, activations=2, dismissals=1)
    expect("exclusive-keyboard-clear-rearms", grabbed=True, activations=3, dismissals=1)
    expect("click-outside-after-rearm-dismisses", grabbed=False, dismissals=2)
    expect("own-close-releases", grabbed=False, dismissals=2)
    expect("late-clear-after-close-is-not-a-dismissal", dismissals=2)

    if len(steps) != 11:
        problems.append(f"{len(steps)}/11 steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" popup-grab: {len(steps)}/11 steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
