#!/usr/bin/env python3
"""Drives the real Settings > Keyboard page and manager with real clicks and key presses.
usage: keybindings_page_test.py [--python PY]

What this proves: a field always shows the stored shortcut (after typing, after a captured key,
after Clear, Clear all and Use suggested); a captured key ends the capture; a listening field
puts the fake Hyprland into the capture submap and leaves it; a clash with another action or with
the person's Hyprland config asks (Use it anyway / Cancel); refused shortcuts (Shift only,
invalid text) leave the old text and say why; Escape cancels; a failing
Hyprland shows Try again; an app that is picked or typed gets a row that listens at once, and its
keys start its command; media keys and Print need no modifier; the chosen terminal is bound again. It does not prove that a real compositor delivers the keys (Hyprland
handles keys that it has bound before any client sees them: the capture submap is meant to stop
that, which only a live check proves)."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
STEPS = 40


def preference_lines() -> str:
    shell = (PROJECT / "shell.qml").read_text()
    block = shell[shell.index("JsonAdapter {"):]
    props = re.findall(r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M)
    return "\n".join(f"        property {kind} {name}: {default}" for kind, name, default in props)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    parser.add_argument("--verbose", action="store_true", help="print everything the runner printed")
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="keybindings-page-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        subprocess.run([sys.executable, "-I", str(HERE / "gen_mocks.py"), str(PROJECT), str(work / "mocks")],
                       check=True, stdout=subprocess.DEVNULL)
        template = (HERE / "KeybindingsPage.qml.tmpl").read_text()
        (work / "Test.qml").write_text(template.replace("PREFS_PROPS", preference_lines()))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "90"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    if args.verbose:
        print(proc.stdout.replace("RESULT ", "\nRESULT "), proc.stderr, sep="\n")

    steps, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def get(name):
        record = steps.get(name)
        if record is None:
            problems.append(f"step '{name}' missing")
        return record

    def field(name, action, want, stored=True):
        r = get(name)
        if not r:
            return None
        if r["fields"].get(action) != want:
            problems.append(f"{name}: field '{action}' shows {r['fields'].get(action)!r}, expected {want!r}")
        if stored:
            have = r["stored"].get(action, "")
            if have != want:
                problems.append(f"{name}: stored '{action}' is {have!r}, expected {want!r}")
        return r

    def all_empty(name):
        r = get(name)
        if r:
            for action, text in r["fields"].items():
                if text != "":
                    problems.append(f"{name}: field '{action}' still shows {text!r}")
            if r["stored"]:
                problems.append(f"{name}: shortcuts are still stored: {r['stored']}")

    all_empty("starts-empty")
    r = field("typed-shortcut", "dnd", "SUPER+N")
    if r and r["isError"]:
        problems.append(f"typed-shortcut: error {r['status']!r}")

    r = field("captured-shortcut", "caffeine", "SUPER+M")
    if r and r["focusedId"] != "":
        problems.append(f"captured-shortcut: the capture did not end (focus on {r['focusedId']})")

    field("clear-button-empties-the-field", "caffeine", "")
    field("captured-again", "caffeine", "SUPER+M")

    r = get("clear-all-empties-every-field")
    if r:
        for action, text in r["fields"].items():
            if text != "":
                problems.append(f"clear-all: field '{action}' still shows {text!r}")

    r = get("use-suggested-fills-the-fields")
    if r:
        want = {"spotlight": "SUPER+space", "control-centre": "SUPER+C", "dashboard": "SUPER+D", "input": "SUPER+period"}
        for action, text in r["fields"].items():
            if text != want.get(action, ""):
                problems.append(f"use-suggested: field '{action}' shows {text!r}, expected {want.get(action, '')!r}")

    r = field("clash-capture-asks", "spotlight", "SUPER+space")
    if r and (r["isError"] or "already used by Control Centre. Move it to Spotlight?" not in r["status"]
              or not r["conflictVisible"]):
        problems.append(f"clash-capture: status {r['status']!r} conflictVisible={r['conflictVisible']}")
    if r and r["focusedId"] != "":
        problems.append("clash-capture: the field kept focus")
    if r and r["submap"] != "":
        problems.append(f"clash-capture: Hyprland was left in submap {r['submap']!r}")
    # R75: the question stands in the row it is about, and only there.
    if r and not (r["said"] and r["said"]["id"] == "spotlight" and r["said"]["inside"] and r["said"]["text"] == r["status"]):
        problems.append(f"clash-capture: the question is not in its row: {r['said']}")
    r = field("use-it-anyway-moves-the-key", "spotlight", "SUPER+C")
    field("use-it-anyway-moves-the-key", "control-centre", "")
    if r and (r["conflictVisible"] or r["pending"] is not None):
        problems.append("use-it-anyway: the question is still shown")

    r = get("listening-pauses-hyprland")
    if r and (r["submap"] != "dynoshell-capture" or not r["hintVisible"] or "paused" not in r["hint"]):
        problems.append(f"listening: submap={r['submap']!r} hint={r['hintVisible']} {r['hint']!r}")
    if r and not (r["listeningAt"] and r["listeningAt"]["id"] == "weather" and r["listeningAt"]["inside"]):
        problems.append(f"listening: the hint is not in its row: {r['listeningAt']}")
    r = field("user-bind-asks", "weather", "")
    if r and (not r["pending"] or r["pending"].get("kind") != "hyprland" or not r["conflictVisible"]
              or "your Hyprland config (killactive)" not in r["status"]):
        problems.append(f"user-bind-asks: pending={r['pending']} status={r['status']!r}")
    if r and (r["submap"] != "" or r["focusedId"] != ""):
        problems.append(f"user-bind-asks: still listening (submap={r['submap']!r} focus={r['focusedId']!r})")
    r = field("cancel-keeps-the-old-shortcut", "weather", "")
    if r and (r["conflictVisible"] or r["status"] != ""):
        problems.append(f"cancel: conflictVisible={r['conflictVisible']} status={r['status']!r}")
    r = get("hyprland-escape-stops-listening")
    if r and (r["focusedId"] != "weather" or r["submap"] != "dynoshell-capture"):
        problems.append(f"escape-in-hyprland: focus={r['focusedId']!r} submap={r['submap']!r}")
    r = get("hyprland-escape-stopped")
    if r and (r["focusedId"] != "" or r["hintVisible"]):
        problems.append(f"escape-in-hyprland: the field still listens (focus={r['focusedId']!r})")

    r = get("capital-letter-is-typing")
    if r:
        if r["focusedId"] != "calendar" or r["fields"]["calendar"] not in ("A", "a") or r["stored"].get("calendar"):
            problems.append(f"capital-letter: focus={r['focusedId']!r} field={r['fields']['calendar']!r} stored={r['stored'].get('calendar')!r}; "
                            "Shift+letter must be typed into the field, not captured")
    field("capital-letter-cancelled", "calendar", "")
    r = field("shift-only-is-refused", "calendar", "")
    if r and not (r["isError"] and "SUPER, CTRL or ALT" in r["status"]):
        problems.append(f"shift-only: status {r['status']!r}")

    field("shifted-digit-is-captured", "calendar", "SUPER+SHIFT+1")

    r = field("escape-cancels-typing", "weather", "")
    r = field("invalid-text-reverts", "weather", "")
    if r and not r["isError"]:
        problems.append("invalid-text: no error was reported")
    if r and not (r["said"] and r["said"]["id"] == "weather"):
        problems.append(f"invalid-text: the reason is not in its row: {r['said']}")

    r = get("focused-field-follows-clear")
    if r and r["focusedId"] != "calendar":
        problems.append(f"focused-field-follows-clear: focus is on {r['focusedId']!r}, expected the calendar field")
    field("focused-field-follows-clear", "calendar", "SUPER+SHIFT+1")
    field("focused-field-cleared", "calendar", "")

    r = get("failure-shows-try-again")
    if r and not (r["retryVisible"] and r["isError"] and "boom" in r["status"]):
        problems.append(f"failure: retryVisible={r['retryVisible']} status={r['status']!r}")
    r = get("try-again-recovers")
    if r and (r["retryVisible"] or r["isError"]):
        problems.append(f"try-again: retryVisible={r['retryVisible']} status={r['status']!r}")

    # Apps, the terminal and the media keys (1.4.0).
    firefox, tool = "run:Firefox:firefox --new-window", "run:tool:/opt/tool --go"
    r = get("add-an-app-opens-the-picker")
    if r and (not r["pickerShown"] or r["pickerRows"] != ["Bonfire", "Firefox", "htop"]):
        problems.append(f"picker: shown={r['pickerShown']} {r['pickerRows']}")
    r = get("picker-finds-by-name")
    if r and r["pickerRows"] != ["Firefox", "Bonfire"]:
        problems.append(f"picker-search: {r['pickerRows']}")
    r = get("picked-app-listens")
    if r and (r["pickerShown"] or r["more"].get(firefox) != ["", True, "firefox --new-window"] or r["submap"] != "dynoshell-capture"):
        problems.append(f"picked-app: shown={r['pickerShown']} {r['more'].get(firefox)} submap={r['submap']!r}")
    r = get("app-gets-its-keys")
    if r and (r["stored"].get(firefox) != "SUPER+B" or r["binds"].get("SUPER + B") != ["firefox --new-window"] or r["more"][firefox][:2] != ["SUPER+B", False]):
        problems.append(f"app-keys: {r['stored']} {r['binds'].get('SUPER + B')} {r['more'].get(firefox)}")
    r = get("app-keys-clash-asks")
    if r and "already used by Firefox" not in r["status"]:
        problems.append(f"app-clash: {r['status']!r}")
    second = "run:second:/opt/second"
    r = get("a-second-app-is-added")
    if r and (r["more"].get(second) != ["", True, "/opt/second"] or r["more"][firefox][:2] != ["SUPER+B", False]):
        problems.append(f"second-app: {r['more'].get(second)} {r['more'].get(firefox)}")
    r = get("changing-one-app-leaves-the-other")
    if r and (r["more"][firefox][:2] != ["SUPER+G", False] or r["more"].get(second, ["", False])[1] or r["submap"] != "" or not r["sameRow"]):
        problems.append(f"changing-one-app: {r['more'].get(firefox)} {r['more'].get(second)} submap={r['submap']!r} same={r['sameRow']}")
    r = get("app-is-removed")
    if r and (firefox in r["more"] or firefox in r["stored"] or "SUPER + G" in r["binds"]):
        problems.append(f"app-removed: {r['more'].get(firefox)} {r['stored']}")
    r = get("typed-command-is-added")
    if r and r["more"].get(tool) != ["", True, "/opt/tool --go"]:
        problems.append(f"typed-command: {r['more']}")
    r = get("never-mind")
    if r and (tool in r["more"] or tool in r["stored"] or r["submap"] != ""):
        problems.append(f"never-mind: {r['more'].get(tool)} submap={r['submap']!r}")
    r = get("a-media-key-needs-no-modifier")
    if r and (r["stored"].get("volume-up") != "XF86AudioRaiseVolume" or "XF86AudioRaiseVolume" not in r["binds"]):
        problems.append(f"media-key: {r['stored']} {r['status']!r}")
    r = field("print-needs-no-modifier", "screenshot", "Print")
    r = get("terminal-is-bound")
    if r and "xdg-terminal-exec" not in "".join(r["binds"].get("SUPER + Return", [])):
        problems.append(f"terminal: {r['binds'].get('SUPER + Return')}")
    r = get("another-terminal")
    if r and [b.startswith("for t in foot ") for b in r["binds"].get("SUPER + Return", [])] != [True]:
        problems.append(f"another-terminal: {r['binds'].get('SUPER + Return')}")
    r = get("missing-program-is-said")
    if r and ("brightnessctl" not in r["more"]["brightness-up"][2] or r["more"]["media-play"][2] != "" or r["more"]["volume-up"][2] != ""):
        problems.append(f"missing-program: {r['more']}")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" keybindings-page: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
