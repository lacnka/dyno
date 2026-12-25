#!/usr/bin/env python3
"""Runs the real plugins/titlebars/titlebars.sh, build.sh and gtk.sh in a temporary home folder,
with stand-in hyprctl, g++, pkg-config and gsettings programs. usage: titlebars_script_test.py

Checked: the title bars are built once, then only loaded; built again for another Hyprland or
another version of the plugin, and the old build removed; a build that fails, a missing compiler,
missing headers, an unknown Hyprland and one that was updated under the running one are told
apart and nothing is loaded; a crash soon after loading, or a crash report with the title bars in
its list of calls, keeps them from being loaded until a person asks again; the GTK settings of
the person come back exactly as they were, whatever they were (nothing, a file, a link to a
theme), and a change someone else made since is left alone."""
from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
SCRIPTS = PROJECT / "plugins" / "titlebars"
VERSION = (SCRIPTS / "VERSION").read_text().strip()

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
# Too busy to answer the next question; the plugin is loaded all the same.
if [ -f "$FAKE/busy" ]; then
    rm -f "$FAKE/busy"
    echo "Hyprland IPC didn't respond in time"
    exit 6
fi
if [ "$1 $2" = "plugin load" ] && [ -f "$FAKE/busy-load" ]; then
    mv "$FAKE/busy-load" "$FAKE/busy"
    printf '%s' "$3" > "$FAKE/plugin"
    echo "Hyprland IPC didn't respond in time"
    exit 6
fi
if [ "$1 $2" = "plugin load" ] && [ -f "$FAKE/lost-load" ]; then
    rm -f "$FAKE/lost-load"
    echo "Hyprland IPC didn't respond in time"
    exit 6
fi
case "$1" in
    version) cat "$FAKE/version.json" ;;
    plugin)
        if [ "$2" = load ]; then
            [ -f "$FAKE/refuse" ] && { cat "$FAKE/refuse"; [ -f "$FAKE/refuse-once" ] && rm -f "$FAKE/refuse"; exit 0; }
            printf '%s' "$3" > "$FAKE/plugin"; echo ok
        else
            [ "$(cat "$FAKE/plugin")" = "$3" ] && rm -f "$FAKE/plugin"; echo ok
        fi ;;
    dynotitlebars)
        [ -f "$FAKE/gone" ] && exit 1
        if [ ! -f "$FAKE/plugin" ]; then echo "unknown request"; exit 0; fi
        [ "$2" = off ] && echo ok
        [ "$2" = state ] && echo "{\\"version\\": \\"$(cat "$FAKE/plugin-version")\\", \\"path\\": \\"$(cat "$FAKE/plugin")\\", \\"on\\": true, \\"windows\\": []}" ;;
esac
exit 0
"""

GXX = """#!/bin/sh
# -E: the text of build.sh with the values of the installed headers.
for a in "$@"; do [ "$a" = -E ] && { echo; cat "$FAKE/headers"; exit 0; }; done
[ -s "$FAKE/broken" ] && { cat "$FAKE/broken" >&2; exit 1; }
echo "$*" >> "$FAKE/built"
while [ $# -gt 0 ]; do [ "$1" = -o ] && echo made > "$2"; shift; done
exit 0
"""

PKG = """#!/bin/sh
[ -f "$FAKE/no-headers" ] && exit 1
[ "$1" = --modversion ] && cat "$FAKE/header-version"
exit 0
"""

GSETTINGS = """#!/bin/sh
[ "$1" = get ] && { printf "'%s'\\n" "$(cat "$FAKE/layout")"; exit 0; }
printf '%s' "$4" > "$FAKE/layout"
"""


class Home:
    def __init__(self, folder: Path) -> None:
        self.home = folder / "home"
        self.fake = folder / "fake"
        self.bin = folder / "bin"
        for path in (self.home, self.fake, self.bin):
            path.mkdir()
        for name, text in (("hyprctl", HYPRCTL), ("g++", GXX), ("pkg-config", PKG), ("gsettings", GSETTINGS)):
            (self.bin / name).write_text(text)
            (self.bin / name).chmod(0o755)
        self.state = self.home / ".local/state/dynoshell/titlebars"
        self.reports = self.home / ".cache/hyprland"
        self.reports.mkdir(parents=True)
        self.session = "one"
        self.hyprland("aaaa", "0.57.2")
        self.set("plugin-version", VERSION)
        self.set("layout", "appmenu:close")

    def set(self, name: str, text: str) -> None:
        (self.fake / name).write_text(text)

    def drop(self, *names: str) -> None:
        for name in names:
            (self.fake / name).unlink(missing_ok=True)

    def get(self, name: str) -> str:
        path = self.fake / name
        return path.read_text() if path.exists() else ""

    # The one that runs, and (unless told otherwise) its headers.
    def hyprland(self, commit: str, version: str, headers: bool = True) -> None:
        self.abi = f"{commit}_aq_0.16_hu_0.14_hg_0.8_hc_0.1_hlg_0.6"
        self.set("version.json", json.dumps({"commit": commit, "version": version, "commit_message": "x \"commit\"", "abiHash": self.abi}, indent=4))
        if headers:
            self.set("headers", f'@ "{commit}" "0.16.3" "0.14.5" "0.8.0" "0.1.14" "0.6.8"\n')
            self.set("header-version", version)

    # A new login: nothing is loaded.
    def login(self, session: str) -> None:
        self.session = session
        self.drop("plugin")

    def run(self, script: str, *args: str, **env: str) -> list[str]:
        done = subprocess.run(["sh", str(SCRIPTS / script), *args], capture_output=True, text=True, timeout=30, env={
            "PATH": f"{self.bin}:/usr/bin:/bin", "HOME": str(self.home), "FAKE": str(self.fake), "HYPRLAND_INSTANCE_SIGNATURE": self.session,
            "DYNOSHELL_TITLEBARS_SETTLE": "0", **env})
        if done.stderr:
            problems.append(f"{script} {' '.join(args)[:40]} wrote to stderr: {done.stderr[:200]}")
        return done.stdout.splitlines()

    def builds(self) -> list[str]:
        return sorted(p.parent.name for p in self.state.glob("*/titlebars.so"))


def titlebars(h: Home) -> None:
    said = h.run("titlebars.sh", "up")
    check("the first time they are built and loaded", said == ["building", "loading", "ready"], said)
    check("for this Hyprland and this version of the plugin", h.builds() == [f"{h.abi}-{VERSION}"], h.builds())
    check("nothing is left of the build", not list(h.state.glob("*/.build*")), list(h.state.glob("*/*")))
    check("the marker is gone after a while", not (h.state / "trying").exists())
    said = h.run("titlebars.sh", "up")
    check("loaded already: nothing to do", said == ["ready"], said)

    h.login("two")
    said = h.run("titlebars.sh", "up")
    check("the next login only loads them", said == ["loading", "ready"], said)
    h.run("titlebars.sh", "down")
    check("down takes the bars away", h.get("calls").splitlines()[-1] == "dynotitlebars off", h.get("calls"))

    # A library changed under the same number: Hyprland refuses the old file.
    h.login("three")
    h.set("refuse", "Plugin could not be loaded: built for another Hyprland version")
    h.set("refuse-once", "")
    said = h.run("titlebars.sh", "up")
    check("refused: built again, once", said == ["loading", "building", "loading", "ready"], said)
    h.login("four")
    h.drop("refuse-once")
    h.set("refuse", "no thank you")
    said = h.run("titlebars.sh", "up")
    check("refused again: Hyprland's words", said == ["loading", "building", "loading", "problem load no thank you"], said)
    check("that is no crash", not (h.state / "trying").exists())
    h.drop("refuse")

    # Hyprland draws everything again after a plugin and answers late.
    h.login("busy")
    h.set("busy-load", "")
    said = h.run("titlebars.sh", "up")
    check("a late answer is waited for, not taken for a refusal", said == ["loading", "ready"], said)

    h.login("busier")
    h.set("lost-load", "")
    h.set("built", "")
    said = h.run("titlebars.sh", "up")
    check("no answer and nothing loaded: asked again, not built again", said == ["loading", "ready"] and h.get("built") == "", [said, h.get("built")])

    # `busy`: the next question gets no answer.
    h.set("busy", "")
    before = len(h.get("calls").splitlines())
    h.run("titlebars.sh", "down")
    calls = h.get("calls").splitlines()[before:]
    check("a busy Hyprland is asked again to take the bars away", calls == ["dynotitlebars off"] * 2, calls)

    # Another version of the plugin while the old one is loaded.
    h.run("titlebars.sh", "up")
    h.set("plugin-version", "0")
    before = len(h.get("calls").splitlines())
    said = h.run("titlebars.sh", "up")
    calls = h.get("calls").splitlines()[before:]
    unload = next((i for i, c in enumerate(calls) if c.startswith("plugin unload /")), -1)
    check("bars of another version are turned off, then unloaded", unload > 0 and calls[unload - 1] == "dynotitlebars off", calls)

    # Hyprland 0.55 and 0.56 crash when bars of version 4 or older are taken out while a window
    # is out of sight: those stay until the session ends.
    for number in ("0.55.4", "0.56.2"):
        for old, stays in (("2", True), ("4", True), (str(int(VERSION) + 1), False)):
            h.login(f"old-{number}-{old}")
            h.hyprland("aaaa", number)
            h.set("plugin-version", VERSION)
            h.run("titlebars.sh", "up")
            h.set("plugin-version", old)
            before = len(h.get("calls").splitlines())
            said = h.run("titlebars.sh", "up")
            calls = h.get("calls").splitlines()[before:]
            left = not any(c.startswith("plugin ") or c.endswith(" off") for c in calls)
            check(f"version {old} in Hyprland {number}: {'stays until a login' if stays else 'taken out'}", left == stays and (said == ["problem login"]) == stays, [said, calls])
    h.login("after")
    h.set("plugin-version", VERSION)
    check("after the login the new ones start", h.run("titlebars.sh", "up") == ["loading", "ready"])
    h.hyprland("aaaa", "0.57.2")

    # Hyprland was updated: first the files, then (after a login) the one that runs.
    h.login("five")
    h.set("headers", '@ "bbbb" "0.16.3" "0.14.5" "0.8.0" "0.1.14" "0.6.8"\n')
    said = h.run("titlebars.sh", "up")
    check("updated, still running: the old build is loaded", said == ["loading", "ready"], said)
    h.login("six")
    for build in h.state.glob("*/titlebars.so"):
        build.unlink()
    said = h.run("titlebars.sh", "up")
    check("updated and nothing built: wait for a login", said == ["building", "problem build 6"], said)
    h.hyprland("bbbb", "0.57.3")
    said = h.run("titlebars.sh", "up")
    check("after the login they are built for it", said == ["building", "loading", "ready"] and h.builds() == [f"{h.abi}-{VERSION}"], [said, h.builds()])
    h.login("seven")
    h.hyprland("cccc", "0.57.4")
    h.run("titlebars.sh", "up")
    check("and the old build is removed", h.builds() == [f"{h.abi}-{VERSION}"], h.builds())

    # What can be missing.
    h.login("eight")
    h.hyprland("dddd", "0.58.0")
    check("a Hyprland it does not know", h.run("titlebars.sh", "up") == ["building", "problem build 5"])
    h.hyprland("eeee", "0.56.2")
    h.set("no-headers", "")
    check("no headers", h.run("titlebars.sh", "up") == ["building", "problem build 4"])
    h.drop("no-headers")
    check("no compiler", h.run("titlebars.sh", "up", CXX="g++-none") == ["building", "problem build 3"])
    h.set("broken", "a.hpp:3:10: fatal error: glslang/b.h: No such file or directory\n")
    check("a header of another package", h.run("titlebars.sh", "up") == ["building", "problem build 4"])
    h.set("broken", "error: nope\n")
    check("a build that fails", h.run("titlebars.sh", "up") == ["building", "problem build 1"])
    check("its words are kept", "error: nope" in (h.state / "build.log").read_text())
    h.drop("broken")
    check("nothing was loaded", h.get("plugin") == "")
    h.set("version.json", "")
    check("Hyprland does not answer", h.run("titlebars.sh", "up") == ["problem hyprland"])
    h.hyprland("eeee", "0.56.2")

    # Crashes.
    h.run("titlebars.sh", "up")
    (h.state / "trying").write_text("eight\n")
    h.drop("plugin")
    check("DynoShell started again in the same session: no crash", h.run("titlebars.sh", "up")[-1] == "ready")
    (h.state / "trying").write_text("eight\n")
    h.login("nine")
    check("Hyprland ended right after loading: not again", h.run("titlebars.sh", "up") == ["problem crashed"])
    check("still not at the next login", h.run("titlebars.sh", "up") == ["problem crashed"])
    said = h.run("titlebars.sh", "up", "again")
    check("until a person asks", said == ["loading", "ready"], said)

    # A logout soon after a login is no crash: Hyprland takes its lock file away first.
    def session(name: str, seconds: float) -> tuple[subprocess.Popen, Path]:
        h.login(name)
        lock = h.home / "run/hypr" / name / "hyprland.lock"
        lock.parent.mkdir(parents=True)
        lock.write_text("77\nwayland-1\n")
        run = subprocess.Popen(["sh", str(SCRIPTS / "titlebars.sh"), "up"], stdout=subprocess.PIPE, text=True, env={
            "PATH": f"{h.bin}:/usr/bin:/bin", "HOME": str(h.home), "FAKE": str(h.fake), "HYPRLAND_INSTANCE_SIGNATURE": name,
            "XDG_RUNTIME_DIR": str(h.home / "run"), "DYNOSHELL_TITLEBARS_SETTLE": str(seconds)})
        while run.stdout.readline().strip() != "ready":
            pass
        return run, lock

    run, lock = session("out", 20)
    marked = (h.state / "trying").exists()
    lock.unlink()
    run.terminate()
    run.wait(timeout=10)
    check("a logout within half a minute is no crash", marked and not (h.state / "trying").exists(), marked)
    run, lock = session("out2", 0.4)
    lock.unlink()
    h.set("gone", "")
    run.wait(timeout=20)
    h.drop("gone")
    check("... also when the script outlives the session", not (h.state / "trying").exists())
    # In again before the half minute is over: the marker is still there then.
    run, lock = session("quick", 20)
    lock.unlink()
    again, _ = session("quick2", 0.2)
    again.wait(timeout=10)
    run.kill()
    check("... also when the next login comes sooner", again.returncode == 0 and not (h.state / "trying").exists())
    run, lock = session("fell", 20)
    run.kill()
    h.login("fell2")
    said = h.run("titlebars.sh", "up", XDG_RUNTIME_DIR=str(h.home / "run"))
    check("... and a session that left its lock file crashed", said == ["problem crashed"], said)
    (h.state / "trying").unlink()
    run, lock = session("down", 20)
    run.terminate()
    run.wait(timeout=10)
    check("DynoShell ending is no reason to trust them yet", (h.state / "trying").exists())
    h.run("titlebars.sh", "down")
    check("turning them off while Hyprland runs: no crash either", not (h.state / "trying").exists())
    h.login("back")
    check("... so they start at the next login", h.run("titlebars.sh", "up")[-1] == "ready")

    report = h.reports / "hyprlandCrashReport77.txt"
    old = time.time() - 60
    os.utime(h.state / "loaded", (old, old))
    h.login("ten")
    report.write_text("Plugins:\n\tdynoshell-titlebars (DynoShell) 1\nBacktrace:\n\t#0 | /usr/bin/Hyprland(+0x1)\nLog tail:\nloaded /home/x/dynoshell/titlebars/a-1/titlebars.so\n")
    check("a crash without them in its calls: they start", h.run("titlebars.sh", "up")[-1] == "ready")
    os.utime(h.state / "loaded", (old, old))
    h.login("eleven")
    report.write_text("Backtrace:\n\t#0 | /home/x/.local/state/dynoshell/titlebars/a-1/titlebars.so(+0x12) [0x7f]\n\t\t??\n\nLog tail:\n")
    check("a crash inside them: not again", h.run("titlebars.sh", "up") == ["problem crashed"])
    check("until a person asks (2)", h.run("titlebars.sh", "up", "again")[-1] == "ready")
    h.login("twelve")
    check("and that old report does not count any more", h.run("titlebars.sh", "up")[-1] == "ready")


def stopped(h: Home) -> None:
    h.session = "stop"
    h.hyprland("ffff", "0.57.9")
    (h.bin / "g++").write_text(GXX.replace('while [ $#', 'sleep 5\nwhile [ $#'))
    run = subprocess.Popen(["sh", str(SCRIPTS / "titlebars.sh"), "up"], stdout=subprocess.PIPE, text=True, env={
        "PATH": f"{h.bin}:/usr/bin:/bin", "HOME": str(h.home), "FAKE": str(h.fake), "HYPRLAND_INSTANCE_SIGNATURE": h.session})
    time.sleep(0.5)
    begun = time.time()
    run.terminate()
    run.wait(timeout=10)
    check("turned off while building: it stops at once", time.time() - begun < 1, time.time() - begun)
    time.sleep(0.3)
    check("and leaves nothing half done", not h.builds() and not list(h.state.glob("*/.build*")), list(h.state.glob("*/*")))


def tree(folder: Path) -> dict[str, str]:
    return {str(p.relative_to(folder)): ("-> " + os.readlink(p) if p.is_symlink() else p.read_text()) for p in sorted(folder.rglob("*")) if p.is_symlink() or p.is_file()}


def gtk(h: Home) -> None:
    config = h.home / ".config"
    ours = "close,minimize,maximize:"
    theme = h.home / ".themes/Pretty/gtk.css"
    theme.parent.mkdir(parents=True)
    theme.write_text("window { color: red; }\n")
    (config / "gtk-3.0").mkdir(parents=True)
    (config / "gtk-3.0/gtk.css").write_text("@define-color accent #123456;\nbutton { margin: 0; }\n")
    (config / "gtk-3.0/settings.ini").write_text("# mine\n[Settings]\ngtk-theme-name=Pretty\ngtk-decoration-layout = :close\ngtk-font-name=Inter 11\n")
    (config / "gtk-4.0").mkdir()
    (config / "gtk-4.0/gtk.css").symlink_to("../../.themes/Pretty/gtk.css")
    before = tree(config)

    h.run("gtk.sh", "off")
    check("off without on changes nothing", tree(config) == before and h.get("layout") == "appmenu:close", tree(config))

    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    now = tree(config)
    check("the buttons move", h.get("layout") == ours, h.get("layout"))
    check("settings.ini says it too, for GTK 4 without a desktop portal", now["gtk-4.0/settings.ini"] == f"[Settings]\ngtk-decoration-layout={ours}\n", now)
    check("one that was there keeps every other line", now["gtk-3.0/settings.ini"] == before["gtk-3.0/settings.ini"].replace(" = :close", "=" + ours), now["gtk-3.0/settings.ini"])
    check("a file of its own holds the colours, one for GTK 3 and one for GTK 4", now["gtk-3.0/dynoshell-titlebar.css"] == "a { }\n" and now["gtk-4.0/dynoshell-titlebar.css"] == "a4 { }\n", now)
    check("gtk.css reads it first and is otherwise as it was", now["gtk-3.0/gtk.css"].startswith('@import url("dynoshell-titlebar.css");')
          and now["gtk-3.0/gtk.css"].endswith("\n" + before["gtk-3.0/gtk.css"]), now["gtk-3.0/gtk.css"])
    check("a theme's file is read, not written", f'@import url("file://{theme}");' in now["gtk-4.0/gtk.css"] and theme.read_text() == "window { color: red; }\n", now["gtk-4.0/gtk.css"])

    h.run("gtk.sh", "on", ":minimize,maximize,close", "b { }", "b4 { }")
    now = tree(config)
    check("another choice: one import, new colours", now["gtk-3.0/gtk.css"].count("dynoshell-titlebar.css") == 1 and now["gtk-3.0/dynoshell-titlebar.css"] == "b { }\n", now)
    check("the other side in settings.ini, once", all(now[f"gtk-{v}.0/settings.ini"].count("gtk-decoration-layout=:minimize,maximize,close\n") == 1
          and now[f"gtk-{v}.0/settings.ini"].count("decoration-layout") == 1 for v in (3, 4)), now)
    h.run("gtk.sh", "off")
    check("off: everything is as it was", tree(config) == before and h.get("layout") == "appmenu:close", [tree(config), h.get("layout")])
    check("and nothing is left behind", not (h.home / ".local/state/dynoshell/gtk").exists())

    for name in ("gtk-3.0/gtk.css", "gtk-4.0/gtk.css", "gtk-3.0/settings.ini"):
        (config / name).unlink()
    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    h.run("gtk.sh", "off")
    check("without files before there are none after", tree(config) == {}, tree(config))

    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    h.set("layout", ":close")
    (config / "gtk-4.0/gtk.css").write_text("mine { }\n")
    h.run("gtk.sh", "off")
    check("what someone changed since stays", h.get("layout") == ":close" and tree(config) == {"gtk-4.0/gtk.css": "mine { }\n"}, [h.get("layout"), tree(config)])

    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    h.set("layout", ":close,icon")
    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    h.run("gtk.sh", "off")
    check("a later change of the person is what comes back", h.get("layout") == ":close,icon", h.get("layout"))

    # settings.ini: without our line, with one changed since, and a link.
    (config / "gtk-3.0").mkdir(exist_ok=True)
    ini, other = config / "gtk-3.0/settings.ini", config / "gtk-4.0/settings.ini"
    ini.write_text("[Settings]\ngtk-theme-name=Pretty\n")
    kept = h.home / "dotfiles.ini"
    kept.write_text("[Settings]\ngtk-cursor-theme-size=24\n")
    other.symlink_to(kept)
    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    check("the line goes under [Settings]", ini.read_text() == f"[Settings]\ngtk-decoration-layout={ours}\ngtk-theme-name=Pretty\n", ini.read_text())
    check("a linked settings.ini is left alone", other.is_symlink() and kept.read_text() == "[Settings]\ngtk-cursor-theme-size=24\n", kept.read_text())
    h.run("gtk.sh", "off")
    check("and comes out again", ini.read_text() == "[Settings]\ngtk-theme-name=Pretty\n", ini.read_text())
    h.run("gtk.sh", "on", ours, "a { }", "a4 { }")
    ini.write_text("[Settings]\ngtk-decoration-layout=:close\n")
    h.run("gtk.sh", "off")
    check("one changed since stays", ini.read_text() == "[Settings]\ngtk-decoration-layout=:close\n", ini.read_text())


with tempfile.TemporaryDirectory(prefix="titlebars-test-") as one, tempfile.TemporaryDirectory(prefix="titlebars-gtk-") as two:
    home = Home(Path(one))
    titlebars(home)
    for path in home.state.glob("*/titlebars.so"):
        path.unlink()
    stopped(home)
    gtk(Home(Path(two)))

print(f"titlebars scripts: {passed} checks ok, {len(problems)} problems")
for problem in problems:
    print("  - " + problem)
sys.exit(1 if problems else 0)
