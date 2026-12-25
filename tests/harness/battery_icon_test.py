#!/usr/bin/env python3
"""R67: pill glyphs. The battery fill stays white on a dark pill when album-artwork tinting colours its tint, and a
picture of your own with its tint turned off keeps its colours in the pill.

Loads the real components/layout/BatteryIcon.qml with the tints that used to turn the fill black, checks the pill
tells the glyph its real surface, and checks light mode still draws a black fill.
usage: battery_icon_test.py [--python PY]"""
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
TOTAL = 12


# The most any channel differs between the two batteries on the sheet, left of the bolt in the middle.
EDGE = """
import sys
from PySide6.QtGui import QImage
i = QImage(sys.argv[1])
print(-1 if i.isNull() else max(abs(a - b) for y in range(60) for x in range(16)
      for a, b in zip(i.pixelColor(2 + x, y).getRgb(), i.pixelColor(62 + x, y).getRgb())))
"""


def mix(base: str, accent: str, k: float) -> str:
    a = [int(base[i:i + 2], 16) for i in (1, 3, 5)]
    b = [int(accent[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * k):02X}" for x, y in zip(a, b))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    # #EF0F79 is what ColorExtract.readableOn makes of a #FF0078 cover on the dark island; PillColorSettings moves
    # the icon colour 90 % towards it. In light mode the text is #1A202A, moved the same way.
    pink = mix("#FFFFFF", "#EF0F79", 0.9)
    light_tint = mix("#1A202A", "#EF0F79", 0.9)
    work = Path(tempfile.mkdtemp(prefix="battery-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        qml = (HERE / "BatteryIcon.qml.tmpl").read_text().replace("@PINK@", pink).replace("@LIGHTTINT@", light_tint).replace(
            "@SHEET@", str(work / "sheet.png"))
        (work / "Test.qml").write_text(qml)
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
            capture_output=True, text=True, timeout=90)
        edge = subprocess.run([args.python, "-c", EDGE, str(work / "sheet.png")], capture_output=True, text=True)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    got, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            got[record["name"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    want = {
        "white-on-dark": "#ffffff",
        "artwork-pink-guess": "#ffffff",
        "artwork-pink-pill": "#ffffff",
        "artwork-red-pill": "#ffffff",
        "light-mode-text": "#0b0b0d",
        "light-mode-pill": "#0b0b0d",
        "artwork-low-pill": "#ff6b61",
        "artwork-charging-pill": "#32d65f",
    }
    problems = []
    for name, fill in want.items():
        record = got.get(name)
        if record is None:
            problems.append(f"{name}: no result")
        elif record["fill"].lower() != fill:
            problems.append(f"{name}: fill {record['fill']}, expected {fill} (darkSurface {record['dark']})")
        else:
            print(f"ok   {name}: fill {fill}")

    for name, want_tint in (("own-icon-untinted", False), ("theme-icon-tinted", True)):
        record = got.get(name)
        if record is None or record.get("tinted") is None:
            problems.append(f"{name}: the pill's icon was not found")
        elif record["tinted"] != want_tint:
            problems.append(f"{name}: tinted {record['tinted']}, expected {want_tint}")
        else:
            print(f"ok   {name}: tinted {want_tint}")

    difference = int(edge.stdout or -1)
    if 0 <= difference <= 3:
        print("ok   edge: no pale outline around the fill")
    else:
        problems.append(f"edge: the fill has an outline in the track's colour (difference {difference})")

    # The pill must tell the glyph its surface instead of leaving it to guess from a tinted colour.
    pill = (PROJECT / "components/pill/PillModule.qml").read_text()
    if "darkSurface: root.settings.isDarkAppearance" in pill:
        print("ok   pill: the battery is told the pill's surface from the appearance mode")
    else:
        problems.append("pill: PillModule.qml does not set the battery's darkSurface from the appearance mode")

    problems += [f"warning: {w}" for w in warnings]
    passed = TOTAL - len([p for p in problems if not p.startswith("warning")])
    for p in problems:
        print("FAIL " + p)
    if problems or proc.returncode != 0:
        if proc.returncode != 0:
            print(proc.stdout[-1500:] + proc.stderr[-1500:])
        print(f"battery icon: {passed}/{TOTAL} ok")
        return 1
    print(f"battery icon: {TOTAL}/{TOTAL} ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
