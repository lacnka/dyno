#!/usr/bin/env python3
"""Runs the real KeybindingsManager against a fake Hyprland and a fake FileView.
usage: keybindings_service_test.py [--python PY]

What this proves: shortcuts are bound exactly once (also when the shell learns them after
Hyprland already loaded keybinds.lua, after a reload, and when two actions swap keys); a failing
hyprctl stops the queue, is reported, and the next change re-applies everything (including
removals made while it was broken); a hyprctl that never answers is given up on and does not
block later changes; "Use suggested" keeps custom shortcuts and skips keys the person's Hyprland
config uses; a clash asks before it takes keys; while a field listens Hyprland is put into the
capture submap (defined once per config load) and leaves it on endCapture, Escape, a reload, the
watchdog, and at the next start after a stop in the middle of a capture. It does not prove what a real
Hyprland prints or does: the fake follows the documented reply ("ok" or the Lua error)."""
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
STEPS = 51


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="keybindings-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "KeybindingsService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, order, warnings = {}, [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
            order.append(record["label"])
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def get(name):
        record = steps.get(name)
        if record is None:
            problems.append(f"step '{name}' missing")
        return record

    def binds(name, want):
        r = get(name)
        if r and r["binds"] != want:
            problems.append(f"{name}: binds {r['binds']}, expected {want}")
        return r

    def prev_calls(name):
        index = order.index(name) if name in order else 0
        return steps[order[index - 1]]["calls"] if index > 0 else 0

    r = get("not-ready-sends-nothing")
    if r:
        if r["calls"] != 0 or r["binds"] != {} or r["writes"] != 0:
            problems.append(f"not-ready: calls={r['calls']} binds={r['binds']} writes={r['writes']}, expected nothing")
        if r["bindings"] != {"spotlight": "SUPER+space"}:
            problems.append(f"not-ready: the shortcut was not stored: {r['bindings']}")

    r = binds("ready-binds-once", {"SUPER + space": 1})
    if r and 'hl.bind("SUPER + space"' not in r["file"]:
        problems.append("ready: keybinds.lua was not written")

    r = binds("loaded-file-is-not-bound-again", {"SUPER + space": 1})
    if r and r["cmds"]["SUPER + space"] != ["from custom.lua"]:
        problems.append(f"loaded: what custom.lua bound was replaced: {r['cmds']}")
    r = binds("retry-binds-in-any-case", {"SUPER + space": 1})
    if r and "toggle spotlight" not in r["cmds"]["SUPER + space"][0]:
        problems.append(f"retry: nothing was bound: {r['cmds']}")

    binds("late-load-does-not-double-bind", {"SUPER + C": 1})      # old code left 2 binds
    binds("edit-moves-the-key", {"SUPER + SHIFT + C": 1})
    binds("swap-keeps-one-bind-each", {"SUPER + SHIFT + C": 1, "SUPER + N": 1, "SUPER + M": 1})
    r = binds("swapped", {"SUPER + SHIFT + C": 1, "SUPER + N": 1, "SUPER + M": 1})
    if r:
        if "toggles dnd" not in r["cmds"]["SUPER + M"][0] or "toggles caffeine" not in r["cmds"]["SUPER + N"][0]:
            problems.append(f"swapped: keys point at the wrong actions: {r['cmds']}")

    r = get("clash-asks")
    if r:
        if r["isError"] or "already used by Caffeine. Move it to Weather?" not in r["status"]:
            problems.append(f"clash-asks: status {r['status']!r}")
        if not r["pending"] or r["pending"].get("kind") != "action" or r["pending"].get("id") != "weather":
            problems.append(f"clash-asks: pending {r['pending']}")
        if r["calls"] != prev_calls("clash-asks"):
            problems.append("clash-asks: an unconfirmed shortcut still reached hyprctl")
    r = get("clash-cancelled")
    if r and (r["pending"] is not None or r["status"] != "" or "weather" in r["bindings"]):
        problems.append(f"clash-cancelled: pending={r['pending']} status={r['status']!r} bindings={r['bindings']}")

    r = get("failure-stops-and-remembers")
    if r:
        if not (r["isError"] and "boom" in r["status"] and r["needsResync"]):
            problems.append(f"failure: status {r['status']!r} isError={r['isError']} needsResync={r['needsResync']}")
        if r["queue"] != 0 or r["busy"]:
            problems.append("failure: the queue was not dropped")
        if r["calls"] != prev_calls("failure-stops-and-remembers") + 1:
            problems.append(f"failure: {r['calls'] - prev_calls('failure-stops-and-remembers')} hyprctl calls, expected 1")
        if r["bindings"].get("calendar") != "SUPER+K" or r["bindings"].get("weather") != "SUPER+W":
            problems.append("failure: the shortcuts were not saved")

    full = {"SUPER + SHIFT + C": 1, "SUPER + M": 1, "SUPER + N": 1, "SUPER + K": 1, "SUPER + W": 1, "SUPER + P": 1}
    r = binds("recovers-with-a-full-resync", full)
    if r and (r["needsResync"] or r["isError"] or r["status"] != "Shortcuts applied."):
        problems.append(f"recovers: status {r['status']!r} needsResync={r['needsResync']}")

    r = get("removal-while-broken-is-not-lost")
    if r and not (r["needsResync"] and "SUPER + P" in r["binds"]):
        problems.append("removal-while-broken: expected the failed unbind to leave SUPER+P bound and needsResync set")
    binds("clear-all-after-failure", {})        # the resync unbinds everything this session touched
    r = get("clear-all-after-failure")
    if r and r["needsResync"]:
        problems.append("clear-all-after-failure: still needs a resync")
    r = binds("question-outlives-a-resync", {"SUPER + K": 1})
    if r and (not r["pending"] or r["needsResync"] or "Calendar" not in r["status"]):
        problems.append(f"question: pending={r['pending']} status={r['status']!r} needsResync={r['needsResync']}")
    r = get("failure-ends-the-question")
    if r and (r["pending"] or not r["isError"] or not r["needsResync"]):
        problems.append(f"question-failure: pending={r['pending']} status={r['status']!r}")
    binds("clear-all-after-question", {})

    r = get("hang-is-given-up")
    if r:
        if not (r["isError"] and "did not answer" in r["status"] and r["needsResync"]):
            problems.append(f"hang: status {r['status']!r} needsResync={r['needsResync']}")
        if r["busy"] or r["queue"] != 0:
            problems.append("hang: the manager is still blocked by the call that never answered")
    binds("retry-after-hang", {"SUPER + space": 1})
    r = get("retry-after-hang")
    if r and (r["needsResync"] or r["isError"]):
        problems.append(f"retry-after-hang: status {r['status']!r}")

    binds("reload-rebinds-once", {"SUPER + space": 1})
    r = get("other-events-ignored")
    if r and r["calls"] != prev_calls("other-events-ignored"):
        problems.append("other-events: an unrelated Hyprland event caused hyprctl calls")
    binds("reload-while-a-call-is-running", {"SUPER + space": 1})

    # A terminal and the media keys (1.4.0); Play also takes Pause.
    system = {"SUPER + Return": 1, **{f"XF86{k}": 1 for k in (
        "AudioRaiseVolume", "AudioLowerVolume", "AudioMute", "AudioMicMute", "MonBrightnessUp", "MonBrightnessDown",
        "AudioPlay", "AudioPause", "AudioNext", "AudioPrev")}}
    r = binds("suggested-keeps-custom-shortcuts",
              {"SUPER + K": 1, "SUPER + space": 1, "SUPER + C": 1, "SUPER + D": 1, "SUPER + period": 1, **system})
    if r:
        if r["bindings"].get("calendar") != "SUPER+K":
            problems.append(f"suggested: the custom Calendar shortcut was lost: {r['bindings']}")
        if r["status"] != "Suggested shortcuts applied.":
            problems.append(f"suggested: status {r['status']!r}")

    cap = "dynoshell-capture"
    r = get("capture-begins")
    if r:
        if r["submap"] != cap or not r["paused"] or r["captureId"] != "weather":
            problems.append(f"capture-begins: submap={r['submap']!r} paused={r['paused']} id={r['captureId']!r}")
        if r["submaps"].get(cap) != 1 or not r["defined"]:
            problems.append(f"capture-begins: submap defined {r['submaps']} defined={r['defined']}")
        if r["foreign"] != {"SUPER+Q": "killactive"}:
            problems.append(f"capture-begins: the person's binds were not read: {r['foreign']}")
    r = get("user-bind-asks")
    if r:
        if not r["pending"] or r["pending"].get("kind") != "hyprland" or "your Hyprland config (killactive)" not in r["status"]:
            problems.append(f"user-bind-asks: pending={r['pending']} status={r['status']!r}")
        if "weather" in r["bindings"] or r["calls"] != prev_calls("user-bind-asks"):
            problems.append("user-bind-asks: the key was taken without asking")
    r = binds("user-bind-confirmed", {"SUPER + Q": 1, "SUPER + space": 1, "SUPER + C": 1, "SUPER + D": 1,
                                      "SUPER + period": 1, "SUPER + K": 1, **system})
    if r and (r["bindings"].get("weather") != "SUPER+Q" or r["pending"] is not None or "now belongs" not in r["status"]):
        problems.append(f"user-bind-confirmed: bindings={r['bindings']} status={r['status']!r}")
    r = get("capture-ends")
    if r and (r["submap"] != "" or r["paused"] or r["captureId"] != "" or r["ended"] != 0):
        problems.append(f"capture-ends: submap={r['submap']!r} paused={r['paused']} ended={r['ended']}")
    r = get("second-capture-defines-once")
    if r and (r["submap"] != cap or r["submaps"].get(cap) != 1 or not r["paused"]):
        problems.append(f"second-capture: submap={r['submap']!r} defined={r['submaps']}")
    r = get("escape-in-hyprland-ends-capture")
    if r and (r["captureId"] != "" or r["ended"] != 1 or r["submap"] != ""):
        problems.append(f"escape: id={r['captureId']!r} ended={r['ended']} submap={r['submap']!r}")
    r = get("quick-switch-between-fields")
    if r and (r["captureId"] != "dnd" or not r["paused"] or r["submap"] != cap or r["ended"] != 1):
        problems.append(f"quick-switch: id={r['captureId']!r} paused={r['paused']} submap={r['submap']!r} ended={r['ended']}")
    r = get("reload-ends-capture")
    if r and (r["captureId"] != "" or r["ended"] != 1 or r["defined"] or r["submap"] != ""):
        problems.append(f"reload: id={r['captureId']!r} ended={r['ended']} defined={r['defined']} submap={r['submap']!r}")
    r = get("capture-after-reload-defines-again")
    if r and (r["submaps"].get(cap) != 1 or r["submap"] != cap or not r["paused"]):
        problems.append(f"after-reload: submaps={r['submaps']} submap={r['submap']!r}")
    r = get("capture-watchdog")
    if r and (r["captureId"] != "" or r["ended"] != 1 or r["submap"] != ""):
        problems.append(f"watchdog: id={r['captureId']!r} ended={r['ended']} submap={r['submap']!r}")
    r = get("missing-submap-reported")
    if r and ("could not be paused" not in r["problem"] or r["defined"] or r["paused"]):
        problems.append(f"missing-submap: problem={r['problem']!r} defined={r['defined']} paused={r['paused']}")
    r = get("next-capture-recovers")
    if r and (r["problem"] != "" or not r["paused"] or r["submaps"].get(cap) != 1):
        problems.append(f"recovers-capture: problem={r['problem']!r} paused={r['paused']} submaps={r['submaps']}")
    r = get("suggested-skips-user-binds")
    if r:
        if "dashboard" in r["bindings"] or "except System dashboard" not in r["status"]:
            problems.append(f"suggested-skips: bindings={r['bindings']} status={r['status']!r}")
        if r["submap"] != "":
            problems.append("suggested-skips: the capture submap was not left")
    r = get("binds-read-failure-still-suggests")
    if r and (not r["status"].startswith("Suggested shortcuts applied") or "spotlight" not in r["bindings"]):
        problems.append(f"binds-failure: status={r['status']!r}")
    warnings[:] = [w for w in warnings if "Could not read Hyprland's shortcuts" not in w
                   and "Could not pause Hyprland shortcuts" not in w]
    r = get("start-leaves-stale-capture")
    if r and r["submap"] != "":
        problems.append(f"start: a capture submap left by a previous run was not left: {r['submap']!r}")

    # Shortcuts for windows (R70).
    r = get("window-suggestions-in-few-calls")
    if r:
        b = r["bindings"]
        if b.get("dnd") != "SUPER+F" or "win-fullscreen" in b or "win-focus-left" in b or "win-drag" in b or b.get("win-workspace") != "SUPER+number":
            problems.append(f"window-suggestions: bindings={b}")
        if len(b) < 50 or r["calls"] - prev_calls("window-suggestions-in-few-calls") > 8:
            problems.append(f"window-suggestions: {len(b)} shortcuts in {r['calls'] - prev_calls('window-suggestions-in-few-calls')} calls")
        if r["why"].get("win-drag") != "SUPER+mouse-left is used by your Hyprland config (drag)" or "Left out" not in r["status"] or r["isError"]:
            problems.append(f"window-suggestions: why={r['why']} status={r['status']!r}")
        if any(n != 1 for n in r["binds"].values()) or "SUPER + mouse:273" not in r["binds"] or "SUPER + code:19" not in r["binds"]:
            problems.append(f"window-suggestions: binds={r['binds']}")
        if 'hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" })' not in r["file"]:
            problems.append("window-suggestions: keybinds.lua does not have them")
    # By their place on the keyboard: 1 is code 10, 0 is code 19.
    ten = {f"ALT + code:{d}": 1 for d in range(10, 20)}
    binds("window-any-number-takes-ten", {"SUPER + F": 1, **ten})
    r = get("window-refusal-names-its-row")
    if r and (r["statusId"] != "win-drag" or not r["isError"] or "mouse button" not in r["status"]):
        problems.append(f"window-refusal: id={r['statusId']!r} status={r['status']!r}")
    binds("window-reload-binds-again", {"SUPER + F": 1, **ten})
    binds("shell-clear-all-keeps-windows", ten)
    for label in ("one-refused-the-others-bound", "one-refused-the-others-bound (reload)"):
        r = binds(label, {"SUPER + D": 1, "SUPER + W": 1, **ten})
        if r and (not r["isError"] or "invalid key XF86Nonsense" not in r["status"]):
            problems.append(f"{label}: status={r['status']!r}")
    r = binds("refused-one-repaired", ten)
    if r and r["isError"]:
        problems.append(f"refused-one-repaired: status={r['status']!r}")
    binds("reload-frees-no-key-of-the-config (2)", {"SUPER + X": 1, "SUPER + Z": 1, "SUPER + F": 1, "SUPER + Y": 1, **ten})

    r = get("key-of-custom-lua")
    if r and "is used by your custom.lua" not in r["status"]:
        problems.append(f"key-of-custom-lua: status={r['status']!r}")
    r = get("key-of-custom-lua-taken-back")
    if r:
        said = [next((n for n, part in enumerate(r["evals"]) if want in part), -1) for want in ("DYNOSHELL_YIELDED = nil", '\nfree({ "Q" }', 'hl.bind("SUPER + Q"')]
        if r["bindings"].get("weather") != "SUPER+Q" or -1 in said or said != sorted(said):
            problems.append(f"key-of-custom-lua-taken-back: order={said} evals={r['evals']}")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" keybindings-service: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
