#!/usr/bin/env python3
"""Runs the real SystemLevelsManager (volume, brightness, DDC/CI external
monitors) against a fake system (stubs/Quickshell/Io). usage: levels_service_test.py [--python PY]"""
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
TOTAL = 65


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="levels-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "LevelsService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings, refused, volume_warnings = {}, [], [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif "REFUSED " in line:
            refused.append(line.split("REFUSED ", 1)[1].strip())
        elif "[Levels] The volume cannot be read" in line:
            volume_warnings.append(line)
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

    expect("laptop-with-monitor-discovered", available=True, internal=True, externals=2, brightness=50, volume=45)
    # One value reaches the panel and both monitors (255-step monitor is scaled).
    expect("one-slider-sets-every-screen", panel=70, monitor6=70, monitor9=179, panelSets=1, ddcSets=1)
    # Bursts coalesce: first value runs, the newest follows, the middle one is dropped.
    expect("burst-held", panelSets=2, ddcSets=2, panel=70)
    expect("burst-released", panel=30, monitor6=30, panelSets=3, ddcSets=3, brightness=30)
    expect("below-minimum-is-clamped", panel=5, monitor6=5, brightness=5)
    expect("volume-burst-held", volumeSets=1, volume=60)
    expect("volume-burst-released", volumeSets=2, wpctlVolume=60, volume=60)
    expect("desktop-monitors-only", available=True, internal=False, externals=1, brightness=35)
    expect("desktop-set", panelSets=0, ddcSets=1, monitor6=80)
    expect("laptop-without-ddcutil", available=True, externals=0, brightness=5)
    expect("laptop-set", panel=65, panelSets=1, ddcSets=0)
    expect("nothing-controllable", available=False, internal=False, externals=0)
    expect("nothing-set-refused", panelSets=0, ddcSets=0)
    # P1: events replace the 2 s poll. Volume is read once at start and then only
    # after a sink event; brightness (no event source) is polled slowly.
    start, quiet = steps.get("events-start", {}), steps.get("events-quiet", {})
    expect("events-start", pactlLive=True, pactlStarts=1, pactlRunning=1)
    if quiet and start:
        if quiet["volumeReads"] != start["volumeReads"]:
            problems.append(f"volume was polled while pactl was live ({start['volumeReads']} -> {quiet['volumeReads']})")
        if quiet["brightnessReads"] <= start["brightnessReads"]:
            problems.append("brightness was not re-read by the slow poll")
    ignored, burst = steps.get("stream-event-ignored", {}), steps.get("sink-burst-reads-once", {})
    if ignored and quiet and ignored["volumeReads"] != quiet["volumeReads"]:
        problems.append("a sink-input event caused a volume read")
    expect("stream-event-ignored", volume=60)
    expect("sink-burst-reads-once", volume=30)
    if burst and ignored and burst["volumeReads"] != ignored["volumeReads"] + 1:
        problems.append(f"4 sink events caused {burst['volumeReads'] - ignored['volumeReads']} volume reads, expected 1")
    expect("pactl-dies-and-restarts", pactlStarts=2, pactlRunning=1, pactlLive=True)
    expect("monitoring-off-stops-events", pactlRunning=0, pactlLive=False)
    off, off_quiet = steps.get("monitoring-off-stops-events", {}), steps.get("monitoring-off-quiet", {})
    if off and off_quiet and (off["volumeReads"], off["brightnessReads"]) != (off_quiet["volumeReads"], off_quiet["brightnessReads"]):
        problems.append("reads continued after monitoring was switched off")
    # A missing pactl backs off, gives up after 4 tries and falls back to polling volume.
    expect("pactl-missing", pactlAbandoned=True, pactlStarts=4, pactlLive=False)
    missing, polled = steps.get("pactl-missing", {}), steps.get("pactl-missing-polls-volume", {})
    if missing and polled and polled["volumeReads"] <= missing["volumeReads"]:
        problems.append("volume was not polled after pactl was abandoned")
    expect("pactl-missing-polls-volume", pactlStarts=4)
    # R53: with backlight events the brightness is not polled; a burst of
    # change events reads it once; monitoring off stops udevadm.
    bs, bq = steps.get("backlight-events-start", {}), steps.get("backlight-events-quiet", {})
    bc = steps.get("backlight-change-reads-once", {})
    expect("backlight-events-start", backlightLive=True, udevRunning=1, internal=True)
    if bs and bq and bq["brightnessReads"] != bs["brightnessReads"]:
        problems.append(f"brightness was polled while backlight events were live ({bs['brightnessReads']} -> {bq['brightnessReads']})")
    if bq and bc and bc["brightnessReads"] != bq["brightnessReads"] + 1:
        problems.append(f"3 backlight events caused {bc['brightnessReads'] - bq['brightnessReads']} reads, expected 1")
    expect("backlight-change-reads-once", brightness=42)
    expect("backlight-events-off", udevRunning=0, backlightLive=False)
    # No backlight: nothing to poll for brightness.
    nb, nbq = steps.get("no-backlight-start", {}), steps.get("no-backlight-not-polled", {})
    expect("no-backlight-start", internal=False)
    if nb and nbq and nbq["brightnessReads"] != nb["brightnessReads"]:
        problems.append("brightness kept being polled without a backlight")
    if refused[:1] != ["false"]:
        problems.append(f"setBrightness with nothing controllable returned {refused[:1]!r}, expected ['false']")

    # R37: a volume that cannot be read says why (once), is tried again while
    # the Control Centre is open, and comes back by itself.
    expect("volume-unreadable", volumeAvailable=False,
           volumeProblem="Translate ID error: '@DEFAULT_AUDIO_SINK@' is not a valid ID (exit code 1)")
    bad, retried = steps.get("volume-unreadable", {}), steps.get("volume-unreadable-retried", {})
    if bad and retried and retried["volumeReads"] <= bad["volumeReads"]:
        problems.append("an unreadable volume was not tried again while monitoring")
    if refused[1:2] != ["false"]:
        problems.append(f"setVolume without a readable volume returned {refused[1:2]!r}, expected ['false']")
    expect("volume-unreadable-retried", volumeSets=0)
    expect("volume-readable-again", volumeAvailable=True, volume=55, volumeProblem="", pactlLive=True)
    again, settled = steps.get("volume-readable-again", {}), steps.get("volume-readable-not-polled", {})
    if again and settled and settled["volumeReads"] != again["volumeReads"]:
        problems.append("the volume kept being polled after it came back (pactl is live)")
    closed, closed_quiet = steps.get("volume-unreadable-closed", {}), steps.get("volume-unreadable-closed-quiet", {})
    expect("volume-unreadable-closed", volumeAvailable=False, volumeProblem="PipeWire is not running (exit code 1)")
    if closed and closed_quiet and closed_quiet["volumeReads"] != closed["volumeReads"]:
        problems.append("an unreadable volume was polled while the Control Centre was closed")
    expect("one-screen", externals=0)
    expect("monitor-connected", externals=1, brightness=40)
    expect("shown-again-at-once", externals=1)
    expect("shown-a-minute-later", externals=0)
    expect("pactl-broken-at-login", pactlLive=False, pactlAbandoned=True)
    expect("pactl-works-again", pactlLive=True, pactlAbandoned=False)

    # R78: the keys move each screen from where it is; one can be set alone.
    expect("keys-start", levels="panel=50 6=40 9=50", brightness=50, screen="panel", unreachable="")
    expect("key-moves-every-screen", levels="panel=55 6=45 9=55", panel=55, monitor6=45, monitor9=140, brightness=55)
    expect("one-screen-alone", levels="panel=55 6=98 9=55", monitor6=98, panel=55, monitor9=140, panelSets=1, ddcSets=2)
    expect("key-stops-at-the-end", levels="panel=60 6=100 9=60", monitor6=100, panel=60)
    if refused[2:3] != ["false"]:
        problems.append(f"setting a screen that is not there returned {refused[2:3]!r}, expected ['false']")
    # (The panel's six steps were added up while its level was read: one set.)
    expect("held-key", levels="panel=30 6=70 9=30", panel=60, monitor6=100, panelSets=3, ddcSets=4)
    expect("held-key-released", panel=30, monitor6=70, monitor9=77, panelSets=3, ddcSets=5)
    # A step starts from what the panel really has.
    expect("key-after-another-program", levels="panel=25 6=75 9=35", panel=25)
    expect("key-back", levels="panel=55 6=65 9=25", panel=55, monitor6=65)
    # A laptop whose own screen is off shows and moves the level of the monitor.
    expect("panel-off", levels="6=80", brightness=80, screen="6")
    expect("panel-off-key", levels="6=75", brightness=75, monitor6=75)
    # What was asked for while ddcutil was looking reaches the monitor it finds.
    expect("key-while-looking", levels="6=50", monitor6=50)
    expect("slider-while-looking", levels="6=35", monitor6=35)
    # ddcutil talks to every cable: once for the screens that are there.
    expect("only-the-built-in-screen", detects=0, unreachable="")
    expect("asked-once", detects=1, levelReads=1, externals=1)
    expect("own-screen-goes-off", detects=1, levelReads=1, externals=1)
    expect("same-screens-again", detects=1, levelReads=1, externals=1)
    expect("a-minute-later-only-the-level", detects=1, levelReads=2, levels="6=65")
    expect("unplugged", detects=1, externals=0)
    expect("plugged-in-again", detects=2, externals=1)
    expect("another-bus", detects=3, externals=1, screen="panel")
    silent = steps.get("silent-monitor", {}).get("unreachable", "")
    if not silent.startswith("HDMI-A-1: It does not answer. Turn on DDC/CI") or "|" in silent:
        problems.append(f"silent-monitor: {silent!r}")
    for step, words in (("monitor-without-brightness", "DP-1: It answers, but"), ("module-not-loaded", "i2c-dev) is not loaded"), ("ddcutil-missing", "DP-1: Install ddcutil")):
        said = steps.get(step, {}).get("unreachable", "")
        if words not in said:
            problems.append(f"{step}: {said!r} does not say {words!r}")
        expect(step, available=True, externals=0)
    # Logged when the reason changes, not on every retry: two reasons, two lines.
    if len(volume_warnings) != 2:
        problems.append(f"expected 2 volume warnings (one per reason), got {len(volume_warnings)}: {volume_warnings}")

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} levels-service: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
