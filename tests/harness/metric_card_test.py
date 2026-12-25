#!/usr/bin/env python3
"""R75: the live cards of the System Dashboard. The chart stays under the text: it is scaled to its peak, so behind the
text its line crossed the upload speed again and again.

Loads the real components/popup/dashboard/MetricCard.qml at the height IslandSettings gives it.
usage: metric_card_test.py [--python PY]"""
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


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    height = re.search(r"dashboardLiveHeight: (\d+)", (PROJECT / "IslandSettings.qml").read_text()).group(1)
    work = Path(tempfile.mkdtemp(prefix="metric-card-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "MetricCard.qml.tmpl").read_text().replace("@HEIGHT@", height))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
            capture_output=True, text=True, timeout=90)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    got = [json.loads(line.split("RESULT ", 1)[1]) for line in proc.stdout.splitlines() if "RESULT " in line]
    problems = [line for line in proc.stdout.splitlines() if line.startswith(("W|", "C|", "E|", "F|"))]
    if len(got) != 2:
        problems.append(f"expected 2 cards, got {len(got)}\n{proc.stdout}{proc.stderr}")
    for card in got:
        if card["chartTop"] < card["textBottom"]:
            problems.append(f"{card['name']}: the chart starts at {card['chartTop']}, inside the text ({card['textBottom']})")
        elif card["chartHeight"] < 28:
            problems.append(f"{card['name']}: only {card['chartHeight']} px left for the chart")
        else:
            print(f"ok   {card['name']}: text to {card['textBottom']:g}, chart from {card['chartTop']:g}")

    for problem in problems:
        print("FAIL", problem)
    print(f"metric card: {2 - len(problems) if len(problems) < 2 else 0}/2")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
