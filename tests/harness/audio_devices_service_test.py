#!/usr/bin/env python3
"""Runs the real AudioDevicesManager (Settings > Sound & Display devices) against a fake sound server.
usage: audio_devices_service_test.py [--python PY]

What this proves: devices, microphone and apps are read only while the page is open, once per burst of
`pactl subscribe` events; the default output and input, microphone level and mute and each app's volume
and mute are set with safe arguments, slider drags are coalesced, monitors are not microphones, an old or
missing pactl is explained, and a dying pactl subscribe is given up. Also: output volume, mute, port and
balance (a volume change keeps the balance), moving an app to another output, the test sound, the
microphone test (recorded, played back, removed), and the Dummy Output diagnosis with its fixes (turn a
card on, restart the user's PipeWire services), read only when there is no real output. It does not prove what PipeWire prints."""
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

EXPECTED_CHECKS = 29
# Warnings the failure steps cause on purpose; each must appear exactly once.
EXPECTED_WARNINGS = ("[Audio] Test sound failed:", "[Audio] Microphone test failed:")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="audio-devices-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "AudioDevicesService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "40"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings, gave_up = [], [], 0
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif "[Audio] pactl subscribe keeps stopping" in line:
            gave_up += 1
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
    if gave_up != 1:
        problems.append(f"the give-up warning was logged {gave_up} times, expected once")
    problems += [f"qt warning: {w[:200]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} audio-devices-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
