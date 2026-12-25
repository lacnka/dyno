#!/usr/bin/env python3
"""Starts the REAL shell.qml against stand-ins for Quickshell and the system (tests/harness/stubs)
and drives it like `qs ipc call` would. usage: shell_start_test.py [--python PY]

What this proves: shell.qml and everything it creates compile and start with no QML error or
warning (a wrong id, property or type in shell.qml is caught here, which no other test loads);
the first run writes the settings file with the defaults (the lock screen on); every popup opens
and closes through IPC; Settings opens and closes; a changed preference is saved; Control Centre
> Lock closes the island first and then locks; a wrong password keeps the lock and the right one
unlocks; the password is never written anywhere. A second run does it all at display scale 1.25
while every window keeps moving between scale 1.25 and 1.0 (R48: a scale change crashed the shell).

It does not prove what Quickshell, Hyprland, PAM or the other programs do on a real system (the
stand-ins are written from Quickshell's source), how anything looks, or real input focus."""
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

# Every check in ShellStart.qml.tmpl; a check that silently stops reporting fails the test.
EXPECTED_CHECKS = 60

# The only warning allowed: the weather popup's fetch fails because the test is offline on
# purpose (shell_runner.py routes every request to a closed local port).
ALLOWED_WARNINGS = ("[Weather] Network connection failed.",)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    # Once at scale 1, once at a fractional display scale while every window
    # keeps moving between scales (R48: a scale change crashed Quickshell).
    failed = 0
    for scale in ("1", "1.25"):
        failed += run_once(args.python, scale)
    return 1 if failed else 0


def run_once(python: str, scale: str, template: str = "ShellStart.qml.tmpl", expected: int = EXPECTED_CHECKS, title: str = "shell-start") -> int:
    work = Path(tempfile.mkdtemp(prefix="shell-start-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / template).read_text())
        proc = subprocess.run(
            [python, str(HERE / "shell_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "120"],
            capture_output=True, text=True, timeout=240,
            env={**os.environ, "SHELL_TEST_SCALE": scale})
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings, done = [], [], False
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif "HARNESS_DONE" in line:
            done = True
        elif line.startswith(("W|", "C|", "E|", "F|")):
            if not any(allowed in line for allowed in ALLOWED_WARNINGS):
                warnings.append(line)

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != expected:
        problems.append(f"{len(checks)} checks reported, expected {expected}")
    if not done:
        problems.append("the scenario did not finish")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:300]}" for w in warnings]

    passed = sum(1 for c in checks if c["ok"])
    if problems:
        print(f"FAIL {title} (scale {scale}): {passed}/{len(checks)} checks")
        for problem in problems:
            print("  - " + problem)
        return 1

    print(f"ok   {title} (scale {scale}): {passed}/{len(checks)} checks, no Qt warnings")
    return 0


if __name__ == "__main__":
    sys.exit(main())
