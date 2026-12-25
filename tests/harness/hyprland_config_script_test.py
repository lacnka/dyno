#!/usr/bin/env python3
"""Runs the real scripts/hyprland-config.sh in a temporary home folder, with a stand-in hyprctl
and /proc. usage: hyprland_config_script_test.py

Checked: the config from before is put aside whatever it was (a file, a link, a hyprland.conf,
nothing) and comes back exactly as it was; without an answer to "Keep this?" it comes back by
itself, also when DynoShell is gone; custom.lua is written once and never again; a config that
took the place of DynoShell's is never touched; a Hyprland that was started with its own config
file is told apart; what is read from the config from before follows its other files; and
config/hyprland.lua, in a real Lua when there is one, loads every part, keeps going when one is
broken, and has two shortcuts when there are none."""
from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
SCRIPT = PROJECT / "scripts" / "hyprland-config.sh"
BASE = PROJECT / "config" / "hyprland.lua"

problems: list[str] = []
passed = 0


def check(label: str, ok: bool, detail: object = "") -> None:
    global passed
    if ok:
        passed += 1
    else:
        problems.append(f"{label} ({detail})")


HYPRCTL = """#!/bin/sh
echo "$*" >> "$FAKE/calls"
[ -f "$FAKE/provider" ] || exit 1
[ "$(cat "$FAKE/provider")" != silent ] || { echo "Couldn't read (6)"; exit 1; }
case "$1" in
    eval)
        [ "$(cat "$FAKE/provider")" = conf ] && { echo "eval is only supported with the lua config manager"; exit 0; }
        case "$2" in
            *assert*) if [ -f "$FAKE/loaded" ]; then echo ok; else echo "assertion failed!"; fi ;;
            *) echo ok ;;
        esac ;;
    reload) echo ok ;;
    version) cat "$FAKE/version" 2>/dev/null ;;
    -j) shift; [ "$1" = monitors ] && echo '[{"name": "eDP-1"}]' || echo "{\\"option\\": \\"$2\\", \\"str\\": \\"de\\", \\"set\\": true}" ;;
esac
"""


class Home:
    def __init__(self, folder: Path, shell: str) -> None:
        self.folder = folder
        self.shell = shell
        self.home = folder / "home"
        self.fake = folder / "fake"
        self.config = self.home / ".config"
        self.hypr = self.config / "hypr"
        self.main = self.hypr / "hyprland.lua"
        self.own = self.config / "dynoshell"
        self.notes = self.home / ".local/state/dynoshell/hyprland-config"
        self.backups = self.home / ".local/state/dynoshell/backups"
        self.run_dir = folder / "run"
        self.proc = folder / "proc"
        tree = self.config / "quickshell/dynoshell"
        for d in (self.fake / "bin", tree / "scripts", tree / "config", self.run_dir / "hypr/sig", self.proc / "77"):
            d.mkdir(parents=True)
        shutil.copy(SCRIPT, tree / "scripts")
        shutil.copy(BASE, tree / "config")
        self.script = tree / "scripts" / SCRIPT.name
        self.tree = tree
        (self.fake / "bin/hyprctl").write_text(HYPRCTL)
        (self.fake / "bin/hyprctl").chmod(0o755)
        (self.run_dir / "hypr/sig/hyprland.lock").write_text("77\nwayland-1\n")
        self.started([])
        self.provider("lua")

    def provider(self, name: str) -> None:
        if name:
            (self.fake / "provider").write_text(name)
        else:
            # No Hyprland runs, though the variable of the last session may still be there.
            (self.fake / "provider").unlink(missing_ok=True)
            shutil.rmtree(self.proc / "77", ignore_errors=True)

    def started(self, arguments: list[str], environ: str = "A=1") -> None:
        (self.proc / "77/cmdline").write_bytes(b"\0".join(a.encode() for a in ["Hyprland", *arguments]) + b"\0")
        (self.proc / "77/environ").write_bytes(environ.encode() + b"\0")

    def call(self, *arguments: str, **more: str) -> subprocess.CompletedProcess:
        env = {"HOME": str(self.home), "PATH": f"{self.fake / 'bin'}:/usr/bin:/bin", "FAKE": str(self.fake),
               "HYPRLAND_INSTANCE_SIGNATURE": "sig", "XDG_RUNTIME_DIR": str(self.run_dir),
               "DYNOSHELL_PROC": str(self.proc), "LANG": "C", **more}
        return subprocess.run([*self.shell.split(), str(self.script), *arguments], env=env, text=True,
                              capture_output=True, timeout=60, check=False)

    def status(self) -> dict[str, str]:
        return dict(row.split("=", 1) for row in self.call("status").stdout.splitlines())

    def calls(self) -> str:
        try:
            return (self.fake / "calls").read_text()
        except OSError:
            return ""

    def forget_calls(self) -> None:
        (self.fake / "calls").unlink(missing_ok=True)

    def write(self, name: str, text: str) -> Path:
        path = self.config / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        return path


def take_and_back(new: "callable") -> None:
    h = new()
    before = "-- mine\nhl.config({})\n"
    h.write("hypr/hyprland.lua", before)
    s = h.status()
    check("before: not ours, a Lua config runs", s["own"] == "no" and s["wanted"] == "no" and s["provider"] == "lua" and s["now"] == "lua", s)

    done = h.call("take")
    s = h.status()
    check("take", done.returncode == 0 and done.stdout.strip() == "taken", done)
    check("take: ours now", s["own"] == "yes" and s["wanted"] == "yes" and s["waiting"] == "no", s)
    check("take: the config from before is put aside", (Path(s["backup"]) / "hyprland.lua").read_text() == before, s)
    text = h.main.read_text()
    check("take: it says where the config from before is", s["backup"] in text and "custom.lua" in text, text)
    check("take: it loads and starts DynoShell", f'DYNOSHELL_CONFIG = "{h.own}"' in text
          and 'DYNOSHELL_START = "qs -c dynoshell --no-duplicate"' in text, text)
    check("take: DynoShell's part is written", (h.own / "hyprland.lua").read_text() == BASE.read_text())
    check("take: Hyprland reads it at once", "reload" in h.calls(), h.calls())
    check("take: what was read waits for DynoShell", s["import"] == "yes" and "hl.config({})" in h.call("old").stdout)
    h.call("imported")
    check("imported: nothing waits any more", h.status()["import"] == "no")
    check("no half-written file is left", not list(h.config.rglob("*.dynoshell.*")))

    (h.own / "custom.lua").write_text("-- my line\n")
    again = h.call("take")
    check("take again: already, one backup, custom.lua as it was", again.stdout.strip() == "already"
          and len(list(h.backups.iterdir())) == 1 and (h.own / "custom.lua").read_text() == "-- my line\n", again)

    (h.own / "hyprland.lua").write_text("-- old version\n")
    h.call("refresh")
    check("refresh: DynoShell's part is new, custom.lua is not touched", (h.own / "hyprland.lua").read_text() == BASE.read_text()
          and (h.own / "custom.lua").read_text() == "-- my line\n")

    h.forget_calls()
    done = h.call("back")
    s = h.status()
    check("back: the same file as before", done.stdout.strip() == "back" and h.main.read_text() == before, done)
    check("back: nothing is remembered, Hyprland reads it", s["own"] == "no" and s["wanted"] == "no" and "reload" in h.calls(), s)
    check("back twice does nothing", h.call("back").stdout.strip() == "not ours" and h.main.read_text() == before)
    h.main.write_text("-- someone's\n")
    h.call("refresh")
    check("refresh without DynoShell's config writes nothing", h.main.read_text() == "-- someone's\n")


def kinds(new: "callable") -> None:
    # A link into a folder of dotfiles, as a relative link.
    h = new()
    h.write("../dotfiles/hyprland.lua", "-- from my dotfiles\n")
    h.hypr.mkdir(parents=True)
    h.main.symlink_to("../../dotfiles/hyprland.lua")
    h.call("take")
    check("a link: the file it points to is not written", (h.home / "dotfiles/hyprland.lua").read_text() == "-- from my dotfiles\n"
          and not h.main.is_symlink())
    h.call("back")
    check("a link: it is a link again", h.main.is_symlink() and h.main.read_text() == "-- from my dotfiles\n")

    # hyprland.conf: it stays, and Hyprland does not read it next to a hyprland.lua.
    h = new()
    h.provider("conf")
    h.write("hypr/hyprland.conf", "monitor=,preferred,auto,1\n")
    s = h.status()
    check("hyprland.conf: told apart", s["provider"] == "conf" and s["now"] == "conf", s)
    h.forget_calls()
    h.call("take")
    check("hyprland.conf: stays, and is put aside too", (h.hypr / "hyprland.conf").exists()
          and (Path(h.status()["backup"]) / "hyprland.conf").exists() and h.main.exists())
    check("hyprland.conf: the running Hyprland is left alone", "reload" not in h.calls(), h.calls())
    h.call("back")
    check("hyprland.conf: read again after going back", not h.main.exists() and (h.hypr / "hyprland.conf").exists())

    # Nothing at all, and no Hyprland that runs.
    h = new()
    h.provider("")
    done = h.call("take", HYPRLAND_INSTANCE_SIGNATURE="")
    s = h.status()
    check("no config: taken", done.returncode == 0 and s["own"] == "yes", done)
    check("no config: no empty backup, and it says so", s["backup"] == "" and not (h.backups.exists() and list(h.backups.iterdir()))
          and "there was none" in h.main.read_text(), s)
    done = h.call("back")
    check("no config: none again", done.returncode == 0 and not h.main.exists(), done)

    # A folder with a space, a quote and a backslash in its name.
    h = new()
    strange = h.folder / 'a "b\\ c'
    shutil.copytree(h.config, strange)
    h.script = strange / "quickshell/dynoshell/scripts" / SCRIPT.name
    done = h.call("take", XDG_CONFIG_HOME=str(strange))
    text = (strange / "hypr/hyprland.lua").read_text()
    check("a strange folder name is written as a Lua string", done.returncode == 0 and 'a \\"b\\\\ c/dynoshell"' in text, text)


def question(new: "callable") -> None:
    h = new()
    h.write("hypr/hyprland.lua", "-- mine\n")
    h.call("take", "2")
    check("Keep this?: waits", h.status()["waiting"] == "yes" and h.status()["own"] == "yes")
    check("Keep this?: DynoShell reads by itself", h.status()["import"] == "no")
    end = time.monotonic() + 15
    while h.status()["own"] == "yes" and time.monotonic() < end:
        time.sleep(0.2)
    s = h.status()
    check("no answer: the config from before is back", h.main.read_text() == "-- mine\n" and s["waiting"] == "no" and s["wanted"] == "no", s)

    h.call("take", "1")
    h.call("keep")
    time.sleep(1.8)
    check("kept: it stays", h.status()["own"] == "yes" and h.status()["waiting"] == "no")

    # An old question must not answer a new one.
    h.call("back")
    h.call("take", "2")
    h.call("back")
    h.call("take", "30")
    time.sleep(2.8)
    check("an earlier question does not end a later one", h.status()["own"] == "yes" and h.status()["waiting"] == "yes")
    h.call("keep")
    check("a number is needed", h.call("take", "soon").returncode != 0)

    # The answer came after the script had gone back.
    h.call("back")
    late = h.call("keep")
    check("too late: says so", late.returncode != 0 and "already back" in late.stderr, late)
    check("too late: the config from before stays", h.main.read_text() == "-- mine\n" and h.status()["wanted"] == "no")


def others(new: "callable") -> None:
    h = new()
    h.write("hypr/hyprland.lua", "-- mine\n")
    h.call("take")
    h.main.write_text("-- another program\n")
    s = h.status()
    check("another config took its place: seen", s["own"] == "no" and s["wanted"] == "yes", s)
    check("back leaves another config alone", h.call("back").stdout.strip() == "left alone" and h.main.read_text() == "-- another program\n")

    h.call("take")
    h.main.write_text("-- another program 2\n")
    h.call("take", DYNOSHELL_RUNS="1")
    s = h.status()
    check("used again: the other one is put aside", s["own"] == "yes" and (Path(s["backup"]) / "hyprland.lua").read_text() == "-- another program 2\n", s)
    check("used again by DynoShell: nothing waits", s["import"] == "no")
    h.main.write_text("-- theirs\n")
    h.call("release")
    check("release: no longer minded", h.status()["wanted"] == "no" and h.main.read_text() == "-- theirs\n")

    h.call("take")
    h.main.write_text(h.main.read_text().replace("dofile(DYNOSHELL", "-- dofile(DYNOSHELL"))
    check("a line that is a comment does not count", h.status()["own"] == "no")

    # Lines someone added to DynoShell's few are kept.
    h = new()
    h.write("hypr/hyprland.lua", "-- mine\n")
    h.call("take")
    with h.main.open("a") as f:
        f.write('hl.bind("SUPER + B", x)\n')
    check("lines were added: still ours", h.status()["own"] == "yes")
    h.call("back")
    kept = [p.read_text() for p in h.backups.rglob("hyprland.lua")]
    check("lines that were added are put aside", any("SUPER + B" in t for t in kept) and h.main.read_text() == "-- mine\n", kept)

    h.call("take")
    shutil.rmtree(h.status()["backup"])
    done = h.call("back")
    check("the backup is gone: said, and nothing is lost", done.returncode != 0 and "gone" in done.stderr and h.status()["own"] == "yes", done)

    h.call("request")
    check("a request is seen", h.status()["request"] == "yes")
    h.call("unrequest")
    check("a request is taken back", h.status()["request"] == "no")


def own_file(new: "callable") -> None:
    h = new()
    other = h.write("work/hypr.lua", "-- work\n")
    h.write("hypr/hyprland.lua", "-- mine\n")
    for label, arguments, environ in (("--config", ["--config", str(other)], "A=1"), ("-c", ["-c", str(other)], "A=1"),
                                      ("--config=", [f"--config={other}"], "A=1"), ("HYPRLAND_CONFIG", [], f"HYPRLAND_CONFIG={other}")):
        h.started(arguments, environ)
        check(f"{label}: seen", h.status()["explicit"] == str(other), h.status())
    done = h.call("take")
    check("its own config file: not taken, and said why", done.returncode != 0 and str(other) in done.stderr and h.main.read_text() == "-- mine\n", done)
    check("its own config file is the one that is read", "-- work" in h.call("read").stdout)
    asked = h.call("request")
    check("its own config file: not asked for either", asked.returncode != 0 and str(other) in asked.stderr and h.status()["request"] == "no", asked)
    h.started(["--config", str(h.main)])
    check("started with the usual file: nothing special", h.status()["explicit"] == "")

    # Hyprland before 0.55 does not read a Lua config at all.
    for text, old in (('{"branch": "v0.54.3-b", "version": "0.54.3", "tag": "v0.54.3"}', "0.54.3"), ('{"tag": "v0.9.1"}', "0.9.1")):
        (h.fake / "version").write_text(text)
        done = h.call("take", "25")
        check(f"Hyprland {old}: not taken, and said why", done.returncode != 0 and f"Hyprland {old}" in done.stderr and h.main.read_text() == "-- mine\n", done)
    for text in ('{\n  "version": "0.55.0",\n  "tag": "v0.55.0"\n}', '{"tag": "v1.0.0"}', "garbage"):
        (h.fake / "version").write_text(text)
        check(f"taken with {text!r}", h.call("take").stdout.startswith("taken") and h.call("back").stdout.startswith("back"))


def silent(new: "callable") -> None:
    """A Hyprland that is too busy to answer: nobody could be asked "Keep this?"."""
    h = new()
    h.write("hypr/hyprland.lua", "-- mine\n")
    h.provider("silent")
    check("no answer: said so", h.status()["provider"] == "silent", h.status())
    done = h.call("take", "25")
    check("no answer: not taken, and said why", done.returncode != 0 and "does not answer" in done.stderr and h.main.read_text() == "-- mine\n", done)
    check("no answer: what is read has no end", "@@dynoshell end" not in h.call("read").stdout)
    check("no answer: the installer may still ask DynoShell for it", h.call("request").returncode == 0 and h.status()["request"] == "yes")


def reading(new: "callable") -> None:
    h = new()
    h.write("hypr/hyprland.lua", """require("parts.binds")
pcall(dofile, "~/.config/other/env.lua")
dofile(os.getenv("HOME") .. "/.config/other/more.lua")
-- require("off")
pcall(dofile, "%s/.config/dynoshell/keybinds.lua")
require("parts.binds")
""" % h.home)
    h.write("hypr/parts/binds.lua", "-- the binds\nrequire('parts/deep')\n")
    h.write("hypr/parts/deep.lua", "-- deep\n")
    h.write("hypr/off.lua", "-- not loaded\n")
    h.write("other/env.lua", "-- the env\n")
    h.write("other/more.lua", "-- more\n")
    h.write("dynoshell/keybinds.lua", "-- dynoshell wrote this\n")
    text = h.call("read").stdout
    files = re.findall(r"^@@dynoshell file (.*)$", text, re.M)
    check("Lua: the files it loads, each once, in order", [Path(f).name for f in files] == ["hyprland.lua", "binds.lua", "deep.lua", "env.lua", "more.lua"], files)
    check("Hyprland is asked for screens and keyboard", "@@dynoshell monitors\n[" in text and "@@dynoshell option kb_layout\n{" in text, text[-900:])
    check("the end is marked", text.rstrip().endswith("@@dynoshell end"))

    h = new()
    h.provider("")
    h.write("hypr/hyprland.conf", "source = ~/.config/hypr/conf/*.conf\n  source=./extra.conf # why\n# source = off.conf\nsource = $HOME/.config/hypr/hyprland.conf\n")
    h.write("hypr/conf/a.conf", "# a\n")
    h.write("hypr/conf/b.conf", "# b\n")
    h.write("hypr/extra.conf", "# extra\n")
    h.write("hypr/off.conf", "# off\n")
    text = h.call("read").stdout
    files = [Path(f).name for f in re.findall(r"^@@dynoshell file (.*)$", text, re.M)]
    check("hyprland.conf: its sources, and no loop", files == ["hyprland.conf", "a.conf", "b.conf", "extra.conf"], files)
    check("no Hyprland: nothing is asked", "monitors" not in text, text)


LUA = r"""
local log = {}
local function call(name) return function(...) log[#log + 1] = name; return ... end end
hl = setmetatable({}, { __index = function(_, k) return call(k) end })
hl.dsp = { exec_cmd = function(c) return c end, window = { close = function() return "close" end } }
local binds = {}
hl.bind = function(keys, does)
    if keys:find("^super ") then return end
    log[#log + 1] = "bind " .. keys
    local bind = { keys = keys, does = does }
    function bind:remove() error("takes the others on that key with it") end
    function bind:set_enabled(on) if on or self.off then error("not twice") end self.off = true end
    binds[#binds + 1] = bind
    return bind
end
hl.define_submap = function(name, fill) fill() end
hl.on = function(event, run) log[#log + 1] = "on " .. event run() end
hl.exec_cmd = function(c) log[#log + 1] = "exec " .. c:sub(1, 60) end
DYNOSHELL_CONFIG = arg[1]
DYNOSHELL_START = "qs -c mine"
local ok, problem = pcall(dofile, arg[1] .. "/hyprland.lua")
print(table.concat(log, "\n"))
print("problem: " .. tostring(ok and "none" or problem))
for _, b in ipairs(binds) do if not b.off then print("left " .. b.keys .. " = " .. tostring(b.does)) end end
for key in pairs(DYNOSHELL_YIELDED) do print("yielded " .. key) end
"""


def base(folder: Path) -> None:
    lua = next((p for p in ("lua5.4", "lua", "luajit", "lua5.5") if shutil.which(p)), None)
    if lua is None:
        print("note: no lua here; config/hyprland.lua was only read, not run")
        return

    def run(parts: dict[str, str]) -> str:
        own = Path(tempfile.mkdtemp(dir=folder))
        shutil.copy(BASE, own / "hyprland.lua")
        for name, text in parts.items():
            (own / name).write_text(text)
        (own / "run.lua").write_text(LUA)
        return subprocess.run([lua, str(own / "run.lua"), str(own)], text=True, capture_output=True, timeout=20, check=False).stdout

    out = run({})
    check("alone: loads", "problem: none" in out, out)
    check("alone: a terminal and close", "bind SUPER + Return" in out and "bind SUPER + Q" in out, out)
    check("it starts DynoShell and the password window", "exec qs -c mine" in out and "exec for d in" in out, out)

    names = ["kept", "environment", "monitors", "input", "input-options", "keybinds", "startup", "custom"]
    parts = {f"{n}.lua": f'hl.config("{n}") hl["part_{n}"]()' for n in names}
    parts["keybinds.lua"] += " DYNOSHELL_KEYS = true"
    parts["startup.lua"] += " DYNOSHELL_ADMIN_WINDOW = false"
    out = run(parts)
    check("every part, custom.lua last", re.findall(r"^part_(.*)$", out, re.M) == names, out)
    check("with shortcuts of its own there are no others", "bind " not in out, out)
    check("the password window can be off", "exec for d in" not in out, out)

    # A key of your own takes the place of DynoShell's, however it is written; the same key twice
    # is as you wrote it, and a submap has keys of its own.
    mine = {"keybinds.lua": """DYNOSHELL_KEYS = true
hl.bind("SUPER + D", "dashboard") hl.bind("SUPER + SHIFT + code:10", "one") hl.bind("SUPER + Prior", "previous") hl.bind("SUPER + W", "weather") hl.bind("SUPER + Q", "close")""",
            "custom.lua": """hl.bind("super+d", "mine") hl.bind("SUPER + D", "mine too") hl.bind("shift + WIN + 1", "my one") hl.bind("MOD4 + Page_Up", "my up")
hl.define_submap("resize", function() hl.bind("SUPER + W", "in the submap") end) hl.bind("SUPER + F9", "new") hl.bind("super + Q", "refused")"""}
    out = run(mine)
    left = re.findall(r"^left (.*)$", out, re.M)
    check("custom.lua takes a key over", "problem: none" in out and sorted(left) == sorted([
        "super+d = mine", "SUPER + D = mine too", "shift + WIN + 1 = my one", "MOD4 + Page_Up = my up", "SUPER + W = weather",
        "SUPER + W = in the submap", "SUPER + Q = close", "SUPER + F9 = new"]), out)
    check("... and DynoShell knows which", set(re.findall(r"^yielded (.*)$", out, re.M)) ==
          {"SUPER+D", "SUPER+SHIFT+CODE:10", "SHIFT+WIN+1", "SUPER+PRIOR", "MOD4+PAGE_UP"}, out)
    out = run({"custom.lua": 'hl.bind("SUPER + Return", "kitty") error("half")'})
    check("also the first two, and with a mistake further down", re.findall(r"^left (.*)$", out, re.M) == ["SUPER + Q = close", "SUPER + Return = kitty"]
          and "DynoShell, custom.lua" in out, out)

    parts["monitors.lua"] = "this is not Lua"
    parts["custom.lua"] = "hl.part_custom() error('mine')"
    parts["keybinds.lua"] = "hl.part_keybinds() error('half')"
    out = run(parts)
    check("a broken part: the others load", re.findall(r"^part_(.*)$", out, re.M) == ["kept", "environment", "input", "input-options", "keybinds", "startup", "custom"], out)
    check("a broken part is named", all(n in out for n in ("DynoShell, monitors.lua", "DynoShell, custom.lua", "DynoShell, keybinds.lua")), out)
    check("broken shortcuts: a terminal and close", "bind SUPER + Return" in out, out)


def main() -> int:
    text, script = BASE.read_text(), SCRIPT.read_text()
    agents = re.search(r"for n in (.*?); do", text), re.search(r"for n in (.*?); do", script)
    check("the script and the config look for the same password windows", agents[0] and agents[1] and agents[0][1] == agents[1][1], agents)

    with tempfile.TemporaryDirectory(prefix="dynoshell-hyprconf-") as folder:
        # Each part has homes of its own, so they run side by side.
        def run(part: "callable", shell: str) -> None:
            def new() -> Home:
                return Home(Path(tempfile.mkdtemp(dir=folder)), shell)

            try:
                part(new)
            except (OSError, KeyError, ValueError) as e:
                check(f"{part.__name__} with {shell}", False, repr(e))

        with ThreadPoolExecutor(4) as pool:
            for shell in ("sh", "bash"):
                for part in (question, take_and_back, kinds, others, own_file, silent, reading):
                    pool.submit(run, part, shell)
            pool.submit(base, Path(folder))

    for p in problems:
        print("FAIL:", p)
    print(f"hyprland config script: {passed} checks passed, {len(problems)} failed")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
