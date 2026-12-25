#!/usr/bin/env python3
"""Runs the real UpdateManager (Settings > Updates) against a fake dynoshell-update.
usage: update_service_test.py [--python PY]

What this proves: at start the shell asks the status, reports "started fine" once after an update
and runs the daily check only when a day has passed and Check once a day is on; a ready update shows
the dot and is never installed by itself; Update now waits while the screen is locked or a full-screen
app is open and then runs once, detached; At next login only records the wish and the next start
installs it; Go back runs only for a listed version; a failing updater is shown. It does not prove the
real script (updater_test.py does that) or a real restart."""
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

EXPECTED_CHECKS = 18
# Warnings the failure steps cause on purpose; each must appear exactly once.
EXPECTED_WARNINGS = ()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="update-service-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "UpdateManager.qml.tmpl").read_text())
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

    print(f"{'FAIL' if problems else 'ok  '} update-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
