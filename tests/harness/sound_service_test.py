#!/usr/bin/env python3
"""Runs the real SoundManager (Ringtones) and SoundEvents with fake players and a movable clock.
usage: sound_service_test.py [--python PY]

What this proves: each event plays the chosen pack's sound with pw-play at the set volume, an app's
own tone wins, Do Not Disturb and full screen keep ordinary sounds quiet but not alarms and timers,
USB plugs ring and the udev watcher runs only while wanted, interface taps are off until turned on and never pile up, a preview plays whatever the quiet rules,
one preview plays at a time and can be stopped, alarms and timers ring the default ringtone, a ringtone is never used for a notification,
an alarm repeats, starts soft and grows louder, stops only for its own key and stops by itself after
the set minutes, paplay is used without pw-play, and a failing or missing player is shown as a problem;
the real SoundEvents turns each event of the shell into its sound, and the first reads after the start into none.
It does not prove that a real speaker makes a sound."""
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

EXPECTED_CHECKS = 38
# Warnings the failure steps cause on purpose; each must appear exactly once.
EXPECTED_WARNINGS = ()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="sound-service-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "SoundManager.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "40"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings = [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)
    for expected in EXPECTED_WARNINGS:
        seen = [w for w in warnings if expected in w]
        if len(seen) != 1:
            print(f"FAIL: the warning {expected!r} was logged {len(seen)} times, expected once")
            return 1
    warnings = [w for w in warnings if not any(e in w for e in EXPECTED_WARNINGS)]

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:200]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} sound-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
