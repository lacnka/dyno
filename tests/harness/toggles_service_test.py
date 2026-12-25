#!/usr/bin/env python3
"""Runs the real QuickToggleManager (DND schedule, Caffeine auto-stop, stopping a recording) against a
fake system (stubs/Quickshell/Io). usage: toggles_service_test.py [--python PY]"""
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


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="toggles-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "TogglesService.qml.tmpl").read_text())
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

    expect("disabled-does-nothing", toggles=0, dndOn=False)
    expect("window-opens-turns-dnd-on", toggles=1)
    expect("settle-after-on", dndOn=True, dndEnabled=True, toggles=1, engaged=True)
    expect("window-closes-turns-dnd-off", toggles=2)
    expect("settle-after-off", dndOn=False, dndEnabled=False, toggles=2, engaged=False)
    expect("window-opens-with-manual-dnd", dndOn=True, toggles=2, engaged=False)
    expect("window-closes-keeps-manual-dnd", dndOn=True, toggles=2)
    expect("invalid-times-do-nothing", dndOn=False, toggles=2)
    expect("schedule-disabled-again", toggles=2)
    expect("restart-in-window", dndOn=True, engaged=True, toggles=3)
    expect("restart-knows-again", dndOn=True, dndEnabled=True, engaged=True, toggles=3)
    expect("restart-window-closes", dndOn=False, dndEnabled=False, engaged=False, toggles=4)
    expect("off-in-window-start", dndOn=True, engaged=True, toggles=5)
    expect("off-in-window", dndOn=False, dndEnabled=False, engaged=False, toggles=6)
    expect("mako-dnd-on", dndOn=True, dndEnabled=True, engaged=False, toggles=7)
    expect("mako-restarted", dndOn=True, dndEnabled=True, toggles=8)
    expect("mako-restarted-busy", dndOn=True, dndEnabled=True, toggles=9)
    expect("mako-dnd-off", dndOn=False, dndEnabled=False, toggles=10)
    expect("caffeine-no-auto-stop", caffeine=True, timerRunning=False)
    expect("caffeine-manual-off", caffeine=False, timerRunning=False)
    expect("caffeine-auto-stop-armed", caffeine=True, timerRunning=True, timerInterval=30 * 60 * 1000)
    expect("caffeine-auto-stop-fires", caffeine=False)
    expect("caffeine-manual-off-cancels-timer", caffeine=True, timerRunning=True)
    expect("caffeine-manual-off-done", caffeine=False, timerRunning=False)

    saved = "Recording saved Saved as recording-20261223-101500.mkv."
    forced = "Recording stopped The recorder did not finish by itself"
    expect("recording-starts", recActive=True, recStopping=False, sigs=[])
    expect("recording-stops-on-sigint", recActive=False, stoppingSeen=True, sigs=[2])
    if saved not in steps.get("recording-stops-on-sigint", {}).get("notice", ""):
        problems.append("recording-stops-on-sigint: no 'Recording saved' notice with the file name")
    expect("recording-starts-deaf", recActive=True, sigs=[])
    expect("recording-ignores-sigint-gets-sigterm", recActive=False, stoppingSeen=True, sigs=[2, 15])
    if forced not in steps.get("recording-ignores-sigint-gets-sigterm", {}).get("notice", ""):
        problems.append("recording-ignores-sigint-gets-sigterm: no forced-stop notice")
    expect("recording-starts-very-deaf", recActive=True, sigs=[])
    expect("recording-gets-sigkill", recActive=False, recStopping=False, sigs=[2, 15, 9])

    # With the microphone wf-recorder never stops by itself: it is ended without a warning.
    expect("recording-starts-with-mic", recActive=True, sigs=[])
    expect("recording-mic-stops", stoppingSeen=True)
    expect("recording-mic-ended", recActive=False, sigs=[2, 15, 9])
    if saved not in steps.get("recording-mic-ended", {}).get("notice", ""):
        problems.append("recording-mic-ended: no calm 'Recording saved' notice")

    # A forced stop is reported, never hidden: these warnings must appear, nothing else.
    expected = ["did not stop within", "ignored SIGTERM; ending it with SIGKILL"]
    for text in expected:
        if not any("Screen Recording" in w and text in w for w in warnings):
            problems.append(f"missing warning: {text}")
    warnings = [w for w in warnings if not ("Screen Recording" in w and any(t in w for t in expected))]

    total = 36
    if len(steps) != total:
        problems.append(f"only {len(steps)}/{total} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} toggles-service: {len(steps)}/{total} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
