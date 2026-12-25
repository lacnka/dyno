#!/usr/bin/env python3
"""Runs the real DisplayManager and NightLightManager (Settings > Display) against a fake Hyprland and hyprsunset.
usage: display_service_test.py [--python PY]

What this proves: displays are read only while the page is open (and on monitor events then); a change is
applied with hl.monitor Lua, stored, and written to monitors.lua; risky changes ask "Keep these settings?" and go
back by themselves; moving is applied at once; the last display cannot be switched off; a refused change is
explained; a config reload and the start apply the stored displays again; Reset reloads Hyprland. The night light
starts its own hyprsunset only when none runs, drives the user's own one through its socket otherwise, coalesces
a warmth drag, says when hyprsunset is missing, and follows a schedule. It does not prove what a real
Hyprland or hyprsunset does with the Lua."""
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

EXPECTED_CHECKS = 40
# Warnings the failure steps cause on purpose; each must appear exactly once.
# Each "missing hyprsunset" step (exit 127, and one that cannot start at all) says so once.
EXPECTED_WARNINGS = {"[NightLight] hyprsunset is not installed": 2}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="display-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "DisplayService.qml.tmpl").read_text())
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
        if len(seen) != EXPECTED_WARNINGS[expected]:
            print(f"FAIL: the warning {expected!r} was logged {len(seen)} times, expected {EXPECTED_WARNINGS[expected]}")
            return 1
    warnings = [w for w in warnings if not any(e in w for e in EXPECTED_WARNINGS)]

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:200]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} display-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
