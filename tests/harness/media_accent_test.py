#!/usr/bin/env python3
"""Runs the real MediaAccentExtractor (Canvas pixel read) on generated cover
images. usage: media_accent_test.py [--python PY]"""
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
TOTAL = 15


def luminance(hex_color: str) -> float:
    def channel(v: int) -> float:
        c = v / 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (int(hex_color[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def contrast(a: str, b: str) -> float:
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="accent-test-"))
    try:
        subprocess.run([args.python, "-c", f"""
import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
from PySide6.QtGui import QGuiApplication, QImage, QColor
app = QGuiApplication([])
for name, color in (('orange', '#e65a14'), ('blue', '#1c50dc'), ('grey', '#808080')):
    image = QImage(64, 64, QImage.Format_ARGB32)
    image.fill(QColor(color))
    assert image.save(r'{work}/' + name + '.png')
"""], check=True)
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "MediaAccent.qml.tmpl").read_text().replace("@DIR@", str(work)))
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

    def accent(step):
        return steps.get(step, {}).get("accent")

    def hue_dominant(hex_color: str) -> str:
        r, g, b = (int(hex_color[i:i + 2], 16) for i in (1, 3, 5))
        return "red" if r > b else "blue"

    for step in ("orange-cover", "blue-cover", "back-to-orange", "reactivated"):
        value = accent(step)
        if not value:
            problems.append(f"{step}: no accent")
            continue
        if contrast(value, "#101114") < 4.5:
            problems.append(f"{step}: {value} is not readable on the dark surface")
    if accent("orange-cover") and hue_dominant(accent("orange-cover")) != "red":
        problems.append("orange cover did not give a warm colour")
    if accent("blue-cover") and hue_dominant(accent("blue-cover")) != "blue":
        problems.append("blue cover did not give a blue colour")
    if accent("orange-cover") and accent("blue-cover") and accent("orange-cover") == accent("blue-cover"):
        problems.append("the accent did not change with the cover")
    for step in ("grey-cover-has-no-accent", "inactive-clears", "missing-file-has-no-accent", "empty-source-clears"):
        if accent(step) != "":
            problems.append(f"{step}: expected no accent, got {accent(step)!r}")
    if accent("switch-keeps-colour-now") != accent("reactivated") or not accent("reactivated"):
        problems.append(f"a new cover dropped the last colour before its own was read: "
                        f"{accent('switch-keeps-colour-now')!r} (was {accent('reactivated')!r})")
    if accent("switch-keeps-colour") and hue_dominant(accent("switch-keeps-colour")) != "blue":
        problems.append("after the switch the blue cover's colour did not arrive")
    light = accent("light-surface-darkens")
    if light and contrast(light, "#F4F5F7") < 4.5:
        problems.append(f"light surface: {light} is not readable")
    if light and accent("back-to-orange") and luminance(light) >= luminance(accent("back-to-orange")):
        problems.append("the accent was not darkened for a light surface")

    # Pill tint: strength 0 keeps the theme colour (never black), 1 moves 90 % of the
    # way to #ff8000, half strength lies between, as a plain RGB mix.
    base = steps.get("tint-off", {}).get("icon", "")
    if not base or base == "#000000":
        problems.append(f"tint-off: theme colour lost ({base!r})")
    else:
        br, bg, bb = (int(base[i:i + 2], 16) for i in (1, 3, 5))
        for step, k in (("tint-half", 0.45), ("tint-full", 0.9)):
            got = steps.get(step, {}).get("icon", "")
            if not got:
                problems.append(f"{step}: no colour")
                continue
            want = (br + (255 - br) * k, bg + (128 - bg) * k, bb + (0 - bb) * k)
            channels = tuple(int(got[i:i + 2], 16) for i in (1, 3, 5))
            if any(abs(a - b) > 2 for a, b in zip(channels, want)):
                problems.append(f"{step}: icon colour {got} is not the expected RGB mix {tuple(round(v) for v in want)}")
    if steps.get("tint-off", {}).get("active") in (None, "", "#000000"):
        problems.append("tint-off: active colour lost")

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]
    if "HARNESS_DONE" not in proc.stdout:
        problems.append("the harness did not finish")

    print(f"{'FAIL' if problems else 'ok  '} media-accent: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       - " + problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
