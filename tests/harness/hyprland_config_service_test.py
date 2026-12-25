#!/usr/bin/env python3
"""Runs the real HyprlandConfigManager against a model of scripts/hyprland-config.sh.
usage: hyprland_config_service_test.py [--python PY] [--verbose]

What this proves: a start changes nothing; changing over reads the config from before, stores its
screens, keyboard, variables and login apps and the first shortcuts, and only then asks the script to
take the place and the person to keep it; no answer, "Go back", a Hyprland that does not load it, a
script that went back by itself and a refusal all leave every preference as it was; going back later
takes away only the shortcuts that came along and were not changed; a hyprland.conf session is not
asked; another config in the place is told and never replaced; what the installer left behind is done
once; the two lists end up in environment.lua and startup.lua. What the script does to files is in
hyprland_config_script_test.py."""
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
STEPS = 32


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="hyprland-config-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "HyprlandConfigService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings, problems = {}, [], []
    for line in proc.stdout.splitlines():
        if args.verbose:
            print(line)
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    def expect(name, **want):
        r = steps.get(name)
        if r is None:
            problems.append(f"step '{name}' missing")
            return None
        for key, value in want.items():
            if r[key] != value:
                problems.append(f"{name}: {key} is {r[key]!r}, expected {value!r}")
        return r

    def true(name, ok, detail):
        if not ok:
            problems.append(f"{name}: {detail}")

    untouched = dict(bindings={"dnd": "SUPER+N"}, displays={}, environment=[], startup=[], input={},
                     record={"started": False, "added": {}, "copied": None, "unread": []})

    r = expect("start-changes-nothing", asked=["refresh", "status"], situation="other", ours=False, busy=False, asking=False, **untouched)
    if r:
        true("start", "hl.env" not in r["files"]["/cfg/environment.lua"] and "hl.on" not in r["files"]["/cfg/startup.lua"], r["files"])

    r = expect("take-over-asks", situation="own", ours=True, asking=True, busy=False, left=20, isError=False,
               environment=[{"name": "LIBVA_DRIVER_NAME", "value": "nvidia"}],
               startup=[{"name": "waybar", "command": "waybar", "on": False}],
               displays={"DP-1": {"mode": "2560x1440@144.00", "position": "0x0", "scale": 1.25, "transform": 0, "vrr": 1}},
               input={"gestureSwipe": "workspace"})
    if r:
        true("take-over", r["asked"][:3] == ["status", "read", "take 45"], r["asked"])
        b = r["bindings"]
        true("take-over", b["dnd"] == "SUPER+N" and b["terminal"] == "SUPER+Return" and b["lock"] == "SUPER+L" and b["screenshot"] == "Print", b)
        true("take-over", "dnd" not in r["record"]["added"] and r["record"]["added"]["lock"] == "SUPER+L", r["record"])
        true("take-over", r["record"]["copied"] == {"screens": 1, "variables": 1, "apps": 1, "layout": "us,de"}, r["record"]["copied"])
        true("take-over", 'set("LIBVA_DRIVER_NAME", "nvidia")' in r["files"]["/cfg/environment.lua"], r["files"]["/cfg/environment.lua"])
        true("take-over", 'kb_layout = "us,de"' in r["files"]["/cfg/input.lua"], r["files"].get("/cfg/input.lua"))
        true("take-over", "/cfg/kept.lua" in r["files"], sorted(r["files"]))

    r = expect("go-back-restores-all", situation="other", asking=False, busy=False, isError=False,
               message="Your config from before is back.", **untouched)
    if r:
        true("go-back", r["asked"][0] == "back" and r["reloads"] == 0, (r["asked"], r["reloads"]))

    r = expect("waits-for-the-shortcuts", asked=[], busy=True)
    r = expect("... until-they-are-sent", situation="other", busy=False, **untouched)
    if r:
        true("sent", r["asked"][0] == "back", r["asked"])

    r = expect("no-answer-goes-back", situation="other", asking=False, busy=False, isError=False,
               message="Nobody answered, so your config from before is back.", **untouched)
    if r:
        true("no-answer", "keep" not in r["asked"] and "back" in r["asked"], r["asked"])

    r = expect("keep-it", situation="own", asking=False, busy=False, message="DynoShell is your Hyprland config now.")
    if r:
        true("keep", "keep" in r["asked"] and r["bindings"]["lock"] == "SUPER+L" and r["record"]["started"], (r["asked"], r["record"]))

    r = expect("reset-gives-the-first-shortcuts-again", situation="own", input={"gestureSwipe": "workspace"})
    if r:
        true("reset", r["bindings"].get("terminal") == "SUPER+Return" and len(r["bindings"]) > 60, r["bindings"])
    kept = r and r["bindings"]

    r = expect("back-fails", situation="own", isError=True, busy=False, message="The config from before is gone: /b/1")
    if r:
        true("back-fails", r["bindings"] == kept and r["record"]["started"], "the shortcuts were not put back")

    r = expect("go-back-later-keeps-own-shortcuts", situation="other", bindings={"dnd": "SUPER+N", "lock": "CTRL+ALT+L"}, isError=False,
               record=untouched["record"])
    # Only the shortcuts go: what was copied is the person's own in Settings by then.
    copied = r and r["environment"]
    true("go-back-later", copied == [{"name": "LIBVA_DRIVER_NAME", "value": "nvidia"}], copied)

    r = expect("take-refused", situation="other", isError=True, busy=False, asking=False, environment=copied,
               message="Hyprland was started with its own config file (/x).", bindings={"dnd": "SUPER+N", "lock": "CTRL+ALT+L"})
    r = expect("not-loaded-goes-back", situation="other", busy=False, asking=False, environment=copied,
               message="Hyprland did not load DynoShell's config, so yours is back.")
    # DynoShell frees its keys only after the config from before was loaded, and takes that one's
    # keys with it: SUPER+Q of the person's own did nothing until the next login (R75).
    for late in ("the-script-went-back-alone", "back-before-the-question", "kept-too-late"):
        true(late, steps.get(late, {}).get("reloads") == 1, f"{steps.get(late, {}).get('reloads')} reloads, expected 1")
    r = expect("the-script-went-back-alone", situation="other", busy=False, asking=False, environment=copied, record=untouched["record"],
               message="Your config from before is back.")
    if r:
        true("alone", "back" not in r["asked"], r["asked"])

    late = "This computer took too long, so your config from before is already back. Try it again."
    r = expect("back-before-the-question", situation="other", busy=False, asking=False, environment=copied, record=untouched["record"],
               bindings={"dnd": "SUPER+N", "lock": "CTRL+ALT+L"}, message=late)
    if r:
        true("too-slow", "keep" not in r["asked"], r["asked"])
    r = expect("kept-too-late", situation="other", busy=False, asking=False, environment=copied, record=untouched["record"],
               bindings={"dnd": "SUPER+N", "lock": "CTRL+ALT+L"}, message=late)

    r = expect("hyprlang-waits-for-the-login", situation="next", ours=True, busy=False, asking=False, message="")
    if r:
        true("hyprlang", "take" in r["asked"], r["asked"])

    r = expect("replaced-is-only-told", situation="replaced", ours=False, busy=False, asking=False)
    if r:
        true("replaced", set(r["asked"]) == {"status"} and r["record"]["started"], r["asked"])
    r = expect("leave-the-other", situation="other", record=untouched["record"], bindings={"dnd": "SUPER+N", "lock": "CTRL+ALT+L"})
    if r:
        true("leave", r["asked"][0] == "release" and "take" not in " ".join(r["asked"]), r["asked"])

    r = expect("asked-by-the-installer", situation="own", asking=True)
    if r:
        true("installer", r["asked"].count("take 45") == 1 and "unrequest" in r["asked"], r["asked"])
    r = expect("installer-refused-once", isError=True, message="No.", asking=False, busy=False)
    if r:
        true("installer-refused", r["asked"].count("take 45") == 1, r["asked"])

    r = expect("first-start-after-an-install", situation="own", asking=False, busy=False,
               displays={"DP-1": {"mode": "preferred", "vrr": 1}}, environment=[{"name": "LIBVA_DRIVER_NAME", "value": "nvidia"}])
    if r:
        true("first-start", r["asked"].count("old") == 1 and r["asked"].count("imported") == 1 and "read" not in r["asked"], r["asked"])
        true("first-start", "hyprctl reload" in r["log"] and r["bindings"]["terminal"] == "SUPER+Return", r["log"])

    expect("start-in-the-middle-of-the-question", asking=True, situation="own")
    expect("and-no-answer", asking=False, situation="other", bindings={"dnd": "SUPER+N"})

    r = expect("silent-is-not-taken", asking=False, busy=False, isError=True, bindings={"dnd": "SUPER+N"},
               message="Hyprland does not answer right now. Try it again in a moment.")
    if r:
        true("silent", "take" not in " ".join(r["asked"]) and "read" not in r["asked"], r["asked"])
    r = expect("silent-installer-waits", asking=False, busy=False)
    if r:
        true("silent-installer", "unrequest" not in r["asked"], r["asked"])
    r = expect("silent-installer-goes-on", asking=True, situation="own")
    if r:
        true("silent-installer", r["asked"].count("take 45") == 1, r["asked"])
    r = expect("silent-after-the-change-still-asks", asking=True)
    if r:
        true("silent-after", "back" not in r["asked"], r["asked"])

    r = expect("variables", environment=[{"name": "C", "value": "3"}, {"name": "B", "value": "$HOME/x", "off": True}])
    if r:
        true("variables", [w == "" for w in r["note"]] == [True, True, False, True, False], r["note"])
        true("variables", 'set("C", "3")' in r["files"]["/cfg/environment.lua"] and '"B"' not in r["files"]["/cfg/environment.lua"], r["files"]["/cfg/environment.lua"])
    r = expect("variables-removed")
    if r:
        true("variables", [e["name"] for e in r["environment"]] == ["B", "LIBVA_DRIVER_NAME", "__GLX_VENDOR_LIBRARY_NAME", "NVD_BACKEND"], r["environment"])
        true("variables", 'set("B", "$HOME/x")' in r["files"]["/cfg/environment.lua"], r["files"]["/cfg/environment.lua"])

    r = expect("startup-apps", startup=[{"name": "Bar", "command": "waybar", "on": False}, {"name": "htop", "command": "htop", "on": True, "terminal": True}])
    if r:
        text = r["files"]["/cfg/startup.lua"]
        true("startup", "DYNOSHELL_ADMIN_WINDOW = false" in text and "foot" in text and "htop" in text and "waybar" not in text, text)
    r = expect("startup-apps-switched", startup=[{"name": "Bar", "command": "waybar", "on": True}])
    if r:
        text = r["files"]["/cfg/startup.lua"]
        true("startup", 'hl.exec_cmd("waybar")' in text and "htop" not in text and "ADMIN" not in text, text)
    r = expect("own-lines-are-opened")
    if r:
        true("open", "xdg-open /cfg/custom.lua" in r["log"], r["log"])

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:300]}" for w in warnings)

    for problem in problems:
        print("  -", str(problem)[:900])
    print(("FAIL" if problems else "ok  ") + f" hyprland-config-service: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
