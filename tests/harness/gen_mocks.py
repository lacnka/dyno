"""Generate QML mock objects from the *declarations* of the real service files.

A mock exposes every top-level property / function / signal of the real service
with a neutral default, so UI components bind against the same surface.
usage: gen_mocks.py <project_root> <out_dir>
"""
import re, sys
from pathlib import Path

root = Path(sys.argv[1]); out = Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
SERVICES = ["PowerManager","InputManager","ControlCentreManager","NotificationManager",
            "SystemInfoManager","SystemActionsManager","CommandManager","ApplicationManager",
            "QuickToggleManager","MediaManager","ConnectivityManager","WeatherManager"]

def default_for(typ, name):
    t = typ
    if t == "bool": return "false"
    if t in ("int","real","double"): return "0"
    if t == "string": return '""'
    if t == "url": return '""'
    if t == "color": return '"transparent"'
    if t == "date": return "new Date()"
    if t == "var":
        if re.search(r"(s|List|Model|Devices|Networks|Layouts|Players|Items|History)$", name): return "[]"
        return "null"
    return "null"

def strip(s):
    return re.sub(r'//[^\n]*|/\*[\s\S]*?\*/', lambda m: re.sub(r'[^\n]','',m.group()), s)

for svc in SERVICES:
    src = strip((root/"components/services"/f"{svc}.qml").read_text())
    lines = src.splitlines()
    members = []; funcs = []; sigs = []
    for idx, ln in enumerate(lines):
        m = re.match(r'^    (?:readonly\s+|required\s+|default\s+)*property\s+(\w+)\s+(\w+)\s*:?', ln)
        if m and not ln.strip().startswith("property alias"):
            literal = None
            tail = ln.split(":",1)[1].strip() if ":" in ln else ""
            if not tail:
                j = idx + 1
                while j < len(lines) and not lines[j].strip(): j += 1
                tail = lines[j].strip() if j < len(lines) else ""
            if m.group(1) == "var":
                if tail.startswith("[]") or tail.startswith("[ "): literal = "[]"
                elif tail.startswith("({"): literal = "({})"
            members.append((m.group(1), m.group(2), literal)); continue
        m = re.match(r'^    function\s+(\w+)\s*\(([^)]*)\)', ln)
        if m: funcs.append((m.group(1), m.group(2))); continue
        m = re.match(r'^    signal\s+(\w+)\s*(\(([^)]*)\))?', ln)
        if m: sigs.append((m.group(1), m.group(3) or ""))
    q = ["import QtQuick", "QtObject {"]
    seen = set()
    for typ, name, literal in members:
        if name in seen: continue
        seen.add(name); q.append(f"    property var {name}: {literal or default_for(typ, name)}")
    for name, args in funcs:
        if name in seen: continue
        seen.add(name); q.append(f"    function {name}({args}) {{ return false }}")
    for name, args in sigs:
        if name in seen: continue
        seen.add(name); q.append(f"    signal {name}({args})")
    q.append("}")
    (out/f"{svc}Mock.qml").write_text("\n".join(q) + "\n")
    print(f"{svc}Mock: {len(members)} props, {len(funcs)} funcs, {len(sigs)} signals")
