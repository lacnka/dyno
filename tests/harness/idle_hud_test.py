#!/usr/bin/env python3
"""Runs the real SystemLevelsManager and IdleTransientManager (the volume and
brightness HUD) against a fake system (stubs/Quickshell/Io). R57: no HUD at
login or when the sound output switches; a HUD for each real change.
usage: idle_hud_test.py [--python PY]"""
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
TOTAL = 10


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="idle-hud-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "IdleHud.qml.tmpl").read_text())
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
        elif line.startswith(("W|", "C|", "E|", "F|")) and "[Levels]" not in line:
            warnings.append(line)

    problems = []

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record.get(key) != want:
                problems.append(f"{step}: {key} = {record.get(key)!r}, expected {want!r}")

    expect("boot", armed=True, available=False, shows=[])
    # The login bug: the late first reading popped the volume HUD.
    expect("pipewire-up", available=True, volume=67, shows=[])
    expect("wireplumber-restore", volume=50, shows=[])
    expect("volume-key", volume=60, shows=["volume:60%"])
    expect("volume-key-again", volume=65, shows=["volume:60%", "volume:65%"])
    # Switching the output is not a change you made.
    expect("headphones", volume=20, shows=["volume:60%", "volume:65%"])
    expect("headphones-settle", volume=22, shows=["volume:60%", "volume:65%"])
    # R67: the new device's own volume is marked as part of the switch (no volume tick); a key press is not.
    expect("headphones-settle", fromSwitch=True)
    expect("headphones-key", fromSwitch=False)
    expect("volume-key", fromSwitch=False)
    expect("headphones-key", volume=30, shows=["volume:60%", "volume:65%", "volume:30%"])
    expect("slider", volume=40)
    slider = steps.get("slider", {}).get("shows", [])
    if slider[-1:] != ["volume:40%"]:
        problems.append(f"slider: the HUD did not show 40% ({slider})")
    brightness = steps.get("brightness-key", {}).get("shows", [])
    if brightness[-1:] != ["brightness:70%"]:
        problems.append(f"brightness-key: the HUD did not show 70% ({brightness})")

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} idle-hud: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
