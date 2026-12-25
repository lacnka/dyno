#!/usr/bin/env python3
"""Drives the REAL shell.qml through what it does with windows (R71), against the stand-ins in
tests/harness/stubs. usage: shell_windows_test.py [--python PY]

What this proves: the window pill, the menu of a window (opened from the pill, from a title bar's
event and from the Settings window) and the Settings window as an ordinary window ask Hyprland for
the right things, keep what they should, and close as they should, with no QML warning.

It does not prove what Hyprland does with the Lua it gets: that was tried in real sessions."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shell_start_test import run_once  # noqa: E402

# Every check in ShellWindows.qml.tmpl; one that silently stops reporting fails the test.
EXPECTED_CHECKS = 47


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    return run_once(args.python, "1", "ShellWindows.qml.tmpl", EXPECTED_CHECKS, "shell-windows")


if __name__ == "__main__":
    sys.exit(main())
