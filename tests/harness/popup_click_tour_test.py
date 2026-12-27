#!/usr/bin/env python3
"""Starts the REAL shell.qml against the stand-ins and clicks every control of every popup with
a real mouse click through the window, looking again after each click so lists, forms and pages
that a click opens are clicked too. usage: popup_click_tour_test.py [--python PY]

What this proves: no click in any popup gives a Qt warning; a popup closes only when one of the
controls meant to close it is clicked (R56: the Calendar's + button closed the Calendar, because
Hyprland ends the input grab when a panel takes the keyboard; the stand-in follows that rule);
each popup still offers at least as many controls as it did. It does not prove that a click does
the right thing (the service tests and shell_start_test.py check that), nor how anything looks."""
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

# The controls that may close their popup, by popup: what a person expects them to do.
MAY_CLOSE = {
    "spotlight": {"close.svg"},        # the close button
    "control-centre": {"lock.svg",      # Lock: the island closes before the lock screen
                       "customiseButton"},  # opens Settings > Control Centre
    "dashboard": {"search.svg",        # opens Spotlight in its place
                  "settings.svg"},     # opens the Settings window, which the popup would keep the pointer from (R75)
}

# At least this many controls clicked per popup (fewer means a view stopped being reachable).
MIN_CLICKS = {"spotlight": 5, "calendar": 6, "weather": 1, "power": 3, "input": 40,
              "control-centre": 14, "dashboard": 2}

ALLOWED_WARNINGS = ("[Weather] Network connection failed.",)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="popup-click-tour-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "PopupClickTour.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "shell_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "400"],
            capture_output=True, text=True, timeout=480)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    problems, warnings, done = [], [], False
    clicks = {}
    for line in proc.stdout.splitlines():
        if "TOUR " in line:
            record = json.loads(line.split("TOUR ", 1)[1])
            popup = record["popup"]
            if "clicked" in record:
                clicks[popup] = record["clicked"]
            elif record.get("stayedOpen") is False:
                control = record["control"].rsplit(" #", 1)[0]
                if control not in MAY_CLOSE.get(popup, set()):
                    problems.append(f"{popup}: clicking '{control}' closed the popup (now '{record['now']}')")
        elif "TOUR_DONE" in line:
            done = True
        elif line.startswith(("W|", "C|", "E|", "F|")):
            if not any(allowed in line for allowed in ALLOWED_WARNINGS):
                warnings.append(line)

    for popup, least in MIN_CLICKS.items():
        if clicks.get(popup, 0) < least:
            problems.append(f"{popup}: {clicks.get(popup, 0)} controls clicked, expected at least {least}")
    if not done:
        problems.append("the tour did not finish")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:300]}" for w in warnings]

    total = sum(clicks.values())
    if problems:
        print(f"FAIL popup-click-tour: {total} clicks")
        for problem in problems:
            print("  - " + problem)
        return 1
    print(f"ok   popup-click-tour: {total} clicks in {len(clicks)} popups, no unexpected close, no Qt warnings")
    return 0


if __name__ == "__main__":
    sys.exit(main())
