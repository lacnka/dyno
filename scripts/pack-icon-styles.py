#!/usr/bin/env python3
"""Build the packed icon styles in assets/icon-styles/ (R61).

Each style is one compact JSON file holding all of DynoShell's UI icons
(the keys of scripts/icon-map.json, the battery excluded as before) drawn
from one open-source icon set. The shell turns a body into an SVG data URL
at run time, so a style costs one small file and no extra folders.

Input: the @iconify-json packages of the sets (npm), unpacked so that
<source>/<set>/package/icons.json exists. They are read as data only.
The per-set name maps are scripts/icon-styles/maps/<set>.json (DynoShell
icon key -> the set's icon name; "name@20" picks Fluent's 20 px drawing,
"!name" means the set has one drawing for every style).

    python3 -I scripts/pack-icon-styles.py --source DIR [--check]

--check only reports what would be written and the total size.
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "scripts" / "icon-styles" / "maps"
OUT = ROOT / "assets" / "icon-styles"

# id, label, set, name patterns tried in order ({n} = mapped name, {s} = size).
STYLES = [
    ("phosphor", "Phosphor", "ph", ["{n}"]),
    ("phosphor-light", "Phosphor Light", "ph", ["{n}-light", "{n}"]),
    ("phosphor-bold", "Phosphor Bold", "ph", ["{n}-bold", "{n}"]),
    ("phosphor-fill", "Phosphor Fill", "ph", ["{n}-fill", "{n}"]),
    ("phosphor-duotone", "Phosphor Duotone", "ph", ["{n}-duotone", "{n}"]),
    ("material-rounded", "Material Symbols Rounded", "material-symbols", ["{n}-outline-rounded", "{n}-rounded", "{n}"]),
    ("material-rounded-fill", "Material Symbols Rounded Fill", "material-symbols", ["{n}-rounded", "{n}"]),
    ("fluent", "Fluent", "fluent", ["{n}-{s}-regular"]),
    ("fluent-fill", "Fluent Fill", "fluent", ["{n}-{s}-filled", "{n}-{s}-regular"]),
    ("tabler", "Tabler", "tabler", ["{n}"]),
    ("tabler-fill", "Tabler Fill", "tabler", ["{n}-filled", "{n}"]),
    ("solar", "Solar Linear", "solar", ["{n}-linear"]),
    ("heroicons", "Heroicons", "heroicons", ["{n}"]),
    ("iconoir", "Iconoir", "iconoir", ["{n}"]),
    ("hugeicons", "Hugeicons", "hugeicons", ["{n}"]),
]

LICENCES = {
    "ph": ("Phosphor Icons", "MIT", "https://phosphoricons.com"),
    "material-symbols": ("Material Symbols (Google)", "Apache-2.0", "https://fonts.google.com/icons"),
    "fluent": ("Fluent UI System Icons (Microsoft)", "MIT", "https://github.com/microsoft/fluentui-system-icons"),
    "tabler": ("Tabler Icons", "MIT", "https://tabler.io/icons"),
    "solar": ("Solar Icon Set (480 Design)", "CC-BY-4.0", "https://www.figma.com/community/file/1166831539721848736"),
    "heroicons": ("Heroicons (Tailwind Labs)", "MIT", "https://heroicons.com"),
    "iconoir": ("Iconoir", "MIT", "https://iconoir.com"),
    "hugeicons": ("Hugeicons Stroke Rounded", "MIT", "https://hugeicons.com"),
}

ALLOWED_TAGS = {"path", "g", "circle", "rect", "ellipse", "line", "polyline", "polygon",
                "defs", "linearGradient", "radialGradient", "stop", "use"}



FLAG = re.compile(r"\s*,?\s*([01])")
NUM = re.compile(r"\s*,?\s*(-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")


def fmt(value: float, places: int) -> str:
    out = f"{round(value, places):.{places}f}".rstrip("0").rstrip(".") if places else str(round(value))
    if out in ("-0", "", "-"):
        out = "0"
    if out.startswith("0."):
        out = out[1:]
    elif out.startswith("-0."):
        out = "-" + out[2:]
    return out


def path_data(d: str, places: int) -> str:
    """Re-writes path data with rounded numbers. Arc flags are single digits
    that may be written without spaces, so arcs are read by the grammar."""
    out = []
    i, cmd, args_in_cmd = 0, "", 0
    prev_num = False
    while i < len(d):
        ch = d[i]
        if ch in " ,\t\n\r":
            i += 1
            continue
        if ch.isalpha():
            cmd = ch
            args_in_cmd = 0
            out.append(ch)
            prev_num = False
            i += 1
            continue
        if cmd in "Aa" and args_in_cmd % 7 in (3, 4):
            m = FLAG.match(d, i)
            if not m:
                raise ValueError(f"bad arc flag at {i} in {d[:60]}")
            out.append((" " if prev_num else "") + m.group(1))
            prev_num = True
            i = m.end()
            args_in_cmd += 1
            continue
        m = NUM.match(d, i)
        if not m:
            raise ValueError(f"bad path data at {i}: {d[i:i + 20]}")
        text = fmt(float(m.group(1)), places)
        sep = " " if prev_num and not text.startswith("-") else ""
        out.append(sep + text)
        prev_num = True
        i = m.end()
        args_in_cmd += 1
    return "".join(out)


def minify(body: str, size: float) -> str:
    """Rounds numbers (1 place on a 24 grid, none on a 256 grid) and squeezes
    white space; currentColor becomes white so the shell can tint."""
    places = 1 if size <= 32 else 0
    body = re.sub(r'\sd="([^"]*)"', lambda m: ' d="' + path_data(m.group(1), places) + '"', body)
    body = re.sub(r'\s(cx|cy|r|rx|ry|x|y|x1|y1|x2|y2|width|height|stroke-width)="(-?[\d.]+)"',
                  lambda m: f' {m.group(1)}="{fmt(float(m.group(2)), places + 1)}"', body)
    body = re.sub(r"\s+", " ", body).replace("> <", "><")
    return body.replace("currentColor", "#fff")


def lookup(data: dict, name: str):
    """An icon or an alias of one (rotation and flips applied)."""
    icons, aliases = data["icons"], data.get("aliases", {})
    seen = 0
    transform = []
    w = h = None
    while name not in icons:
        a = aliases.get(name)
        if not a or seen > 8:
            return None
        if a.get("rotate") or a.get("hFlip") or a.get("vFlip"):
            transform.append(a)
        w = w or a.get("width")
        h = h or a.get("height")
        name = a["parent"]
        seen += 1
    icon = icons[name]
    w = w or icon.get("width") or data.get("width") or 16
    h = h or icon.get("height") or data.get("height") or 16
    body = icon["body"]
    for a in transform:
        parts = []
        if a.get("rotate"):
            parts.append(f"rotate({90 * a['rotate']} {w / 2} {h / 2})")
        if a.get("hFlip"):
            parts.append(f"translate({w} 0) scale(-1 1)")
        if a.get("vFlip"):
            parts.append(f"translate(0 {h}) scale(1 -1)")
        body = f'<g transform="{" ".join(parts)}">{body}</g>'
    return body, w, h


def slash(w: float, h: float) -> str:
    """A diagonal stroke for an "off" icon the set has no drawing for."""
    sw = max(w, h) / 12
    return (f'<path d="M{w * 0.12:g} {h * 0.12:g}L{w * 0.88:g} {h * 0.88:g}" stroke="#fff" '
            f'stroke-width="{sw:g}" stroke-linecap="round" fill="none"/>')


def build(source: Path) -> dict:
    keys = [k for k in json.loads((ROOT / "scripts" / "icon-map.json").read_text()) if not k.startswith("_")]
    datasets = {}
    packs = {}
    for sid, label, iset, patterns in STYLES:
        if iset not in datasets:
            datasets[iset] = json.loads((source / iset / "package" / "icons.json").read_text())
        data = datasets[iset]
        names = json.loads((MAPS / f"{iset}.json").read_text())
        icons = {}
        dw, dh = data.get("width") or 16, data.get("height") or 16
        for key in keys:
            raw = names[key]
            single = raw.startswith("!")
            base, _, size = raw.lstrip("!").partition("@")
            tries = [base] if single else [p.format(n=base, s=size or "24") for p in patterns]
            found = None
            for t in tries:
                found = lookup(data, t)
                if found:
                    break
            if not found:
                raise SystemExit(f"{sid}: no icon for {key} (tried {tries})")
            body, w, h = found
            tags = set(re.findall(r"<([a-zA-Z]+)", body))
            if not tags <= ALLOWED_TAGS:
                raise SystemExit(f"{sid}: {key} uses {sorted(tags - ALLOWED_TAGS)}")
            icons[key] = [minify(body, max(w, h)), w, h]
        # An "off" icon drawn the same as its "on" icon gets a slash.
        for key in keys:
            if key.endswith("-off") and key[:-4] in icons and icons[key][0] == icons[key[:-4]][0]:
                body, w, h = icons[key]
                icons[key] = [body + slash(w, h), w, h]
        compact = {}
        for key, (body, w, h) in icons.items():
            compact[key] = body if (w, h) == (dw, dh) else [body, w, h]
        name, licence, url = LICENCES[iset]
        packs[sid] = {"id": sid, "label": label, "set": name, "licence": licence, "url": url,
                      "w": dw, "h": dh, "icons": compact}
    return packs


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, type=Path)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    packs = build(args.source)
    total = 0
    for sid, pack in packs.items():
        text = json.dumps(pack, separators=(",", ":"), ensure_ascii=False)
        total += len(text.encode())
        if not args.check:
            OUT.mkdir(parents=True, exist_ok=True)
            (OUT / f"{sid}.json").write_text(text + "\n", encoding="utf-8")
        print(f"{sid:24} {len(text.encode()) / 1024:7.1f} KiB")
    print(f"total {total / 1024:.1f} KiB in {len(packs)} styles")
    return 0


if __name__ == "__main__":
    sys.exit(main())
