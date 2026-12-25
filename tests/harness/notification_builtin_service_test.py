#!/usr/bin/env python3
"""Runs the real NotificationManager as the notification program itself, without Mako:
banners, actions, replacing, Do Not Disturb, what is kept.
usage: notification_builtin_service_test.py [--python PY]"""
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
TOTAL = 16


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="notif-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "NotificationBuiltin.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record[key] != want:
                problems.append(f"{step}: {key} = {record[key]!r}, expected {want!r}")

    expect("start", builtIn=True, count=0, banner=False, mako=0)
    expect("first-has-a-banner", banner=True, bannerId=1, count=1, heard="Mail", icon="org.mail.App")
    expect("actions", bannerId=2, actions="yes=Accept", icon="image://qsimage/7", heard="Mail,Chat")
    expect("action-invoked", invoked="yes")
    # An application that replaces its notification: shown again, without a sound.
    expect("replaced", banner=True, bannerId=1, bannerText="again", count=2, heard="Mail,Chat")
    expect("dnd-on", dnd=True, banner=False)
    expect("dnd-holds-banner", banner=False, count=3)
    expect("critical-breaks-through", banner=True, bannerId=4, count=4)
    expect("dnd-off", dnd=False, banner=False)
    expect("app-takes-it-back", count=3)
    expect("dismiss-one", ids="2,1", count=2)
    expect("transient-shown", banner=True, bannerId=5, count=3)
    expect("transient-gone", banner=False, count=2)
    expect("clear-all", count=0, banner=False)
    expect("from-before-a-reload", count=1, banner=False)
    # The oldest go, the urgent one stays. Mako was never asked for anything.
    expect("many", count=100, mako=0)

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} notification-builtin: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
