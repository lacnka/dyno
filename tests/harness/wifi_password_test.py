#!/usr/bin/env python3
"""R67: Enter in the Wi-Fi password field connects, like the Connect button.

Loads the real components/popup/controlCentre/WifiPasswordDialog.qml and sends real key presses: Enter with an empty
field sends nothing, Enter after typing sends the password, Enter while connecting does not send it twice.
usage: wifi_password_test.py [--python PY]"""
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
STEPS = ["empty-enter-sends-nothing", "enter-connects", "enter-while-connecting-waits", "a refused password says why", "typing clears it",
         "R75: the box grows with its content and leaves no empty strip", "R75: and the next refusal is shown as well"]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="wifi-password-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "WifiPassword.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
            capture_output=True, text=True, timeout=90)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    got, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            got[record["name"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []
    for name in STEPS:
        record = got.get(name)
        if record is None:
            problems.append(f"{name}: no result")
        elif not record["ok"]:
            problems.append(f"{name}: sent {record['detail']}")
        else:
            print(f"ok   {name}")
    problems += [f"warning: {w}" for w in warnings]

    passed = len(STEPS) - len([p for p in problems if not p.startswith("warning")])
    for p in problems:
        print("FAIL " + p)
    if problems or proc.returncode != 0:
        if proc.returncode != 0:
            print(proc.stdout[-1500:] + proc.stderr[-1500:])
        print(f"wifi password: {passed}/{len(STEPS)} ok")
        return 1
    print(f"wifi password: {len(STEPS)}/{len(STEPS)} ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
