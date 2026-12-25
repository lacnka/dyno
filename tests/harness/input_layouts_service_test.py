#!/usr/bin/env python3
"""Runs the real InputManager layout functions (add, remove, move) against a fake system.
usage: input_layouts_service_test.py [--python PY]

What this proves: the new layout list is written to input.lua, the last layout cannot be removed,
unknown or unsafe codes are refused, a second change during a running one is refused, and a failed
write is reported and does not lock the page. It does not prove what a real Hyprland does."""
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

EXPECTED_CHECKS = 36


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="input-layouts-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "InputLayoutsService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings = [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    # The failing-write step must log exactly one warning; any other warning is a problem.
    expected = [w for w in warnings if "Failed to change keyboard layouts" in w]
    if len(expected) != 1:
        problems.append(f"expected one 'Failed to change keyboard layouts' warning, saw {len(expected)}")
    # The missing-rules-file step must log exactly one warning too.
    unreadable = [w for w in warnings if "Unable to read /nowhere/evdev.xml" in w]
    if len(unreadable) != 1:
        problems.append(f"expected one 'Unable to read' warning, saw {len(unreadable)}")
    problems += [f"qt warning: {w[:200]}" for w in warnings if w not in expected and w not in unreadable]

    print(f"{'FAIL' if problems else 'ok  '} input-layouts-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
