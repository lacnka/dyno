#!/usr/bin/env python3
"""Renders the real AdaptiveIcon with OpenGL (under Xvfb) and reads its pixels:
a tinted icon must come out exactly in its tint colour, whatever colour the
glyph is drawn in (white, light grey, mid grey, dark) and on its soft edges.

R50: Qt's MultiEffect applies brightness before colorization and does not
clamp, so the old "brightness 1" turned white glyphs into twice the tint and
washed coloured tints out (an orange bell came out pale yellow).
usage: icon_tint_test.py [--python PY]"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]

GLYPHS = ("#FFFFFF", "#E8E8EF", "#808080", "#414752", "#000000")
TINTS = ("#FF9A4A", "#4F8CFF", "#FFFFFF", "#1D1D1F")
CELL = 24
TOLERANCE = 3

RENDER = r"""
import os, sys
from PySide6.QtCore import QTimer, QUrl
from PySide6.QtGui import QGuiApplication, QImage, QColor
from PySide6.QtQuick import QQuickView
work = sys.argv[1]
app = QGuiApplication([])
for i, c in enumerate(sys.argv[2].split(',')):
    img = QImage(32, 32, QImage.Format_ARGB32)
    img.fill(QColor(0, 0, 0, 0))
    for y in range(32):
        for x in range(32):
            # Solid square with a half-transparent band on the right edge.
            col = QColor(c)
            if x >= 24:
                col.setAlpha(128)
            img.setPixelColor(x, y, col)
    img.save(f'{work}/g{i}.png')
view = QQuickView()
view.engine().addImportPath(sys.argv[3])
view.setSource(QUrl.fromLocalFile(f'{work}/Test.qml'))
if view.status() != QQuickView.Status.Ready:
    for e in view.errors():
        print('E|' + e.toString())
    sys.exit(3)
view.show()
def grab():
    view.grabWindow().save(f'{work}/out.png')
    print('GRABBED', view.rendererInterface().graphicsApi())
    app.quit()
QTimer.singleShot(1500, grab)
app.exec()
"""


def qml(glyph_count: int) -> str:
    cells = []
    for t, tint in enumerate(TINTS):
        for g in range(glyph_count):
            cells.append(
                f'AdaptiveIcon {{ x: {8 + g * (CELL + 8)}; y: {8 + t * (CELL + 8)}; width: {CELL}; height: {CELL}\n'
                f'    settings: s; asynchronous: false; cache: false; fillMode: Image.Stretch\n'
                f'    sourceSize: Qt.size(32, 32); source: Qt.resolvedUrl("g{g}.png"); tintColor: "{tint}" }}')
    return (
        'import QtQuick\nimport "project/components/layout"\n'
        f'Rectangle {{ width: {8 + glyph_count * (CELL + 8)}; height: {8 + len(TINTS) * (CELL + 8)}; color: "#202020"\n'
        '  QtObject { id: s; property color textOnSurfaceColor: "white" }\n'
        + "\n".join(cells) + "\n}\n")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0
    xvfb = shutil.which("xvfb-run")
    if xvfb is None:
        print("SKIPPED: xvfb-run is not installed (the tint needs a real OpenGL renderer).")
        return 0

    work = Path(tempfile.mkdtemp(prefix="tint-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text(qml(len(GLYPHS)))
        (work / "render.py").write_text(RENDER)
        env = dict(os.environ, QT_QPA_PLATFORM="xcb", QSG_RHI_BACKEND="opengl", LIBGL_ALWAYS_SOFTWARE="1")
        env.pop("QT_QUICK_BACKEND", None)
        proc = subprocess.run(
            [xvfb, "-a", "-s", "-screen 0 640x480x24", args.python, "-I", str(work / "render.py"),
             str(work), ",".join(GLYPHS), str(HERE / "stubs")],
            capture_output=True, text=True, timeout=120, env=env)
        out = work / "out.png"
        if not out.exists():
            print("FAIL icon-tint: nothing was rendered")
            print((proc.stdout + proc.stderr)[-1500:])
            return 1
        pixels = subprocess.run([args.python, "-c", f"""
from PySide6.QtGui import QGuiApplication, QImage
import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
img = QImage(r'{out}')
for t in range({len(TINTS)}):
    for g in range({len(GLYPHS)}):
        y = 8 + t * {CELL + 8} + {CELL // 2}
        x0 = 8 + g * {CELL + 8}
        solid = img.pixelColor(x0 + 6, y)
        edge = img.pixelColor(x0 + {CELL} - 2, y)
        print(t, g, solid.red(), solid.green(), solid.blue(), edge.red(), edge.green(), edge.blue())
"""], capture_output=True, text=True, env=dict(os.environ, QT_QPA_PLATFORM="offscreen"))
    finally:
        shutil.rmtree(work, ignore_errors=True)

    problems = []
    seen = 0
    bg = (0x20, 0x20, 0x20)
    for line in pixels.stdout.split("\n"):
        parts = line.split()
        if len(parts) != 8:
            continue
        seen += 1
        t, g = int(parts[0]), int(parts[1])
        solid = tuple(int(v) for v in parts[2:5])
        edge = tuple(int(v) for v in parts[5:8])
        tint = TINTS[t]
        want = tuple(int(tint[i:i + 2], 16) for i in (1, 3, 5))
        # The half-transparent edge is half the tint over the background.
        want_edge = tuple((a * 128 + b * 127) / 255 for a, b in zip(want, bg))
        if any(abs(a - b) > TOLERANCE for a, b in zip(solid, want)):
            problems.append(f"glyph {GLYPHS[g]} tinted {tint}: drawn as {solid}, expected {want}")
        if any(abs(a - b) > TOLERANCE + 1 for a, b in zip(edge, want_edge)):
            problems.append(f"glyph {GLYPHS[g]} tinted {tint}: soft edge {edge}, expected "
                            f"{tuple(round(v) for v in want_edge)}")
    total = len(TINTS) * len(GLYPHS)
    if seen != total:
        problems.append(f"only {seen}/{total} icons were measured")
    if "OpenGL" not in proc.stdout:
        problems.append("not rendered with OpenGL, so no effect was drawn: " + proc.stdout.strip()[-200:])
    problems += [f"qt warning: {line[:160]}" for line in proc.stderr.splitlines()
                 if "QML" in line or "qml" in line or line.startswith("E|")]

    print(f"{'FAIL' if problems else 'ok  '} icon-tint: {seen}/{total} icons exact")
    for problem in problems[:12]:
        print("       - " + problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
