#!/usr/bin/env python3
"""Runs the real LanguageManager against a fake system.
usage: language_service_test.py [--python PY]

What this proves: the keyboard picture reads only the symbols files it needs (never a path),
the system language is changed through `localectl set-locale` with the whole set and no
password in the command, refusals are explained, fcitx5 is driven over busctl with whole-group
writes, and dictionaries are listed. It does not prove what real localed, polkit or fcitx5 do."""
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

EXPECTED_CHECKS = 21


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="language-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "LanguageService.qml.tmpl").read_text())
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

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    # Expected warnings: the missing symbols file, the refused locale and fcitx5 change.
    allowed = ("Unable to read keyboard symbols zz", "localectl set-locale failed", "localectl status")
    problems += [f"qt warning: {w[:200]}" for w in warnings if not any(a in w for a in allowed)]
    if not any("Unable to read keyboard symbols zz" in w for w in warnings):
        problems.append("the missing symbols file was not reported")

    print(f"{'FAIL' if problems else 'ok  '} language-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
