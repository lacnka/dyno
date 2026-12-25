#!/usr/bin/env python3
"""Runs the real PowerManager against a stand-in UPower and checks chargeMode, which decides
what the idle Island shows next to the clock (bolt, dot or nothing).
usage: power_service_test.py [--python PY]

What this proves: every UPower state maps to the right mode, a missing or not-ready battery
shows nothing, and the mode follows changes. It does not prove what real UPower reports for
a given laptop or charger."""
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

EXPECTED = [
    ("no-battery", ""),
    ("charging", "charging"),
    ("discharging", ""),
    ("fully-charged", "plugged"),
    ("pending-charge", "plugged"),
    ("pending-discharge", ""),
    ("empty", ""),
    ("unknown", ""),
    ("charging-again", "charging"),
    ("device-not-ready", ""),
    ("device-ready-again", "charging"),
    ("unplugged-while-shown", ""),
    ("device-removed", ""),
]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="power-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "PowerService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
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
    for label, want in EXPECTED:
        record = steps.get(label)
        if record is None:
            problems.append(f"step '{label}' missing")
        elif record["mode"] != want:
            problems.append(f"{label}: chargeMode {record['mode']!r}, expected {want!r}")

    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} power-service: {len(steps)}/{len(EXPECTED)} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
