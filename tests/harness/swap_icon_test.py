#!/usr/bin/env python3
"""Loads the real SwapIcon and checks the R54 on/off swap: the first icon is
shown at once, a change fades the old icon out and the new one in exactly
once and then rests, quick changes end on the last icon, and with motion off
the swap is instant.
usage: swap_icon_test.py [--python PY]"""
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

TEST_QML = r"""
import QtQuick
import "project/components/layout"

Item {
    width: 100; height: 60

    QtObject {
        id: motionOn
        property real speed: 1
        property QtObject global: QtObject {
            function durationFor(base) { return base }
        }
        function durationFor(channel) { return 100 }
        function easingFor(channel) { return Easing.OutCubic }
        function overshootFor(channel) { return 0 }
    }
    QtObject {
        id: motionOff
        property QtObject global: QtObject {
            function durationFor(base) { return 0 }
        }
        function durationFor(channel) { return 0 }
        function easingFor(channel) { return Easing.Linear }
        function overshootFor(channel) { return 0 }
    }
    QtObject { id: settingsOn; property color textOnSurfaceColor: "white"; property var motion: motionOn }
    QtObject { id: settingsOff; property color textOnSurfaceColor: "white"; property var motion: motionOff }

    SwapIcon { objectName: "on"; settings: settingsOn; width: 24; height: 24; icon: "a.svg" }
    SwapIcon { objectName: "off"; x: 40; settings: settingsOff; width: 24; height: 24; icon: "a.svg" }
}
"""

RUN = r"""
import sys
from PySide6.QtCore import QTimer, QUrl, QObject
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView
app = QGuiApplication([])
view = QQuickView()
view.setSource(QUrl.fromLocalFile(sys.argv[1]))
if view.status() != QQuickView.Status.Ready:
    for e in view.errors():
        print('E|' + e.toString())
    sys.exit(3)
view.show()
root = view.rootObject()
on = root.findChild(QObject, 'on')
off = root.findChild(QObject, 'off')
def name(icon):
    return str(icon.property('source').toString()).rsplit('/', 1)[-1]
steps = []
def at(ms, fn):
    steps.append((ms, fn))
def check(label, ok):
    print(('ok|' if ok else 'FAIL|') + label)
at(50, lambda: check('first icon shown at once', name(on) == 'a.svg' and not on.property('swapping')))
def change():
    on.setProperty('icon', 'b.svg')
    off.setProperty('icon', 'b.svg')
at(100, change)
at(110, lambda: check('a change starts one swap', on.property('swapping') and name(on) == 'a.svg'))
at(160, lambda: check('old icon fades out first', on.property('opacity') < 0.9))
at(600, lambda: check('swap ends on the new icon and rests',
                      name(on) == 'b.svg' and not on.property('swapping') and abs(on.property('opacity') - 1) < 1e-6))
at(600, lambda: check('motion off swaps at once', name(off) == 'b.svg' and abs(off.property('opacity') - 1) < 1e-6))
def quick():
    on.setProperty('icon', 'c.svg')
    on.setProperty('icon', 'd.svg')
    on.setProperty('icon', 'e.svg')
at(650, quick)
at(1200, lambda: check('quick changes end on the last icon', name(on) == 'e.svg' and not on.property('swapping')))
def same():
    on.setProperty('icon', 'e.svg')
at(1250, same)
at(1260, lambda: check('the same icon does not swap', not on.property('swapping')))
for ms, fn in steps:
    QTimer.singleShot(ms, fn)
QTimer.singleShot(1400, app.quit)
app.exec()
"""


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()
    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="swap-icon-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text(TEST_QML)
        (work / "run.py").write_text(RUN)
        env = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
        proc = subprocess.run([args.python, "-I", str(work / "run.py"), str(work / "Test.qml")],
                              capture_output=True, text=True, timeout=60, env=env)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    lines = proc.stdout.splitlines()
    passed = [line for line in lines if line.startswith("ok|")]
    problems = [line.split("|", 1)[1] for line in lines if line.startswith(("FAIL|", "E|"))]
    problems += [f"qt warning: {line[:160]}" for line in proc.stderr.splitlines()
                 if ("qml" in line.lower() and "a.svg" not in line and ".svg" not in line)]
    expected = 7
    if len(passed) != expected and not problems:
        problems.append(f"only {len(passed)}/{expected} checks ran")
    print(f"{'FAIL' if problems else 'ok  '} swap-icon: {len(passed)}/{expected} checks")
    for problem in problems[:10]:
        print("       - " + problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
