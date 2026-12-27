"""Answers the commands the shell runs on Linux with what Windows has. A command without an answer counts as a
program that is not installed (Missing): the shell then turns that one feature off and says so."""
from __future__ import annotations

import json
import os
import platform
import re
import shutil
import subprocess
import time
from datetime import datetime
from pathlib import Path

import psutil

from . import paths, updater
from .paths import IS_WINDOWS, to_shell, to_system
from .procs import Missing

if IS_WINDOWS:
    from . import win
else:
    from . import fake as win

native = None  # set by app.py

HAS = {"systemctl", "getent", "systemd-inhibit", "wl-paste", "wl-copy", "cliphist", "grim", "wf-recorder", "hyprsunset", "pactl", "pw-play", "wpctl",
       "brightnessctl", "ddcutil", "lspci", "hyprctl", "hyprshutdown", "hyprlock", "python3"}


def router(command, run):
    name = command[0].split("/")[-1]
    if name in ("sh", "bash"):
        return script(command, run)
    if name == "env":
        return router([c for c in command[1:] if "=" not in c], run)
    handler = PROGRAMS.get(name)
    if handler is None:
        raise Missing(name)
    handler(command[1:], run)


# =================================
# SCRIPTS
# =================================

def script(command, run):
    if len(command) == 3 and command[1] == "-lc":
        return run_typed(command[2], run)
    if len(command) < 3 or command[1] != "-c":
        raise Missing(command[1] if len(command) > 1 else "sh")
    text, args = command[2], command[4:]
    for mark, handler in SCRIPTS:
        if mark in text:
            return handler(args, run, text)
    raise Missing(text[:80])


def s_have(args, run, _):
    run.finish(0, "".join(a + "\n" for a in args if a in HAS))


def s_prepare(args, run, _):
    folder = Path(to_system(args[0]))
    folder.mkdir(parents=True, exist_ok=True)
    run.finish()


def s_backup(args, run, _):
    path = to_system(args[0])
    if os.path.isfile(path):
        shutil.copy2(path, path + ".bak")
    run.finish()


MODES_FILE = paths.STATE / "modes"


def s_dnd(args, run, text):
    if "printf" in text:
        MODES_FILE.write_text("\n".join(args) + "\n", encoding="utf-8")
        run.finish()
    else:
        run.finish(0, MODES_FILE.read_text(encoding="utf-8") if MODES_FILE.exists() else "")


def s_snapshot(_args, run, _):
    memory, disk = psutil.virtual_memory(), psutil.disk_usage(str(paths.HOME))
    gib = 1024 ** 3
    lines = {"os": win.system_name(), "kernel": win.system_build(), "hostname": platform.node(), "session": "DynoShell", "session_type": "Windows",
             "cpu": win.cpu_name(), "cpu_threads": psutil.cpu_count(), "gpu": win.gpu_name(),
             "memory": f"{(memory.total - memory.available) / gib:.1f}|{memory.total / gib:.1f}",
             "disk": f"{disk.used / gib:.1f}|{disk.total / gib:.1f}|{disk.percent:.0f}%", "uptime": int(time.time() - psutil.boot_time())}
    run.finish(0, "".join(f"{k}={v}\n" for k, v in lines.items()))


def s_metrics(_args, run, _):
    c, m, s = psutil.cpu_times(), psutil.virtual_memory(), psutil.swap_memory()
    busy = psutil.cpu_percent() / 100 * psutil.cpu_count()
    out = ["--cpu", "cpu {} 0 {} {} 0 0 0 0".format(int(c.user * 100), int(c.system * 100), int(c.idle * 100)), "--load", f"{busy:.2f} {busy:.2f} {busy:.2f}",
           "--mem", f"MemTotal: {m.total // 1024} kB", f"MemAvailable: {m.available // 1024} kB", f"SwapTotal: {s.total // 1024} kB", f"SwapFree: {s.free // 1024} kB",
           "--temp", "--net"]
    stats = psutil.net_if_stats()
    for i, (name, n) in enumerate(psutil.net_io_counters(pernic=True).items()):
        if re.match(r"loopback|lo$|vethernet|virtualbox|vmware", name, re.I) or name in stats and not stats[name].isup:
            continue
        out.append(f"eth{i}: {n.bytes_recv} {n.packets_recv} 0 0 0 0 0 0 {n.bytes_sent} {n.packets_sent} 0 0 0 0 0 0")
    run.finish(0, "\n".join(out) + "\n")


def s_windows(args, run, text):
    parts = []
    for wanted in re.findall(r"hyprctl -j (\w+)", text):
        parts.append(json.dumps(hypr(wanted)))
    run.finish(0, ("\n" + args[0] + "\n").join(parts) if args else "\n".join(parts))


def s_screenshot(_args, run, _):
    folder = pictures() / "Screenshots"
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"screenshot-{datetime.now():%Y%m%d-%H%M%S}.png"
    ok = native.on_main(lambda: native.screenshot(str(path)))
    run.finish(0 if ok else 1, "", "" if ok else "Windows gave no picture of the screen.")


def s_record(args, run, _):
    folder = videos() / "ScreenRecordings"
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"recording-{datetime.now():%Y%m%d-%H%M%S}.mp4"
    problem = native.on_main(lambda: native.record_start(str(path), bool(args and args[0])))
    if problem:
        run.finish(1, "", problem)
        return
    while not run.stopped:
        time.sleep(0.1)
        if native.record_problem:
            break
    native.on_main(native.record_stop)
    deadline = time.time() + 8
    while native.recording and time.time() < deadline:
        time.sleep(0.05)
    finish_after_stop(run, 1 if native.record_problem else 0, to_shell(path) + "\n", native.record_problem)


def finish_after_stop(run, code, out="", err=""):
    run.finish(code, out, err)


def s_clip_restore(args, run, _):
    run.finish(0 if native.on_main(lambda: native.clipboard.restore(args[0])) else 1)


def s_clip_delete(args, run, _):
    native.on_main(lambda: native.clipboard.delete(args[0].split("\t")[0]))
    run.finish()


def s_copy(args, run, _):
    native.on_main(lambda: native.clipboard.copy_text(args[0]))
    run.finish()


def s_ok(_args, run, _):
    run.finish()


SCRIPTS = [
    ("settings.json", s_prepare),
    ('.bak"', s_backup),
    ("dynoshell-modes", s_dnd),
    ("command -v", s_have),
    ("printf 'os=", s_snapshot),
    ("echo --cpu", s_metrics),
    ("grim", s_screenshot),
    ("wf-recorder", s_record),
    ("cliphist decode", s_clip_restore),
    ("cliphist delete", s_clip_delete),
    ("cliphist store", s_ok),
    ('printf "%s" "$1" | wl-copy', s_copy),
    ("--watch.*cliphist", s_ok),
    ("hyprctl -j", s_windows),
    ("index.theme", s_ok),
    ("/proc/", s_ok),
]


# =================================
# PROGRAMS
# =================================

def known_folder(name: str, fallback: str) -> Path:
    if IS_WINDOWS:
        import winreg
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders") as key:
                return Path(os.path.expandvars(winreg.QueryValueEx(key, name)[0]))
        except OSError:
            pass
    return paths.HOME / fallback


def pictures():
    return known_folder("My Pictures", "Pictures")


def videos():
    return known_folder("My Video", "Videos")


def p_cat(args, run):
    path = args[-1]
    if path.endswith("user-dirs.dirs"):
        return run.finish(0, f'XDG_PICTURES_DIR="{to_shell(pictures())}"\n')
    try:
        run.finish(0, Path(to_system(path)).read_text(encoding="utf-8"))
    except OSError as error:
        run.finish(1, "", str(error))


def p_find(args, run):
    paths_ = [a for a in args if a.startswith("/")]
    kinds = tuple(a.lstrip("*").lower() for a in args if a.startswith("*."))
    out = []
    for base in paths_:
        root = to_system(base.rstrip("/") + "/")
        depth = root.rstrip("\\/").count(os.sep)
        for folder, inside, files in os.walk(root, followlinks=False):
            if folder.rstrip("\\/").count(os.sep) - depth >= 3:
                inside[:] = []
            inside[:] = [d for d in inside if not d.startswith((".", "$"))]
            out += [to_shell(os.path.join(folder, f)) for f in files if f.lower().endswith(kinds)]
            if len(out) > 4000:
                break
    run.finish(0, "\n".join(out))


def p_hyprctl(args, run):
    plain = [a for a in args if a != "-j"]
    if not plain:
        raise Missing("hyprctl")
    what = plain[0]
    if what == "eval":
        lua = " ".join(plain[1:])
        found = re.search(r'action = "(on|off)"', lua)
        if "dpms" in lua and found:
            if found[1] == "off":
                win.screens_off()
        return run.finish(0, "ok")
    if what == "switchxkblayout":
        win.use_layout(int(plain[2]) if plain[2].isdigit() else 0)
        return run.finish(0, "ok")
    if what == "getoption":
        layouts, _ = win.layouts()
        text = {"input:kb_layout": ",".join(o[1] for o in layouts), "input:kb_variant": "," * (len(layouts) - 1)}.get(plain[1], "")
        return run.finish(0, json.dumps({"option": plain[1], "str": text, "set": True}))
    if what in ("reload", "setcursor", "keyword", "dispatch"):
        return run.finish(0, "ok")
    if what == "hyprsunset":
        # temperature 4000 | gamma 90 | identity
        if plain[1:2] == ["temperature"] and len(plain) > 2:
            win.set_warmth(int(float(plain[2])))
        elif plain[1:2] == ["identity"]:
            win.set_warmth(6500)
        return run.finish(0, "ok")
    answer = hypr(what)
    if answer is None:
        raise Missing("hyprctl " + what)
    run.finish(0, json.dumps(answer))


def hypr(what):
    """The same shapes as `hyprctl -j`."""
    if what == "clients":
        return native.clients()
    if what == "activewindow":
        return {"fullscreen": 2 if native.fullscreen else 0, "address": hex(win.foreground())}
    if what == "workspaces":
        return [{"id": d["id"], "name": d["name"], "windows": d["windows"], "tiledLayout": ""} for d in native.desktops_now]
    if what == "monitors":
        return [{"id": i, "name": s["name"], "description": s["name"], "width": round(s["width"] * s["devicePixelRatio"]), "height": round(s["height"] * s["devicePixelRatio"]),
                 "x": s["x"], "y": s["y"], "scale": s["devicePixelRatio"], "refreshRate": s["refreshRate"], "transform": 0, "focused": i == 0, "disabled": False,
                 "availableModes": [], "make": "", "model": s["name"], "serial": ""} for i, s in enumerate(native.screens_now)]
    if what == "devices":
        layouts, now = win.layouts()
        return {"keyboards": [{"name": "keyboard", "main": True, "active_keymap": layouts[now][2] if layouts else "", "layout": ",".join(o[1] for o in layouts),
                               "active_layout_index": now}], "mice": [], "touch": [], "tablets": []}
    if what == "version":
        return {"version": "0.57.0", "tag": "v0.57.0", "commit": "windows"}
    if what in ("layers", "animations", "binds"):
        return {} if what == "layers" else []
    return None


def p_hyprsunset(args, run):
    kelvin = next((int(float(b)) for a, b in zip(args, args[1:]) if a in ("-t", "--temperature")), 4500)
    if not win.set_warmth(kelvin):
        return run.finish(1, "", "This graphics driver does not let apps change the colours of the screen.")
    while not run.stopped:
        time.sleep(0.2)
    win.set_warmth(6500)


def p_pgrep(_args, run):
    run.finish(1)


def p_wpctl(args, run):
    volume = win.default_volume("source" if "@DEFAULT_AUDIO_SOURCE@" in args else "sink")
    if volume is None:
        return run.finish(1, "", "There is no sound device.")
    if args[0] == "get-volume":
        run.finish(0, f"Volume: {volume.GetMasterVolumeLevelScalar():.2f}" + (" [MUTED]" if volume.GetMute() else ""))
    elif args[0] == "set-volume":
        value = args[-1]
        now = volume.GetMasterVolumeLevelScalar()
        level = float(re.sub(r"[%+-]", "", value)) / (100 if "%" in value else 1)
        level = now + level if value.endswith("+") else now - level if value.endswith("-") else level
        volume.SetMasterVolumeLevelScalar(max(0.0, min(1.0, level)), None)
        run.finish()
    elif args[0] == "set-mute":
        volume.SetMute(int(not volume.GetMute()) if args[-1] == "toggle" else int(args[-1]), None)
        run.finish()
    else:
        run.finish(1)


def p_pactl(args, run):
    as_json = "--format=json" in args
    args = [a for a in args if not a.startswith("--")]
    what = args[0]
    if what == "subscribe":
        return subscribe(run)
    if what in ("info", "get-default-source", "get-default-sink"):
        names = {}
        for kind in ("sink", "source"):
            d = win._default(kind)
            names[kind] = win._name_of(d.id) if d is not None else ""
        if what == "info":
            return run.finish(0, json.dumps({"default_sink_name": names["sink"], "default_source_name": names["source"]}))
        return run.finish(0 if names[what[12:]] else 1, names[what[12:]])
    if what == "list":
        kind = args[-1]
        if not as_json:
            lines = {"sources": lambda: [f"{d['index']}\t{d['name']}\tWASAPI\tfloat32le 2ch 48000Hz\tIDLE" for d in win.devices("source")],
                     "source-outputs": lambda: [f"{i}\t0\t{i}\tWASAPI\tfloat32le 2ch 48000Hz" for i, _ in enumerate(win.microphone_in_use())]}
            return run.finish(0, "\n".join(lines.get(kind, list)()))
        answer = {"sinks": lambda: win.devices("sink"), "sources": lambda: win.devices("source"), "sink-inputs": win.streams, "cards": list}[kind]()
        return run.finish(0, json.dumps(answer))
    found = re.match(r"set-default-(sink|source)$", what)
    if found:
        return run.finish(0 if win.set_default_device(found[1], args[1]) else 1)
    if what == "set-sink-input-volume":
        win.set_stream(int(args[1]), percent=int(args[2].rstrip("%")))
        return run.finish()
    if what == "set-sink-input-mute":
        win.set_stream(int(args[1]), mute=args[2] == "1")
        return run.finish()
    found = re.match(r"set-(sink|source)-(volume|mute)$", what)
    if found:
        device = win.device_named(found[1], args[1]) if not args[1].startswith("@") else win._default(found[1])
        if device is None:
            return run.finish(1)
        if found[2] == "volume":
            device.EndpointVolume.SetMasterVolumeLevelScalar(max(0.0, min(1.0, int(args[2].rstrip("%")) / 100)), None)
        else:
            device.EndpointVolume.SetMute(int(args[2]), None)
        return run.finish()
    raise Missing("pactl " + what)


def subscribe(run):
    """Windows says it through callbacks per device; looking four times a second costs less than keeping those right."""
    before = None
    while not run.stopped:
        try:
            sink, source = win._default("sink"), win._default("source")
            now = (sink.id if sink is not None else "", source.id if source is not None else "",
                   (round(sink.EndpointVolume.GetMasterVolumeLevelScalar(), 2), sink.EndpointVolume.GetMute()) if sink is not None else None,
                   tuple(sorted(win.microphone_in_use())))
        except Exception:
            now = before
        if before is not None and now != before:
            if now[0] != before[0] or now[1] != before[1]:
                run.line("Event 'change' on server #0")
            if now[2] != before[2]:
                run.line("Event 'change' on sink #0")
            if now[3] != before[3]:
                run.line("Event 'change' on source-output #0")
        before = now
        time.sleep(0.25)


def p_brightnessctl(args, run):
    plain = [a for a in args if not a.startswith("-")]
    if plain[:1] == ["set"]:
        return run.finish(0 if win.set_panel_brightness(int(plain[1].rstrip("%"))) else 1)
    level = win.panel_brightness()
    if level is None:
        return run.finish(1, "", "No backlight.")
    run.finish(0, f"panel,backlight,{level},{level}%,100")


def p_ddcutil(args, run):
    if "detect" in args:
        names = [s["name"] for s in native.screens_now if s["name"] != "eDP-1"]
        out = []
        for i, (number, name, _now, _high) in enumerate(win.cable_brightness()):
            out.append(f"Display {number}\n   I2C bus: /dev/i2c-{number}\n   DRM connector: card0-{names[min(i, len(names) - 1)] if names else 'DP-1'}\n   Monitor: X:{name.replace(':', ' ')}:0")
        return run.finish(0, "\n\n".join(out))
    bus = int(args[args.index("--bus") + 1])
    if "getvcp" in args:
        found = next((r for r in win.cable_brightness() if r[0] == bus), None)
        return run.finish(0, f"VCP 10 C {found[2]} {found[3]}") if found else run.finish(1, "VCP 10 ERR")
    raise Missing("ddcutil")


def s_ddc_set(args, run, _):
    ok = [win.set_cable_brightness(int(a.split(":")[0]), int(a.split(":")[1])) for a in args]
    run.finish(0 if all(ok) else 1)


SCRIPTS.insert(0, ("ddcutil --bus", s_ddc_set))


def p_udevadm(_args, run):
    while not run.stopped:
        time.sleep(0.5)


def p_play(args, run):
    volume = next((float(a.split("=")[1]) for a in args if a.startswith("--volume")), 1.0)
    path = to_system(args[-1])
    seconds = native.on_main(lambda: native.play(path, volume, id(run)))
    run.on_stop.append(lambda: native.on_main(lambda: native.play_stop(id(run)), wait=False))
    del seconds
    while not run.stopped and native.is_playing(id(run)):
        time.sleep(0.05)
    run.finish()


def p_notify(args, run):
    fields = {"app": "DynoShell", "urgency": 1, "actions": []}
    words = []
    for a in args:
        if a.startswith("--app-name="):
            fields["app"] = a.split("=", 1)[1]
        elif a.startswith("--urgency="):
            fields["urgency"] = {"low": 0, "normal": 1, "critical": 2}.get(a.split("=", 1)[1], 1)
        elif a.startswith(("--action=",)):
            key, _, label = a.split("=", 1)[1].partition("=")
            fields["actions"].append({"identifier": key, "text": label or key})
        elif a != "--" and not a.startswith("--"):
            words.append(a)
    number = native.notify(words[0] if words else "", words[1] if len(words) > 1 else "", fields["app"], fields["urgency"], fields["actions"])
    if "--wait" not in args and not fields["actions"]:
        return run.finish(0, f"{number}\n")
    while not run.stopped:
        chosen = native.answered.pop(number, None)
        if chosen is not None:
            return run.finish(0, chosen + "\n")
        time.sleep(0.2)


def p_systemctl(args, run):
    verb = next((a for a in args if not a.startswith("-")), "")
    if verb in ("suspend", "poweroff", "reboot"):
        return run.finish(0 if win.power(verb) else 1, "", "Windows refused.")
    if verb == "is-active":
        return run.finish(0, "active\n" * (len(args) - 1 - args.count("--user")))
    raise Missing("systemctl")


def p_python(args, run):
    """The one script the shell starts with it: scripts/dynoshell-update."""
    if not args or not args[0].endswith("dynoshell-update"):
        raise Missing("python3")
    state = updater.handle(args[1:], lambda text: native.news("updateProgress", text), win.metered, lambda: win.internet() == 4)
    run.finish(0, json.dumps(state) + "\n")
    native.on_main(lambda: native.update_news(args[1:], state), wait=False)


def p_inhibit(_args, run):
    win.keep_awake(True)
    while not run.stopped:
        time.sleep(0.2)
    win.keep_awake(False)


def p_cliphist(args, run):
    if args[0] == "list":
        return run.finish(0, native.clipboard.listing())
    if args[0] == "wipe":
        native.clipboard.wipe()
        return run.finish()
    raise Missing("cliphist")


def p_wlpaste(_args, run):
    """The watcher: the clipboard itself tells native.py; this only lasts as long as recording is wanted."""
    native.clipboard.recording += 1
    try:
        while not run.stopped:
            time.sleep(0.3)
    finally:
        native.clipboard.recording -= 1


def p_getent(args, run):
    run.finish(0, f"{args[-1]}:x:1000:1000:{win.full_name()}:/:/\n")


def p_true(_args, run):
    run.finish()


def p_lock(_args, run):
    win.lock()
    run.finish()


def p_logout(_args, run):
    win.power("logout")
    run.finish()


def p_timedatectl(args, run):
    if args[0] != "show":
        raise Missing("timedatectl")
    try:
        from tzlocal import get_localzone_name
        zone = get_localzone_name()
    except Exception:
        zone = "UTC"
    run.finish(0, f"Timezone={zone}\nLocalRTC=no\nCanNTP=no\nNTP=no\nNTPSynchronized=yes\n")


PROGRAMS = {
    "cat": p_cat, "find": p_find, "hyprctl": p_hyprctl, "hyprsunset": p_hyprsunset, "pgrep": p_pgrep, "wpctl": p_wpctl, "pactl": p_pactl,
    "brightnessctl": p_brightnessctl, "ddcutil": p_ddcutil, "udevadm": p_udevadm, "pw-play": p_play, "notify-send": p_notify, "systemctl": p_systemctl,
    "systemd-inhibit": p_inhibit, "cliphist": p_cliphist, "wl-paste": p_wlpaste, "getent": p_getent, "mkdir": p_true, "hyprlock": p_lock,
    "hyprshutdown": p_logout, "loginctl": p_lock, "timedatectl": p_timedatectl, "ps": p_true, "python3": p_python,
}


# Spotlight's command mode: PowerShell, as the person typed it there.
def run_typed(text, run):
    process = subprocess.Popen(["powershell.exe", "-NoProfile", "-Command", text] if IS_WINDOWS else ["sh", "-c", text], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, encoding="utf-8", errors="replace", creationflags=win.NO_WINDOW, cwd=paths.HOME)
    run.on_stop.append(process.kill)
    out = process.communicate()[0]
    run.finish(process.returncode, out)
