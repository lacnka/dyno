#!/usr/bin/env python3
"""Write DynoShell's icons from Lucide (ISC licence) in one style.

Usage: scripts/import-icons.py <path to an unpacked lucide-static package>

Every icon in scripts/icon-map.json is read from <package>/icons/<lucide>.svg
(or scripts/icons-own/<name>.svg for a name starting with '='), its shapes are
kept as they are and written with DynoShell's attributes: a white 1.75 stroke
with round caps and joins (the shell tints it when it draws it). The battery
icons are not in the map and are left alone.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STROKE = "1.75"
HEADER = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
          f'stroke="#FFFFFF" stroke-width="{STROKE}" stroke-linecap="round" stroke-linejoin="round">')
SHAPES = re.compile(r"<(path|circle|rect|line|polyline|polygon|ellipse)\b[^>]*/>", re.S)


def shapes(svg_text: str) -> list[str]:
    found = []
    for m in SHAPES.finditer(svg_text):
        tag = re.sub(r"\s+", " ", m.group(0)).replace(" />", "/>")
        # Dots are filled; keep them in the same white as the strokes.
        tag = tag.replace('fill="currentColor"', 'fill="#FFFFFF"')
        found.append(tag)
    if not found:
        raise ValueError("no shapes")
    return found


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    package = Path(sys.argv[1])
    mapping = json.loads((ROOT / "scripts" / "icon-map.json").read_text())
    for name, source in mapping.items():
        if name.startswith("_"):
            continue
        if source.startswith("="):
            path = ROOT / "scripts" / "icons-own" / (source[1:] + ".svg")
        else:
            path = package / "icons" / (source + ".svg")
        body = "\n".join("  " + s for s in shapes(path.read_text()))
        out = ROOT / "assets" / "icons" / (name + ".svg")
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(HEADER + "\n" + body + "\n</svg>\n")
    licence = package / "LICENSE"
    if licence.exists():
        (ROOT / "assets" / "icons" / "LICENSE-lucide.txt").write_text(licence.read_text())
    return 0


if __name__ == "__main__":
    sys.exit(main())
