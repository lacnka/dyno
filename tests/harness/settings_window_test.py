#!/usr/bin/env python3
"""Loads the real SettingsWindow with stand-in services and opens every page.
usage: settings_window_test.py [--python PY] [--dump FILE] [--ids a,b]

What this proves: every page named in SettingsCatalog.js loads its own file without Qt warnings
and shows content; old page ids open the right page; search ranks, opens and scrolls to the
setting it names; the Sound & Display page drives the levels service; every searchable entry
exists on its page. It does not prove how a page looks (see the rendered screenshots) or that
a control writes the right preference."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import struct
import tempfile
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]

CATALOG = "components/settings/SettingsCatalog.js"


def solid_png(path: Path, width: int, height: int, rgb: tuple[int, int, int]) -> None:
    """A small one-colour PNG written with the standard library only."""
    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    rows = b"".join(b"\x00" + bytes(rgb) * width for _ in range(height))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))


def preference_lines() -> str:
    shell = (PROJECT / "shell.qml").read_text()
    block = shell[shell.index("JsonAdapter {"):]
    props = re.findall(r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M)
    return "\n".join(f"        property {kind} {name}: {default}" for kind, name, default in props)


def catalog() -> dict:
    """The pages and entries of SettingsCatalog.js."""
    node = subprocess.run(
        ["node", "-e", f"const l=require('./tests/unit/_load.cjs');const m=l('{CATALOG}');"
         "console.log(JSON.stringify({pages:m.pages(),entries:m.entries()}))"],
        cwd=PROJECT, capture_output=True, text=True, check=True)
    return json.loads(node.stdout)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    parser.add_argument("--dump", help="write what every page contains to FILE")
    parser.add_argument("--ids", help="comma separated page ids (default: all)")
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    info = catalog()
    ids = args.ids.split(",") if args.ids else [p["id"] for p in info["pages"]]
    components = {p["id"]: p["component"] for p in info["pages"]}
    work = Path(tempfile.mkdtemp(prefix="settings-window-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        subprocess.run([sys.executable, "-I", str(HERE / "gen_mocks.py"), str(PROJECT), str(work / "mocks")],
                       check=True, stdout=subprocess.DEVNULL)
        # A Downloads stand-in for Settings > VPN: two VPN files and one that is not.
        vpn_dir = work / "vpn"
        vpn_dir.mkdir()
        for name in ("office.conf", "home.ovpn", "notes.txt"):
            (vpn_dir / name).write_text("# test\n")
        # Sample pictures for Settings > Wallpaper (a release archive has no docs/images).
        pictures_dir = work / "pictures"
        pictures_dir.mkdir()
        for name, rgb in (("dashboard-dark.png", (40, 44, 60)), ("hero-dark.png", (16, 16, 20)),
                          ("island-dark.png", (90, 60, 40)), ("settings-light.png", (230, 232, 240))):
            solid_png(pictures_dir / name, 160, 100, rgb)
        template = (HERE / "SettingsWindow.qml.tmpl").read_text()
        qml = template.replace("VPN_DIR", str(vpn_dir)).replace("PICTURES_DIR", str(pictures_dir)).replace("PREFS_PROPS", preference_lines()).replace("PAGE_IDS", json.dumps(ids)) \
            .replace("ICON_PACKS_JSON", json.dumps({p.stem: p.read_text() for p in sorted((PROJECT / "assets" / "icon-styles").glob("*.json"))})) \
            .replace("ENTRY_TITLES", json.dumps([{"page": e["page"], "title": e["title"], "top": e.get("top", False)} for e in info["entries"]]))
        (work / "Test.qml").write_text(qml)
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "900"],
            capture_output=True, text=True, timeout=960)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings, checks = {}, [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            if record.get("scenario"):
                checks.append(record)
            else:
                steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []
    for page in ids:
        record = steps.get(page)
        if record is None:
            problems.append(f"page '{page}' was not reported")
        elif not record["loaded"] or record["height"] <= 0 or len(record["items"]) < 3:
            problems.append(f"page '{page}' did not load or is empty (height {record['height']}, {len(record['items'])} items)")
        elif components.get(page) and record.get("type") != components[page]:
            problems.append(f"page '{page}' loaded {record.get('type')!r}, expected {components[page]!r}")

    for check in checks:
        if not check["ok"]:
            problems.append(f"{check['label']} ({check['detail']})")
    if not checks:
        problems.append("no behaviour checks were reported")
    if "HARNESS_DONE" not in proc.stdout:
        problems.append(f"the run did not come to its end; the last check was {checks[-1]['label'] if checks else 'none'}")

    if args.dump:
        Path(args.dump).write_text(json.dumps(steps, indent=1, sort_keys=True))
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:220]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" settings-window: {len(steps)}/{len(ids)} pages, {len(checks)} checks")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
