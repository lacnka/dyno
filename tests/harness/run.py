#!/usr/bin/env python3
"""Headless Island regression harness.

Instantiates the REAL Island, IslandSettings and popup layers under Qt Quick
(offscreen) with stubbed Quickshell modules and auto-generated service mocks,
drives scripted popup scenarios, and checks invariants on every settled step.

It needs a Python that has PySide6 (pip install PySide6). Point to it with
--python or $QTPY. Without PySide6 the run is skipped (exit code 0, "SKIPPED").

What it does NOT cover: Quickshell types (FileView, Process, layer-shell,
Hyprland), real pointer hover and input masks, multiple monitors, performance,
and transient frames (only settled states are compared). See docs/TESTING.md.

usage:
  run.py [--python PY] [--scenario NAME ...] [--save DIR] [--project DIR]
"""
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
TOLERANCE = 0.5  # px


def has_pyside(python: str) -> bool:
    try:
        return subprocess.run(
            [python, "-c", "import PySide6.QtQuick"], capture_output=True
        ).returncode == 0
    except OSError:
        return False


def run_scenario(python: str, project: Path, name: str) -> dict:
    scenario = json.loads((HERE / "scenarios" / f"{name}.json").read_text())
    work = Path(tempfile.mkdtemp(prefix="island-harness-"))
    try:
        (work / "project").symlink_to(project)
        subprocess.run(
            [sys.executable, "-I", str(HERE / "gen_mocks.py"), str(project), str(work / "mocks")],
            check=True, stdout=subprocess.DEVNULL,
        )

        # Mirror the persisted preferences declared in shell.qml's JsonAdapter.
        shell = (project / "shell.qml").read_text()
        block = shell[shell.index("JsonAdapter {"):]
        props = re.findall(
            r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M
        )
        lines = []
        for kind, prop, default in props:
            lines.append(f"        property {kind} {prop}: {default}")

        template = (HERE / "Harness.qml.tmpl").read_text()
        (work / "Harness.qml").write_text(
            template.replace("PREFS_PROPS", "\n".join(lines))
                    .replace("SCENARIO_JSON", json.dumps(scenario))
                    # R61: the packed icon styles, served by the FileView stand-in.
                    .replace("ICON_PACKS_JSON", json.dumps({
                        p.stem: p.read_text() for p in sorted((HERE.parent.parent / "assets" / "icon-styles").glob("*.json"))}))
        )

        timeout = max(30, len(scenario) * 5 + 20)
        proc = subprocess.run(
            [python, str(HERE / "qt_runner.py"), str(HERE / "stubs"),
             str(work / "Harness.qml"), str(timeout)],
            capture_output=True, text=True, timeout=timeout + 60,
        )
    finally:
        shutil.rmtree(work, ignore_errors=True)

    results, warnings = [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            results.append(json.loads(line.split("RESULT ", 1)[1]))
        elif line.startswith(("W|", "C|", "E|", "F|")) or "TIMEOUT" in line:
            warnings.append(line)
    return {
        "scenario": name, "steps": len(scenario), "results": results,
        "warnings": warnings, "returncode": proc.returncode,
        "stderr": proc.stderr[-2000:],
    }


def invariant_violations(step: dict) -> list[str]:
    """Properties that must hold whenever the island has settled."""
    found = []
    if not step.get("settled"):
        found.append("never settled within 4 s")
    surface, target = step["surface"], step["target"]
    for key, label in (("w", "width"), ("h", "height"), ("r", "radius")):
        if abs(surface[key] - target[key]) > TOLERANCE:
            found.append(f"surface {label} {surface[key]} != target {target[key]}")
    live = step.get("live", {})
    if live.get("mode") == "hud" and not step["moduleOpen"]:
        if surface["w"] < live["hudW"] - TOLERANCE:
            found.append(f"hud surface width {surface['w']} < {live['hudW']}")
        if abs(surface["h"] - live["pillH"]) > TOLERANCE:
            found.append(f"hud surface height {surface['h']} != {live['pillH']}")
    if step["contentMode"] == "transition":
        found.append("contentMode stuck at 'transition'")
    stale = [name for name, closing in step["closing"].items() if closing]
    if stale:
        found.append("stale closing flags: " + ", ".join(stale))
    if len(step["viewports"]) != 8:
        found.append(f"only {len(step['viewports'])} of 8 popup viewports found: the checks on them prove nothing")
    visible = [name for name, vp in step["viewports"].items() if vp["visible"]]
    if len(visible) > 1:
        found.append("several popup viewports visible: " + ", ".join(visible))
    if step["activePopup"] == "" and not step["moduleOpen"] and visible:
        found.append("popup viewport visible while the module is closed: " + ", ".join(visible))
    return found


def reveal_problems(step: dict, start: float = 0.35) -> list[str]:
    """While the module opens, its viewport stays inside the surface and its
    opacity never runs ahead of how far the surface has grown."""
    found = []
    samples = [s for s in step.get("samples", []) if s["vis"] and s["open"]]
    if not samples:
        return found
    for s in samples:
        left, right = s["vx"], s["vx"] + s["vw"]
        if left < s["sx"] - 0.6 or right > s["sx"] + s["sw"] + 0.6:
            found.append(f"module viewport [{left}, {right}] sticks out of the surface "
                         f"[{s['sx']}, {s['sx'] + s['sw']}]")
        if s["vh"] > s["sh"] + 0.6:
            found.append(f"module viewport height {s['vh']} > surface height {s['sh']}")
    # While the module is being revealed its opacity follows the morph
    # progress through the reveal window (hidden until `start`, complete at 1).
    for s in samples:
        if s["cm"] != "transition":
            continue                           # module already open: switching popups keeps it as it is
        t = max(0.0, min(1.0, (s["mp"] - start) / (1 - start)))
        allowed = t * t * (3 - 2 * t)
        if s["op"] > allowed + 0.03:
            found.append(f"module opacity {s['op']} ahead of the morph (progress {s['mp']}, allowed {allowed:.2f})")
    return found


def close_fade_problems(step: dict) -> list[str]:
    """While a popup closes, its content fades out before the shrinking surface cuts into it
    (R48): once the viewport is shorter than 90 % of the content, the content is mostly gone."""
    found = []
    for s in step.get("samples", []):
        for f in s.get("fades", []):
            if f["ch"] > 0 and f["fh"] < f["ch"] * 0.9 and f["fo"] > 0.35:
                found.append(f"{f['name']} closing: viewport {f['fh']} of {f['ch']} px with the content "
                             f"still at opacity {f['fo']}")
    return found


def corner_problems(step: dict) -> list[str]:
    """Popups stay loaded. The cards of a shown one follow the corners of the surface; a closed one
    is not told about them, or all of them would be worked out at every step of a morph."""
    if len(step["popupRadii"]) != 8:
        return [f"{len(step['popupRadii'])} popups with corners, expected 8"]
    return [f"the corners of {p['name']} are made from {p['radius']}, expected "
            f"{step['surfaceRadius'] if p['visible'] else 0} ({'shown' if p['visible'] else 'closed'})"
            for p in step["popupRadii"]
            if abs(p["radius"] - (step["surfaceRadius"] if p["visible"] else 0)) > TOLERANCE]


def badged(step: dict) -> bool:
    """The island is the workspace badge circle or the notification banner: the idle width and
    hover rules do not apply."""
    if step.get("notif", {}).get("bannerShown"):
        return True
    return bool(step.get("workspaces", {}).get("badge")) and not step["moduleOpen"]


def media_width_problems(steps: list[dict]) -> list[str]:
    """The idle surface with the player is wider than without it by exactly the
    cover on the left (R53: no mirrored space on the right, where the old waveform was)."""
    plain = next((s for s in steps
                  if s["label"] == "idle" and not s["moduleOpen"]), None)
    if plain is None:
        return []
    found = []
    for step in steps:
        if badged(step):
            continue
        live = step.get("live", {})
        if (live.get("mediaVisible") and not live.get("mode")
                and not step["moduleOpen"] and step["activePopup"] == ""
                and not step.get("hovered")):
            # The charging indicator, when shown, widens the surface by its own width.
            plain_extra = plain.get("power", {}).get("extraW", 0) + plain.get("privacy", {}).get("extraW", 0)
            extra = step.get("power", {}).get("extraW", 0) + step.get("privacy", {}).get("extraW", 0)
            want = plain["surface"]["w"] - plain_extra + live["mediaExtraW"] + extra
            got = step["surface"]["w"]
            if abs(got - want) > 1.0:
                found.append(f"step '{step['label']}': media idle width {got}, expected {want:.1f} "
                             f"(plain {plain['surface']['w']} + decoration {live['mediaExtraW']:.1f})")
    return found


def hover_radius_problems(steps: list[dict]) -> list[str]:
    """Idle at rest is a pill (radius = half its height). Hovered, it is a box
    whose corners follow the content (concentric rule); a live HUD stays a pill."""
    found = []
    for step in steps:
        if badged(step):
            continue
        if step["moduleOpen"] or step["activePopup"] != "":
            continue
        surface, live = step["surface"], step.get("live", {})
        pill = surface["h"] / 2
        if step.get("hovered") and not live.get("mode"):
            if abs(surface["r"] - live["hoverRadius"]) > TOLERANCE:
                found.append(f"step '{step['label']}': hovered radius {surface['r']} != {live['hoverRadius']:.2f}")
            if not 0 < surface["r"] < pill - TOLERANCE:
                found.append(f"step '{step['label']}': hovered surface should be a box, radius {surface['r']} "
                             f"vs pill {pill}")
            if abs(surface["h"] - live["expandedH"]) > TOLERANCE:
                found.append(f"step '{step['label']}': hovered height {surface['h']} != {live['expandedH']}")
        else:
            want = notch_of(step)[1] or pill
            if abs(surface["r"] - want) > TOLERANCE:
                found.append(f"step '{step['label']}': resting surface should be a pill, radius {surface['r']} "
                             f"vs {want}")
    return found


def idle_centre_problems(steps: list[dict]) -> list[str]:
    """Hovered idle: the clock row and the date are centred on the surface without media; with the
    media player they are centred in the room right of the cover (R53)."""
    found = []
    for step in steps:
        if badged(step):
            continue
        if not step.get("hovered") or step["moduleOpen"] or step.get("live", {}).get("mode"):
            continue
        centres = step["idleCentres"]
        if not step.get("live", {}).get("mediaVisible") and centres["shift"] != 0:
            found.append(f"step '{step['label']}': the text is shifted by {centres['shift']} px without media")
        # The cover is decoded for one size while the surface grows (R53):
        # a size that followed the animation decoded the image every frame.
        decode = {s["idleCentres"]["coverDecode"] for s in steps if "idleCentres" in s}
        if len(decode) > 1:
            found.append(f"step '{step['label']}': the idle cover is decoded at several sizes {sorted(decode)}")
        want = centres["surface"] + centres["shift"]
        for part in ("header", "date"):
            if abs(centres[part] - want) > 1.0:
                found.append(f"step '{step['label']}': {part} centre {centres[part]} is off its centre "
                             f"{want} (surface {centres['surface']}, shift {centres['shift']})")
    return found


def power_problems(steps: list[dict]) -> list[str]:
    """The clock is written with the chosen separator; the charging indicator is a bolt or a
    dot right of the clock, only while charging or plugged in, widens the resting surface by
    exactly its own width, and blinks only when motion is allowed."""
    import re

    found = []
    plain = next((s for s in steps if s["label"] == "idle" and not s["moduleOpen"]), None)
    for step in steps:
        if badged(step):
            continue
        power = step.get("power")
        if power is None:
            continue
        label = step["label"]
        sep = power["separator"] if power["separator"] in (".", ":") else "."
        if not re.fullmatch(r"\d\d" + re.escape(sep) + r"\d\d", power["clockText"]):
            found.append(f"step '{label}': clock reads {power['clockText']!r}, expected hours{sep}minutes")

        # R50: Settings > Island can turn the indicator off; on, it follows the power state.
        want_mode = power["source"] if power["pref"] else ""
        if power["mode"] != want_mode:
            found.append(f"step '{label}': indicator mode {power['mode']!r}, expected {want_mode!r} "
                         f"(power {power['source']!r}, turned on {power['pref']})")
        if power["mode"] in ("charging", "plugged"):
            if not power["shown"]:
                found.append(f"step '{label}': mode {power['mode']} but no indicator is shown")
                continue
            if power["x"] < power["clockRight"] - 0.5:
                found.append(f"step '{label}': indicator at {power['x']} is not right of the clock "
                             f"(clock ends at {power['clockRight']})")
            # R67: not under an open module or popup, where the idle content is faded out.
            covered = step["moduleOpen"] or step["activePopup"] != ""
            want_blink = power["motionOn"] and not power["lowResource"] and not covered
            if power["blinking"] != want_blink:
                found.append(f"step '{label}': blinking is {power['blinking']}, expected {want_blink}")
            # The blink steps at no more than 10 frames a second (R46: a full-rate fade cost
            # about 12 % CPU for as long as the charger was plugged in).
            if power["blinkRunning"] != want_blink:
                found.append(f"step '{label}': blink timer running is {power['blinkRunning']}, expected {want_blink}")
            if power["blinkFrameMs"] < 100:
                found.append(f"step '{label}': blink redraws every {power['blinkFrameMs']} ms (< 100)")
            if not want_blink and power["pulse"] != 1:
                found.append(f"step '{label}': not blinking but the glyph is dimmed to {power['pulse']}")
        elif power["shown"] or power["extraW"] != 0:
            found.append(f"step '{label}': indicator shown with no charger (mode {power['mode']!r})")
        if power["mode"] not in ("charging", "plugged") and power["blinkRunning"]:
            found.append(f"step '{label}': blink timer runs with no charger")

        resting = (not step["moduleOpen"] and step["activePopup"] == "" and not step.get("hovered")
                   and not step.get("live", {}).get("mode") and not step.get("live", {}).get("mediaVisible"))
        if resting and plain is not None and plain is not step:
            privacy = step.get("privacy", {}).get("extraW", 0)
            want = (plain["surface"]["w"] - plain["power"]["extraW"] - plain.get("privacy", {}).get("extraW", 0)
                    + power["extraW"] + privacy)
            if abs(step["surface"]["w"] - want) > 1.0:
                found.append(f"step '{label}': resting width {step['surface']['w']}, expected {want:.1f} "
                             f"(plain {plain['surface']['w']} + indicator {power['extraW']} + privacy {privacy})")
    return found


def notification_problems(steps: list[dict], scenario: str) -> list[str]:
    """A banner turns the resting island into a card of the banner's size with its content shown and
    the idle content hidden, and shrinks back to the pill when it goes. The notification centre opens
    out of the island: the surface is the module, the gap, the popup and the inset. No banner shows
    while the island is open; a click on the banner opens the centre."""
    if scenario != "notifications":
        return []
    found = []
    tol = 1.0
    want = {
        "banner": "banner", "banner-actions": "banner", "banner-again": "banner",
        "banner-alert": "banner", "banner-quiet": "banner", "banner-multiline": "banner",
        "banner-multiline-off": "pill",
        "idle": "pill", "banner-off": "pill", "done": "pill",
        "open-centre": "centre", "more-notifications": "centre", "banner-while-open": "centre",
        "banner-click": "centre",
    }
    for step in steps:
        label, n, surf = step["label"], step["notif"], step["surface"]
        kind = want.get(label)
        if kind == "banner":
            if not n["bannerShown"] or n["bannerOpacity"] < 0.99:
                found.append(f"step '{label}': banner shown={n['bannerShown']} at opacity {n['bannerOpacity']}")
            # R67: a sender's line breaks never push the banner text past one line each.
            if n.get("bannerMaxLines", 0) > 1:
                found.append(f"step '{label}': banner text drawn on {n['bannerMaxLines']} lines (one each)")
            if abs(surf["w"] - n["bannerW"]) > tol or abs(surf["h"] - n["bannerH"]) > tol:
                found.append(f"step '{label}': surface {surf['w']}x{surf['h']}, expected the banner {n['bannerW']}x{n['bannerH']}")
            radius = min(n["bannerRadius"], n["bannerH"] / 2)
            if abs(surf["r"] - radius) > tol:
                found.append(f"step '{label}': surface radius {surf['r']}, expected {radius}")
            if n["idleContentOpacity"] > 0.01:
                found.append(f"step '{label}': idle content still visible ({n['idleContentOpacity']}) under the banner")
        elif kind == "pill":
            if n["bannerVisible"] or step["moduleOpen"]:
                found.append(f"step '{label}': banner visible={n['bannerVisible']}, module open={step['moduleOpen']}")
            if abs(surf["h"] - n["pillHeight"]) > tol:
                found.append(f"step '{label}': surface height {surf['h']}, expected the resting island {n['pillHeight']}")
            if n["idleContentOpacity"] < 0.99:
                found.append(f"step '{label}': idle content at opacity {n['idleContentOpacity']}")
        elif kind == "centre":
            if step["activePopup"] != "notifications" or not step["moduleOpen"] or not n["popupOpen"]:
                found.append(f"step '{label}': popup {step['activePopup']!r}, module open={step['moduleOpen']}")
            height = n["moduleHeight"] + n["gap"] + n["popupH"] + n["inset"]
            if abs(surf["h"] - height) > tol:
                found.append(f"step '{label}': surface height {surf['h']}, expected {height} for the centre")
            if n["bannerShown"]:
                found.append(f"step '{label}': a banner shows while the island is open")
    banner = next((s for s in steps if s["label"] == "banner"), None)
    actions = next((s for s in steps if s["label"] == "banner-actions"), None)
    if banner and actions and not actions["notif"]["bannerH"] > banner["notif"]["bannerH"]:
        found.append("a banner with actions is not taller than one without")
    # R53 Accessibility > Hearing: a new banner flashes the Island's edge
    # once (two blinks) only while the visual alert is on, then the edge rests.
    by = {s["label"]: s for s in steps}
    if all(k in by for k in ("banner-again", "banner-alert", "banner-quiet")):
        f0, f1, f2 = (by[k]["notif"]["flashes"] for k in ("banner-again", "banner-alert", "banner-quiet"))
        if f0 != 0:
            found.append(f"the edge flashed {f0} times with the visual alert off")
        if f1 != 1:
            found.append(f"the edge flashed {f1} times for one banner with the visual alert on, expected 1")
        if f2 != f1:
            found.append("the edge flashed again after the visual alert was turned off")
        for k in ("banner-alert", "banner-quiet"):
            if by[k]["notif"]["flashOpacity"] > 0.01:
                found.append(f"step '{k}': the flash did not come to rest (opacity {by[k]['notif']['flashOpacity']})")
    else:
        found.append("visual alert steps missing")
    few = next((s for s in steps if s["label"] == "open-centre"), None)
    many = next((s for s in steps if s["label"] == "more-notifications"), None)
    if few and many and not many["notif"]["popupH"] > few["notif"]["popupH"]:
        found.append("the centre did not grow with more notifications")
    return found


def popup_size_problems(steps: list[dict], scenario: str) -> list[str]:
    """R50: Settings > Popups sets the calendar, weather and notification centre widths and the gap
    of the other popups. Each popup, opened again after the change, is exactly as much wider (or
    narrower) as its width setting changed, and sits as much lower as the gap grew."""
    if scenario != "popup-sizes":
        return []
    want_dw = {"calendar-clock": 100, "weather": -20, "notifications": 120}
    want_dgap = 30 - 12
    by = {s["label"]: s for s in steps}
    found = []
    for name, dw in want_dw.items():
        a, b = by.get("default:" + name), by.get("sized:" + name)
        if not a or not b:
            found.append(f"{name}: step missing")
            continue
        got = b["surface"]["w"] - a["surface"]["w"]
        if abs(got - dw) > 1:
            found.append(f"{name}: the surface grew by {got:.1f} px, expected {dw} (width setting)")
        va = next((v for v in a["viewports"].values() if v["visible"]), None)
        vb = next((v for v in b["viewports"].values() if v["visible"]), None)
        if not va or not vb:
            found.append(f"{name}: no visible popup viewport")
            continue
        if abs((vb["y"] - va["y"]) - want_dgap) > 1:
            found.append(f"{name}: the popup moved down {vb['y'] - va['y']:.1f} px, expected {want_dgap} (gap setting)")
    return found


def tray_problems(steps: list[dict]) -> list[str]:
    """R50: the System Tray pill can be turned off in Settings > Island; then it counts as empty
    (no pill, no input region) even with tray icons."""
    found = []
    for step in steps:
        t = step.get("tray")
        if t is None:
            continue
        want = t["pref"] and t["count"] > 0
        if t["hasItems"] != want or t["visible"] != want:
            found.append(f"step '{step['label']}': tray shown={t['visible']} hasItems={t['hasItems']}, expected {want} "
                         f"({t['count']} icons, turned on {t['pref']})")
        # R59: the first and last tray item are centred on the pill's round ends.
        if t["visible"]:
            for side, d in zip(("first", "last"), t.get("ends", [])):
                if abs(d - t["h"] / 2) > 0.5:
                    found.append(f"step '{step['label']}': the {side} tray item's centre is {d} px from the pill's "
                                 f"end, expected {t['h'] / 2}")
    return found


def icon_style_problems(steps: list[dict]) -> list[str]:
    """R61: with Lucide an icon is the built-in file; with a packed style it is that style's
    drawing (an SVG data URL), the style's file is the only one read, and the icons on screen that
    show it load (status Ready = 1) and are tinted."""
    found = []
    for step in steps:
        i = step.get("icons")
        if not i:
            continue
        label = step["label"]
        if i["style"] == "lucide":
            if not i["lucide"] or i["loaded"]:
                found.append(f"step '{label}': Lucide should use the built-in files and read no pack ({i})")
            continue
        if not i["packed"] or i["loaded"] != [i["style"]]:
            found.append(f"step '{label}': style {i['style']} not in use ({i})")
        if not i["shown"]:
            found.append(f"step '{label}': no {i['style']} icon found on screen")
        for s in i["shown"]:
            if s["status"] != 1 or not s["tint"]:
                found.append(f"step '{label}': a {i['style']} icon on screen did not load or is not tinted ({s})")
    return found


def weather_sky_problems(steps: list[dict]) -> list[str]:
    """R74: the Weather popup's sky moves only while the popup is open, and never with motion turned
    off; its upper corners are those of the popup (at least 4 px). How long it moves, and that it then
    rests, is in weather_popup_test.py."""
    found = []
    for step in steps:
        s = step.get("weatherSky")
        if not s:
            continue
        label = step["label"]
        if step.get("activePopup") != "weather" or not s["motion"]:
            if s["settling"] or s["settle"] != 1:
                found.append(f"step '{label}': the weather sky moves unasked (settle {s['settle']})")
        if step.get("activePopup") != "weather":
            continue
        if s["reach"] < 4:
            found.append(f"step '{label}': the weather sky's corner is {s['reach']} px, expected at least 4")
        if not s["kind"]:
            found.append(f"step '{label}': the weather sky has no kind")
    return found


def glass_problems(steps: list[dict], scenario: str) -> list[str]:
    """R76: the Island, its pills and its menus are glass only when that was asked for and nothing
    speaks against it. Solid means as it was before there was glass: the same colours, no light on
    the rim, and the shadow under it. Glass casts its shadow itself, so there is none under it."""
    found = []
    for step in steps:
        g = step["glass"]
        on = (g["on"] and g["blurs"] and not g["contrast"] and not g["low"]
              and not (g["battery"] and g["batteryOff"]))
        popup = step["moduleOpen"]
        # The clearest the text allows is not known here (glass.test.cjs has it), only that it is glass.
        faces = {"surface": (on and (g["popups"] or not popup), g["popupClear"] if popup else g["clear"]),
                 "pill": (on and g["pills"], g["clear"]), "menu": (on and g["menus"], g["popupClear"])}
        for name, (glass, clear) in faces.items():
            face, label = g[name], f"step '{step['label']}': the {name}"
            asked = round(0.92 - clear / 100 * (0.92 - 0.37), 2)
            if not glass:
                if face["alpha"] != 1 or face["light"] != 0:
                    found.append(f"{label} should be solid, but is {face['alpha']} opaque with light {face['light']}")
                # What is not on the screen has no shadow either.
                if face["shown"] and not face["shadow"]:
                    found.append(f"{label} is solid and has lost its shadow")
                continue
            if face["alpha"] > 0.93 or face["alpha"] < asked - 0.02:
                found.append(f"{label} should be glass at {asked} or a little less clear, not {face['alpha']}")
            if not g["readable"] and abs(face["alpha"] - asked) > 0.02:
                found.append(f"{label} is {face['alpha']} opaque, but {asked} was asked for")
            if abs(face["light"] - g["strength"] / 100) > 0.02:
                found.append(f"{label} has light {face['light']}, expected {g['strength'] / 100}")
            if face["shadow"]:
                found.append(f"{label} is glass with a shadow under it")
        if g["outerShadow"] == faces["surface"][0]:
            found.append(f"step '{step['label']}': the shadow under the Island is {'on' if g['outerShadow'] else 'off'}")
        if not on and g["cards"] != g["solidCards"]:
            found.append(f"step '{step['label']}': the cards are {g['cards']} without glass, expected {g['solidCards']}")
        if on and g["cards"] == g["solidCards"]:
            found.append(f"step '{step['label']}': the cards on glass are solid")

    if scenario == "glass":
        seen = {(s["glass"]["surface"]["light"] > 0, s["moduleOpen"]) for s in steps}
        if len(seen) != 4:
            found.append(f"not both glass and solid were seen open and closed: {sorted(seen)}")
        if len({s["glass"]["menu"]["light"] > 0 for s in steps if s["glass"]["menu"]["shown"]}) != 2:
            found.append("the menu was not seen open as glass and solid")
        before = steps[0]["glass"]["surface"]
        after = steps[-1]["glass"]["surface"]
        if before != after:
            found.append(f"glass off again is not what it was: {before} and {after}")
    return found


def notch_of(step: dict) -> tuple[float, float, float]:
    """How a resting notch differs from a resting pill (R72): how much taller it is, its corner
    radius (None: half the height, as a pill) and how far its shoulders stick out."""
    s = step.get("shape")
    if s is None or s["style"] != "notch":
        return 0, None, 0
    return 8, s["pillHeight"] / 2, s["shoulder"]


def shape_problems(steps: list[dict], scenario: str) -> list[str]:
    """R72: the shape of the corners. Round is DynoShell as it was; a squircle looks as round; a
    notch hangs from the top edge of the screen, with the pills centred beside it and clear of its
    shoulders, and keeps room for itself above the windows."""
    found = []
    for step in steps:
        s = step["shape"]
        label = step["label"]

        def expect(what, got, want, tolerance=TOLERANCE):
            if abs(got - want) > tolerance:
                found.append(f"step '{label}': {what} is {got}, expected {want}")

        notch = s["style"] == "notch"
        resting = not step["moduleOpen"] and step["activePopup"] == ""
        plain = resting and not step["hovered"] and not badged(step)

        expect("the notch", s["notchAmount"], 1 if notch else 0, 0.001)
        expect("the smoothness of the surface", s["surfaceSmoothness"], s["smoothness"], 0.001)
        expect("the hang of the surface", s["hang"], s["notchAmount"], 0.001)
        expect("the top edge", s["y"], 0 if notch else s["topOffset"])
        if s["style"] == "round" and s["smoothness"] != 0:
            found.append(f"step '{label}': round corners with smoothness {s['smoothness']}")

        # The same distance from the Island to the windows with every shape.
        expect("the room above the windows", s["reserved"] - s["windowGap"] - s["expanded"],
               (8 if notch else s["topOffset"]), 1)

        if not notch and s["shoulder"] != 0:
            found.append(f"step '{label}': a shoulder of {s['shoulder']} px without a notch")
        if notch and not 6 <= s["shoulder"] <= 20:
            found.append(f"step '{label}': shoulders of {s['shoulder']} px")
        if s["lower"] + abs(s["upper"]) > s["h"] + 0.1 or s["lower"] > s["w"] / 2 + 0.1:
            found.append(f"step '{label}': corners {s['upper']} and {s['lower']} do not fit {s['w']}x{s['h']}")

        if resting and not badged(step):
            for name in ("tray", "workspaces", "wave"):
                pill = s[name]
                if not pill["shown"]:
                    # The other scenarios turn them off, or have nothing for them to show.
                    if scenario == "shapes":
                        found.append(f"step '{label}': the {name} pill is not shown")
                    continue
                expect(f"the smoothness of the {name} pill", pill["smooth"], s["smoothness"], 0.001)
                expect(f"the top of the {name} pill", pill["y"], 4 if notch else s["topOffset"])
            if s["workspaces"]["shown"]:
                expect("the gap left", s["x"] - s["shoulder"] - s["workspaces"]["right"], s["gap"], 1)
            if s["wave"]["shown"]:
                expect("the gap right", s["wave"]["x"] - s["x"] - s["w"] - s["shoulder"], s["gap"], 1)
        if plain:
            expect("the resting height", s["h"], s["pillHeight"] + (8 if notch else 0))
        if step["activePopup"] == "calendar-clock":
            expect("the popup's radius", s["radius"], s["calendarRadius"] * s["scale"])
            if s["style"] == "round":
                expect("the popup's corner", s["lower"], s["calendarRadius"] * s["scale"])

    if scenario == "shapes":
        seen = {(s["shape"]["style"], s["moduleOpen"]) for s in steps}
        if len(seen) != 6:
            found.append(f"not every shape was seen open and closed: {sorted(seen)}")
        scales = {s["shape"]["scale"] for s in steps if s["activePopup"] == "calendar-clock"}
        if scales != {0.4, 1, 1.3}:
            found.append(f"popup corner sizes seen: {sorted(scales)}")
        if steps[-1]["shape"]["style"] != "squircle":
            found.append("an unknown shape should be the default one")
    return found


def waveform_problems(steps: list[dict]) -> list[str]:
    """R50: the waveform has its own pill right of the resting island. It shows while a player is
    present (and the pill is not turned off), never while the pill module is open; it sits one gap
    right of the island, as tall as the other side pills, with the waveform centred; the
    notification pill goes one gap right of it. The bars move only while it is shown, and the idle
    content has no waveform of its own any more."""
    found = []
    for step in steps:
        w = step.get("wave")
        if w is None:
            continue
        label = step["label"]
        want = w["media"] and w["enabledPref"] and not step["moduleOpen"]
        if w["shown"] != want:
            found.append(f"step '{label}': waveform pill shown={w['shown']}, expected {want}")
        if w["idleWaveforms"] != 0:
            found.append(f"step '{label}': the idle content still has {w['idleWaveforms']} waveform(s)")
        # R53: the pill module shows no waveform either, whatever the setting.
        if w["moduleWaveforms"] != 0:
            found.append(f"step '{label}': the pill module still has {w['moduleWaveforms']} waveform(s)")
        if w["animating"] and not w["shown"]:
            found.append(f"step '{label}': waveform bars animate while the pill is hidden")
        if not w["shown"]:
            continue
        if abs(w["left"] - w["gap"] - w["surfaceRight"] - notch_of(step)[2]) > 1:
            found.append(f"step '{label}': waveform pill starts at {w['left']}, expected {w['gap']} px right of "
                         f"the island ({w['surfaceRight']})")
        if abs(w["h"] - w["trayH"]) > 0.5:
            found.append(f"step '{label}': waveform pill is {w['h']} tall, expected {w['trayH']}")
        if abs(w["inkDx"]) > 0.25:
            found.append(f"step '{label}': waveform is {w['inkDx']} px off the pill centre")
        # R59: as much air at the ends as above and below the tallest bars.
        if abs(w["sideAir"] - w["barAir"]) > 0.25:
            found.append(f"step '{label}': waveform pill has {w['sideAir']} px air at its ends, expected "
                         f"{w['barAir']} (the same as above and below the bars)")
        if w["notifShown"] and abs(w["notifLeft"] - w["gap"] - w["right"]) > 1:
            found.append(f"step '{label}': notification pill starts at {w['notifLeft']}, expected {w['gap']} px "
                         f"right of the waveform pill ({w['right']})")
    return found


def workspace_problems(steps: list[dict]) -> list[str]:
    """The workspace indicator shows only with two or more workspaces, in its own pill left of the
    resting island (R53: never in the pill module); the focused one is a number capsule wider than
    the dots. While a badge is set, the resting island is a circle that shows only the number."""
    found = []
    for step in steps:
        w = step.get("workspaces")
        if w is None:
            continue
        label = step["label"]
        want_shown = w["items"] >= 2
        if w["moduleIndicators"] != 0:
            found.append(f"step '{label}': the pill module still has {w['moduleIndicators']} workspace indicator(s)")
        if not want_shown and w["indicatorW"] != 0:
            found.append(f"step '{label}': hidden indicator still takes {w['indicatorW']} px")
        if want_shown:
            widths = w["entryWidths"]
            if w["active"] == 1 and len(widths) == w["items"] and max(widths) <= min(widths) + 0.5:
                found.append(f"step '{label}': the focused workspace is not wider than the dots ({widths})")
        surf = step["surface"]
        settled = not step["moduleOpen"] and step["activePopup"] == ""
        for off, nudge in zip(w["capsuleInkOff"], w["capsuleNudge"]):
            # The capsule is sized so the digits land exactly in the middle
            # (R42), less the optical nudge a leading "1" asks for (R64).
            if abs(off[0] - nudge["dx"]) >= 0.5 or abs(off[1]) >= 0.5:
                found.append(f"step '{label}': the number {nudge['text']!r} is {off} px off the centre of its capsule "
                             f"(expected [{nudge['dx']}, 0])")
            if not nudge["inkCurrent"]:
                found.append(f"step '{label}': the number {nudge['text']!r} is centred on an ink box measured in "
                             f"another font (R64)")
            if nudge["text"].startswith("1"):
                # Half the flag: the stem moves towards the middle, never past it.
                if not (nudge["flag"] > 0 and abs(nudge["dx"] + nudge["flag"] / 2 * 0.5) < 0.01):
                    found.append(f"step '{label}': the leading 1 of {nudge['text']!r} is nudged {nudge['dx']} px "
                                 f"(its flag is {nudge['flag']} px; expected a quarter of that, to the left)")
            elif nudge["dx"] != 0:
                found.append(f"step '{label}': {nudge['text']!r} is nudged {nudge['dx']} px, expected none")
        if w["active"]:
            mh = w["moduleHeight"]
            if w["numberSize"] != round(mh * 0.62 * 0.5):
                found.append(f"step '{label}': the workspace number is {w['numberSize']} px, expected it unchanged ({round(mh * 0.62 * 0.5)})")
            # R59: the circle fills the pill less one unit of air (a sixth of
            # its height) above and below; one pixel more keeps the digits centred.
            ph, air = w["pillHeight"], w["air"]
            want_c = ph - 2 * air
            if air != round(ph / 6) or not (want_c <= w["capsuleHeight"] <= want_c + 1):
                found.append(f"step '{label}': the circle is {w['capsuleHeight']} px with {air} px air in a {ph} px pill, "
                             f"expected {want_c} px with {round(ph / 6)} px air")
        if w["badge"] and settled:
            size = w["badgeSize"]
            if size != w["pillHeight"] + notch_of(step)[0]:
                found.append(f"step '{label}': badge circle is {size} px, expected the resting island height {w['pillHeight']}")
            # R50: the number is placed exactly (no rounding to whole pixels).
            off = w["badgeInkOff"]
            if abs(off[0]) > 0.25 or abs(off[1]) > 0.25:
                found.append(f"step '{label}': the badge number is {off} px off the centre of the circle")
            off = w.get("badgeSurfaceOff", [0, 0])
            if abs(off[0]) > 0.25 or abs(off[1]) > 0.25:
                found.append(f"step '{label}': the badge number is {off} px off the centre of the island surface")
            # One digit: a circle. Two or more: a capsule as tall, wide enough for the digits.
            want_w = size if len(w["badge"]) <= 1 else w["badgeWidth"]
            if len(w["badge"]) > 1 and want_w <= size:
                found.append(f"step '{label}': badge '{w['badge']}' is a circle of {size}, expected a wider capsule")
            if abs(surf["w"] - want_w) > 1 or abs(surf["h"] - size) > 1 or abs(surf["r"] - size / 2) > 1:
                found.append(f"step '{label}': badge surface {surf['w']}x{surf['h']} r{surf['r']}, "
                             f"expected {want_w}x{size} r{size / 2}")
            if w["badgeOpacity"] < 0.99 or w["badgeText"] != w["badge"] or w["contentOpacity"] > 0.01:
                found.append(f"step '{label}': badge text {w['badgeText']!r} at opacity {w['badgeOpacity']}, "
                             f"clock at {w['contentOpacity']}")
        elif settled and w["badgeOpacity"] > 0.01:
            found.append(f"step '{label}': badge still visible ({w['badgeOpacity']}) with no switch")
        # R48: the workspaces also have their own pill left of the resting island.
        want_pill = want_shown and w.get("pillPref", True) and not step["moduleOpen"]
        if w["pillShown"] != want_pill:
            found.append(f"step '{label}': workspace pill shown={w['pillShown']}, expected {want_pill}")
        if settled and want_pill:
            if w["pillOpacity"] < 0.99:
                found.append(f"step '{label}': workspace pill at opacity {w['pillOpacity']}")
            if abs(w["surfaceLeft"] - notch_of(step)[2] - w["gap"] - w["pillRight"]) > 1:
                found.append(f"step '{label}': workspace pill ends at {w['pillRight']}, expected {w['gap']} px "
                             f"left of the island ({w['surfaceLeft']})")
            if w["pillH"] != w["pillHeight"]:
                found.append(f"step '{label}': workspace pill is {w['pillH']} px high, expected {w['pillHeight']}")
            for off in w["pillInkOff"]:
                if abs(off[0]) >= 0.5 or abs(off[1]) >= 0.5:
                    found.append(f"step '{label}': the pill's number is {off} px off the centre of its capsule")
            # R59: concentric ends - the first and last item are centred on the
            # pill's round ends (half the pill height from each edge) - and
            # every neighbour is one unit of air away.
            for side, d in zip(("first", "last"), w["pillEnds"]):
                if abs(d - w["pillH"] / 2) > 0.5:
                    found.append(f"step '{label}': the {side} workspace item's centre is {d} px from the pill's end, "
                                 f"expected {w['pillH'] / 2} (concentric with the round end)")
            for g in w["pillGaps"]:
                if abs(g - w["air"]) > 0.5:
                    found.append(f"step '{label}': workspace items are {g} px apart, expected {w['air']}")
        if settled and not want_pill and w["pillOpacity"] > 0.01:
            found.append(f"step '{label}': workspace pill still visible ({w['pillOpacity']})")
    return found


def tray_menu_problems(steps: list[dict], scenario: str) -> list[str]:
    """The tray menu shows the app's entries as plain text (no access-key marks), opens a submenu in
    place with a Back row, sends a click to the app and then closes; a disabled entry does nothing."""
    if scenario != "tray-menu":
        return []
    want = {
        "open": (["Show window", "Muted", "More", "Disabled", "Quit"], 0, []),
        "submenu": (["More", "Deep option", "Radio"], 1, []),
        "back": (["Show window", "Muted", "More", "Disabled", "Quit"], 0, []),
        "disabled-click": (["Show window", "Muted", "More", "Disabled", "Quit"], 0, []),
        "deep-click": (None, 0, ["Deep option"]),
        "reopen": (["Show window", "Muted", "More", "Disabled", "Quit"], 0, ["Deep option"]),
        # The app gets its own entry back (the log holds the entry's raw label).
        "quit": (None, 0, ["Deep option", "<u>Q</u>uit"]),
        "outside": (None, 0, ["Deep option", "<u>Q</u>uit"]),
        "open-then-popup": (None, 0, ["Deep option", "<u>Q</u>uit"]),
    }
    found = []
    for step in steps:
        menu = step.get("trayMenu")
        if menu is None or step["label"] not in want:
            continue
        rows, depth, log = want[step["label"]]
        label = step["label"]
        if rows is None:
            if menu["open"] or menu["visible"]:
                found.append(f"step '{label}': the menu is still open")
        else:
            if not menu["open"] or menu["opacity"] < 0.99:
                found.append(f"step '{label}': the menu is not open (opacity {menu['opacity']})")
            if menu["rows"] != rows:
                found.append(f"step '{label}': rows {menu['rows']}, expected {rows}")
            if menu["depth"] != depth:
                found.append(f"step '{label}': submenu depth {menu['depth']}, expected {depth}")
            if menu["x"] < 0 or menu["x"] + menu["w"] > menu["windowW"]:
                found.append(f"step '{label}': the menu at {menu['x']} (width {menu['w']}) leaves the window")
        if menu["log"] != log:
            found.append(f"step '{label}': clicks sent {menu['log']}, expected {log}")
    # R58: a long menu stops at 12 rows and scrolls; only the edge with more
    # entries fades, and a scrolled-to entry can still be clicked.
    for step in steps:
        menu, label = step.get("trayMenu"), step["label"]
        if menu is None or label not in ("long", "long-end", "long-click"):
            continue
        if label == "long-click":
            if menu["open"] or menu["log"][-1:] != ["Update 40"]:
                found.append(f"step '{label}': open={menu['open']} last click {menu['log'][-1:]}, expected a closed menu after 'Update 40'")
            continue
        if len(menu["rows"]) != 40 or menu["listH"] > menu["maxListH"] + 0.5 or menu["contentH"] <= menu["listH"]:
            found.append(f"step '{label}': {len(menu['rows'])} rows, list {menu['listH']} of max {menu['maxListH']}, content {menu['contentH']}")
        top, bottom = (0, 1) if label == "long" else (1, 0)
        if (menu["fadeTop"] > 0) != bool(top) or (menu["fadeBottom"] > 0) != bool(bottom):
            found.append(f"step '{label}': fades top {menu['fadeTop']} bottom {menu['fadeBottom']}, expected top={bool(top)} bottom={bool(bottom)}")
    return found


def privacy_problems(steps: list[dict]) -> list[str]:
    """The red microphone dot shows only while an app uses the microphone, left of the OS logo;
    the orange recording dot only while the screen is recorded, right of everything else. Both on
    the idle surface and in the open pill module; both blink only when motion is allowed."""
    found = []
    for step in steps:
        p = step.get("privacy")
        if p is None:
            continue
        label = step["label"]
        # Only the visible half is checked: the idle surface at rest, the pill module when open.
        for where in (("pill",) if step["moduleOpen"] else ("idle",)):
            if p[f"{where}MicShown"] != p["mic"]:
                found.append(f"step '{label}': {where} microphone dot shown={p[where + 'MicShown']}, expected {p['mic']}")
            if p[f"{where}RecShown"] != p["rec"]:
                found.append(f"step '{label}': {where} recording dot shown={p[where + 'RecShown']}, expected {p['rec']}")
        if p["mic"]:
            if p["idleMicRight"] > p["idleLogoLeft"] + 0.5:
                found.append(f"step '{label}': idle microphone dot ends at {p['idleMicRight']}, after the logo ({p['idleLogoLeft']})")
            if step["moduleOpen"] and p["pillMicRight"] > p["pillFirstLeft"] + 0.5:
                found.append(f"step '{label}': pill microphone dot ends at {p['pillMicRight']}, after the logo ({p['pillFirstLeft']})")
        if p["rec"]:
            if p["idleRecLeft"] < p["idleLastRight"] - 0.5:
                found.append(f"step '{label}': idle recording dot at {p['idleRecLeft']} is not right of the clock ({p['idleLastRight']})")
            if step["moduleOpen"] and p["pillRecLeft"] < p["pillLastRight"] - 0.5:
                found.append(f"step '{label}': pill recording dot at {p['pillRecLeft']} is not at the right end ({p['pillLastRight']})")
        want_blink = step["power"]["motionOn"] and not step["power"]["lowResource"] and not p.get("idleFaded")
        if p["mic"] and p["micBlinking"] != want_blink:
            found.append(f"step '{label}': microphone dot blinking {p['micBlinking']}, expected {want_blink}")
        if p["rec"] and p["recBlinking"] != want_blink:
            found.append(f"step '{label}': recording dot blinking {p['recBlinking']}, expected {want_blink}")
        if p.get("hiddenBlinking"):
            found.append(f"step '{label}': a privacy dot on the hidden surface is still blinking")
    return found


def accent_problems(steps: list[dict]) -> list[str]:
    """The system accent follows the cover colour while media colours are on and
    returns to the chosen theme accent as soon as they are not."""
    found = []
    theme = next((s for s in steps if s["label"] == "theme"), None)
    if theme is None:
        return found

    def hexrgb(value):
        value = value.lstrip("#")[-6:]
        return [int(value[i:i + 2], 16) for i in (0, 2, 4)]

    wanted = {
        "media-colour": "#e05030", "other-track": "#30a0e0", "reduced-motion-media": "#40c080",
        "switched-on-again": "#e05030",
    }
    restored = {"theme", "media-stops", "switched-off", "reduced-motion", "reduced-motion-stops"}
    for step in steps:
        label, accent = step["label"], step.get("accent")
        if accent is None:
            continue
        if label in wanted:
            if abs(accent["strength"] - 1) > 0.02:
                found.append(f"step '{label}': accent strength {accent['strength']}, expected 1")
            if max(abs(a - b) for a, b in zip(hexrgb(accent["popup"]), hexrgb(wanted[label]))) > 2:
                found.append(f"step '{label}': popup accent {accent['popup']} is not the cover colour {wanted[label]}")
        elif label in restored:
            if accent["strength"] > 0.02:
                found.append(f"step '{label}': accent strength {accent['strength']}, expected 0")
            if accent["popup"] != theme["accent"]["popup"] or accent["onAccent"] != theme["accent"]["onAccent"]:
                found.append(f"step '{label}': accent {accent['popup']}/{accent['onAccent']} is not the theme "
                             f"{theme['accent']['popup']}/{theme['accent']['onAccent']}")
    return found


def weather_header_problems(steps: list[dict]) -> list[str]:
    """R67: a long place name in the Weather popup is cut short before the popup's edge."""
    found = []
    for step in steps:
        h = step.get("weatherHeader")
        if h and step.get("activePopup") == "weather" and h["drawnRight"] > h["popupRight"] - 20:
            found.append(f"step '{step['label']}': the place name reaches x={h['drawnRight']}, "
                         f"the popup ends at x={h['popupRight']}")
    long_step = next((s for s in steps if s["label"] == "weather-long-place"), None)
    if long_step and not (long_step.get("weatherHeader") or {}).get("truncated"):
        found.append("step 'weather-long-place': the long place name is not cut short")
    return found


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable),
                        help="Python with PySide6 (default: $QTPY or this interpreter)")
    parser.add_argument("--scenario", action="append",
                        help="scenario name (default: all in tests/harness/scenarios)")
    parser.add_argument("--save", metavar="DIR", help="write raw results as DIR/<scenario>.json")
    parser.add_argument("--project", metavar="DIR", default=str(PROJECT),
                        help="project root to test (default: the tree containing this harness)")
    args = parser.parse_args()
    project = Path(args.project).resolve()

    if not has_pyside(args.python):
        print("SKIPPED: PySide6 not available (pip install PySide6, then pass --python or set QTPY).")
        return 0

    names = args.scenario or sorted(p.stem for p in (HERE / "scenarios").glob("*.json"))
    failures = 0
    for name in names:
        run = run_scenario(args.python, project, name)
        problems = []
        if run["returncode"] != 0:
            problems.append(f"runner exited with {run['returncode']}: {run['stderr'].strip()[-300:]}")
        if len(run["results"]) != run["steps"]:
            problems.append(f"only {len(run['results'])}/{run['steps']} steps reported")
        for step in run["results"]:
            for text in (invariant_violations(step) + reveal_problems(step) + close_fade_problems(step)
                         + corner_problems(step)):
                problems.append(f"step '{step['label']}': {text}")
        if run["scenario"] == "popup-matrix":
            # The close-fade check must have seen popups mid-close, or it proved nothing.
            cut = sum(1 for step in run["results"] for s in step.get("samples", [])
                      for f in s.get("fades", []) if f["ch"] > 0 and f["fh"] < f["ch"] * 0.9)
            if cut == 0:
                problems.append("no popup was sampled while closing: the close-fade check saw nothing")
        problems.extend(media_width_problems(run["results"]))
        problems.extend(hover_radius_problems(run["results"]))
        problems.extend(idle_centre_problems(run["results"]))
        problems.extend(power_problems(run["results"]))
        problems.extend(privacy_problems(run["results"]))
        problems.extend(workspace_problems(run["results"]))
        problems.extend(waveform_problems(run["results"]))
        problems.extend(shape_problems(run["results"], run["scenario"]))
        problems.extend(glass_problems(run["results"], run["scenario"]))
        problems.extend(tray_problems(run["results"]))
        problems.extend(weather_sky_problems(run["results"]))
        problems.extend(weather_header_problems(run["results"]))
        problems.extend(icon_style_problems(run["results"]))
        problems.extend(popup_size_problems(run["results"], run["scenario"]))
        problems.extend(tray_menu_problems(run["results"], run["scenario"]))
        problems.extend(notification_problems(run["results"], run["scenario"]))
        if run["scenario"] == "accent":
            problems.extend(accent_problems(run["results"]))
        for warning in run["warnings"]:
            # Weather fetches use the network, which is unavailable in CI sandboxes.
            if "[Weather]" in warning:
                continue
            problems.append(f"qt warning: {warning[:200]}")

        status = "FAIL" if problems else "ok"
        print(f"{status:4} {name}: {len(run['results'])}/{run['steps']} steps")
        for problem in problems[:12]:
            print(f"       - {problem}")
        if len(problems) > 12:
            print(f"       ... +{len(problems) - 12} more")
        failures += bool(problems)

        if args.save:
            Path(args.save).mkdir(parents=True, exist_ok=True)
            (Path(args.save) / f"{name}.json").write_text(json.dumps(run, indent=1))

    print("Harness FAILED." if failures else "Harness passed.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
