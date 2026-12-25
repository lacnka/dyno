#!/usr/bin/env python3
"""Drives the REAL shell.qml through what a person does with its popups (R75), against the stand-ins in
tests/harness/stubs. usage: shell_popups_test.py [--python PY]

What this proves: Escape stops a command before it closes Spotlight; a lock does not wait for a
banner; a timer that rings can be stopped while a popup is open; a click inside a question does not
cancel it; the list of networks asks for a password, sends it and says what went wrong; small
touchpad steps add up; popups fit on a low screen; all with no QML warning.

It does not prove what a real touchpad sends."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shell_start_test import run_once  # noqa: E402

# Every check in ShellPopups.qml.tmpl; one that silently stops reporting fails the test.
EXPECTED_CHECKS = 41


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    return run_once(args.python, "1", "ShellPopups.qml.tmpl", EXPECTED_CHECKS, "shell-popups")


if __name__ == "__main__":
    sys.exit(main())
