#!/usr/bin/env python3
"""Runs the real WallpaperManager and WallpaperView (Settings > Wallpaper) against the fake system and real pictures.
usage: wallpaper_service_test.py [--python PY]

What this proves: nothing runs while the wallpaper is off and the page is closed; the folder is listed once
with find (pictures only) and other wallpaper programs are looked for once when the page opens; only a known
wallpaper program can be stopped; a screen's own picture wins over the slideshow and the common one; the
slideshow timer runs only while it is on; the view decodes a real picture once at the screen's pixels, uncached,
fades a new one in and lets the old one go, keeps the old one when a picture is broken, and keeps nothing when
there is no picture. It does not prove how Hyprland stacks the background layer."""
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

EXPECTED_CHECKS = 21
# Warnings the failure steps cause on purpose; each must appear exactly once.
EXPECTED_WARNINGS = ("[Wallpaper] The picture could not be loaded", "QML Image: Error decoding: file://")


def png(width: int, height: int, rgb: tuple) -> bytes:
    """A small solid-colour PNG, written without any imaging library."""
    import struct, zlib
    row = b"\x00" + bytes(rgb) * width
    raw = row * height
    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def write_pictures(work: Path) -> None:
    pics = work / "pics"
    pics.mkdir()
    (pics / "a-blue.png").write_bytes(png(1600, 1000, (30, 60, 200)))
    (pics / "b-red.png").write_bytes(png(1600, 1000, (200, 40, 40)))
    (pics / "c-green.png").write_bytes(png(1600, 1000, (40, 160, 60)))
    (pics / "broken.png").write_bytes(b"not a picture")
    (pics / "notes.txt").write_text("not a picture")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="wallpaper-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        write_pictures(work)
        (work / "Test.qml").write_text((HERE / "WallpaperService.qml.tmpl").read_text().replace("WORK_DIR", str(work / "pics")))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "40"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    checks, warnings = [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            checks.append(json.loads(line.split("RESULT ", 1)[1]))
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)
    for expected in EXPECTED_WARNINGS:
        seen = [w for w in warnings if expected in w]
        if len(seen) != 1:
            print(f"FAIL: the warning {expected!r} was logged {len(seen)} times, expected once")
            return 1
    warnings = [w for w in warnings if not any(e in w for e in EXPECTED_WARNINGS)]

    problems = [f"{c['label']} ({c['detail']})" for c in checks if not c["ok"]]
    if len(checks) != EXPECTED_CHECKS:
        problems.append(f"{len(checks)} checks reported, expected {EXPECTED_CHECKS}")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems += [f"qt warning: {w[:200]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} wallpaper-service: {len(checks)}/{EXPECTED_CHECKS} checks")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
