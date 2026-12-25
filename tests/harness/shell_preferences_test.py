#!/usr/bin/env python3
"""Starts the REAL shell.qml where settings are stored already, against the stand-ins in
tests/harness/stubs. usage: shell_preferences_test.py [--python PY]

What this proves: at a start Hyprland is told what is stored, once, and is not reloaded (R75: the
defaults were applied first, which switched every screen twice at each login); a settings file that
is damaged is left alone together with the files for Hyprland; an empty one is filled.

It does not prove when a real FileView has read its file."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shell_start_test import run_once  # noqa: E402

# Every check in ShellPreferences.qml.tmpl; one that silently stops reporting fails the test.
EXPECTED_CHECKS = 11


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    return run_once(args.python, "1", "ShellPreferences.qml.tmpl", EXPECTED_CHECKS, "shell-preferences")


if __name__ == "__main__":
    sys.exit(main())
