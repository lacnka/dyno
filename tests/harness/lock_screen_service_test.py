#!/usr/bin/env python3
"""Runs the real LockScreenManager, SystemActionsManager and lock surfaces against a stand-in
session lock, PAM stack and system (tests/harness/stubs) and checks the whole lock flow.
usage: lock_screen_service_test.py [--python PY]

What this proves: with the setting off, locking runs the configured command and never takes a
session lock; with it on, the lock is taken at once, the shell is told first, Hyprland is asked
to allow a lock restore and a state file remembers the lock; the lock animation runs and ends in
the locked phase; a wrong password keeps the lock, shows a message, shakes the field and gets
PAM ready again; a right password plays the unlock animation and only then releases the lock;
a password typed before the animation ends works; a hung, failed or refused check never unlocks;
the compositor ending or refusing the lock is handled; a restarted shell locks again from the
state file; without motion everything happens at once; the password never reaches a command
line, a log entry or a file.

It does not prove what Hyprland, PAM or the screen copy do on a real system, how the lock screen
looks (see the rendered screenshots), or keyboard focus under a real compositor."""
from __future__ import annotations

import argparse
import base64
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

# Every check in LockScreenService.qml.tmpl; a check that silently stops
# reporting fails the test.
EXPECTED_CHECKS = 147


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

    work = Path(tempfile.mkdtemp(prefix="lock-screen-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        # A real ~/.face (1x1 PNG) for the step that finds a picture.
        home = work / "home"
        home.mkdir()
        (home / ".face").write_bytes(base64.b64decode(
            "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="))
        qml = (HERE / "LockScreenService.qml.tmpl").read_text() \
            .replace("PREFS_PROPS", preference_lines()).replace("HOME_DIR", str(home))
        (work / "Test.qml").write_text(qml)
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings, done = [], [], False
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif "HARNESS_DONE" in line:
            done = True
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    # The refused-lock step must warn, once, and nothing else may.
    refused = [w for w in warnings if "The screen could not be locked" in w]
    # The stuck-island step must say it locked without waiting, once.
    stuck = [w for w in warnings if "did not settle in time" in w]
    # R37: a refused picture, a slow picture and a picture that cannot be shown
    # each say so, once (the last one also gets Qt's own line about the file).
    expected_once = {
        "a refused picture": "Could not take a picture of screen",
        "the slow picture": "copy of the screens took too long",
        "the broken picture": "picture of the screen could not be shown",
        "Qt, for the broken picture": "missing-picture.png",
        # R53: a power program that is not installed says so, once.
        "the missing power program": "could not be started (is it installed?)",
    }
    said = {name: [w for w in warnings if text in w] for name, text in expected_once.items()}
    expected = [w for lines in said.values() for w in lines]
    warnings = [w for w in warnings if w not in refused and w not in stuck and w not in expected]

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if len(refused) != 1:
        problems.append(f"the refused lock warned {len(refused)} times, expected once")
    if len(stuck) != 1:
        problems.append(f"the stuck island warned {len(stuck)} times, expected once")
    for name, lines in said.items():
        if len(lines) != 1:
            problems.append(f"{name} warned {len(lines)} times, expected once")
    if not done:
        problems.append("the scenario did not finish")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:220]}" for w in warnings]

    for problem in problems:
        print("  -", problem)
    passed = sum(1 for c in checks if c["ok"])
    print(f"{'FAIL' if problems else 'ok  '} lock-screen-service: {passed}/{len(checks)} checks")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
