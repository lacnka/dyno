#!/usr/bin/env python3
"""Runs the real NotificationManager with the real QuickToggleManager against a fake
Mako: banners, mute, Do Not Disturb (manual and scheduled).
usage: notification_service_test.py [--python PY]"""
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
TOTAL = 24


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
        (work / "Test.qml").write_text((HERE / "NotificationService.qml.tmpl").read_text())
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

    expect("startup-snapshot-is-silent", banner=False, history=0, arrived="")
    expect("normal-banner-without-dnd", banner=True, bannerId=1, history=1, arrived="Mail")
    # Ringtones (R63): a muted app makes no sound cue; Do Not Disturb is the sound service's call.
    expect("muted-app-is-not-heard", arrived="Mail", history=2)
    expect("close-banner", banner=False)
    expect("manual-dnd-on", dnd=True)
    # Do Not Disturb: no banner, but the history still collects it.
    expect("dnd-holds-banner-keeps-history", banner=False, history=3, arrived="Mail,Chat")
    # Critical notifications break through.
    expect("critical-breaks-through-dnd", banner=True, bannerId=4, history=4)
    expect("dnd-off", dnd=False, banner=False)
    expect("banner-before-dnd", banner=True, bannerId=5, history=5)
    # Turning Do Not Disturb on closes a banner that is already showing.
    expect("dnd-on-closes-visible-banner", dnd=True, banner=False)
    expect("dnd-off-again", dnd=False)
    # Scheduled Do Not Disturb behaves like manual.
    expect("schedule-window-opens", dnd=True)
    expect("scheduled-dnd-holds-banner", banner=False, history=6)
    # (The one earlier removal is the start-up clean-up while suppression was off.)
    expect("suppression-reasserted", modeAdds=2, modeRemoves=1)
    expect("suppression-off", modeAdds=2, modeRemoves=2)
    expect("suppression-off-stays-off", modeAdds=2, modeRemoves=2)
    before = steps.get("suppression-off-stays-off")
    if before:
        expect("own-notice-is-silent", arrived=before["arrived"], history=before["history"] + 1)
        expect("other-app-after-it-is-heard", arrived=before["arrived"] + ",Mail", history=before["history"] + 2)
    expect("replaced-shows-again", banner=True, bannerId=31, arrived="")
    expect("same-again-stays-closed", banner=False)
    expect("daemon-gone", history=0, started=0)
    expect("daemon-back", history=0, started=1, newAdds=2, modeFirst=True, banner=False)
    expect("first-of-new-daemon", history=1, started=1, banner=True, bannerId=1, arrived="Mail")

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} notification-service: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
