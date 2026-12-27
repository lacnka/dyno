"""New versions of DynoShell.exe, from this project's releases on GitHub. Two halves, and no Qt in either:

* `handle` answers the shell (components/services/UpdateManager.qml) as scripts/dynoshell-update does on Linux: look, download, install, go back.
* `install` runs in a DynoShell.exe of its own, which is the new one: that it runs at all is the first test. Only then it asks the old one to
  close, puts itself in its place and starts it. If that one does not come up, the old one comes back."""
from __future__ import annotations

import ctypes
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

from . import paths

FROZEN = getattr(sys, "frozen", False)
PROGRAM = Path(sys.executable)
SHELL = Path(sys._MEIPASS) / "shell" if FROZEN else Path(__file__).resolve().parents[1] / "build" / "shell"
FOLDER = paths.STATE / "updates"
SOURCE = "https://github.com/lacnka/dyno/releases/latest/download/"
# For the tests, which bring a server of their own on this computer.
if re.fullmatch(r"http://127\.0\.0\.1:\d+/", os.environ.get("DYNO_UPDATE_SOURCE", "")):
    SOURCE = os.environ["DYNO_UPDATE_SOURCE"]
MOST_BYTES = 400 * 1024 * 1024
STARTS_WITHIN = 180  # seconds; the first start unpacks and is looked at by Defender
EMPTY = {"checkedAt": 0, "available": None, "prepared": None, "installAtLogin": False, "problem": "", "result": "", "history": [], "pending": False,
         "declined": "", "told": ""}
BUSY = threading.Lock()


class Problem(Exception):
    """Something to tell the person, in words for them."""


class Offline(Problem):
    pass


def number(version) -> tuple:
    """1.1 < 1.1.1 < 1.2 < 1.10"""
    parts = [int(p) for p in re.findall(r"\d+", str(version))[:4]]
    return tuple(parts + [0] * (4 - len(parts)))


def installed() -> str:
    try:
        return (SHELL / "VERSION").read_text(encoding="utf-8").strip()
    except OSError:
        return "unknown"


def patiently(act, seconds=5.0):
    """Windows refuses while another program, such as a virus scanner, has the file open."""
    until = time.monotonic() + seconds
    while True:
        try:
            return act()
        except PermissionError:
            if time.monotonic() > until:
                raise
            time.sleep(0.2)


# =================================
# WHAT IS KNOWN
# =================================

def load() -> dict:
    state = dict(EMPTY)
    try:
        kept = json.loads(patiently(lambda: (FOLDER / "state.json").read_text(encoding="utf-8")))
        state.update({k: kept[k] for k in EMPTY if k in kept})
    except (OSError, ValueError, TypeError):
        pass
    return state


def save(state):
    FOLDER.mkdir(parents=True, exist_ok=True)
    part = FOLDER / f"state.{os.getpid()}.part"
    part.write_text(json.dumps(state, ensure_ascii=False, indent=1), encoding="utf-8")
    patiently(lambda: os.replace(part, FOLDER / "state.json"))


def tidy(state):
    """What is no longer good for anything goes: old downloads, and an offer of the version that is here now."""
    here = installed()
    if state["available"] and number(state["available"]["version"]) <= number(here):
        state["available"] = None
    ready = state["prepared"]
    if ready and (not state["available"] or ready["version"] != state["available"]["version"] or not (FOLDER / ready["file"]).is_file()):
        state["prepared"] = None
    if not state["prepared"]:
        state["installAtLogin"] = False
    state["history"] = [h for h in state["history"] if (FOLDER / h["file"]).is_file()][:1]
    needed = {one["file"] for one in state["history"] + [state["prepared"]] if one}
    for file in FOLDER.glob("*.exe*"):
        if file.name not in needed:
            try:
                file.unlink()
            except OSError:
                pass  # it still runs; the next time


def fingerprint(path) -> str:
    with open(path, "rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


# =================================
# FROM GITHUB
# =================================

def fetch(name, to=None, size=0, say=lambda text: None):
    """Answers the bytes, or puts them into the file `to`."""
    most = MOST_BYTES if to else 2 ** 20
    try:
        request = urllib.request.Request(SOURCE + name, headers={"User-Agent": "DynoShell", "Cache-Control": "no-cache"})
        with urllib.request.urlopen(request, timeout=30) as answer:
            if SOURCE.startswith("https:") and not answer.url.startswith("https:"):
                raise Problem("GitHub sent DynoShell to an address that is not safe.")
            if not to:
                return answer.read(most)
            with open(to, "wb") as file:
                got = 0
                while block := answer.read(2 ** 18):
                    got += len(block)
                    if got > most:
                        raise Problem("The download is much larger than it should be.")
                    file.write(block)
                    say(got * 100 // size if size else 0)
            return b""
    except urllib.error.HTTPError as error:
        raise Offline(f"GitHub answered with an error ({error.code}). Try again in a few minutes.") from error
    except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
        # Python only knows the certificates this Windows has met before; the curl of Windows gets the missing one.
        curl = Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32" / "curl.exe"
        if not SOURCE.startswith("https:") or not curl.is_file():
            raise Offline("GitHub could not be reached. Is this computer online?") from error
    out = subprocess.run([str(curl), "--silent", "--fail", "--location", "--proto", "=https", "--proto-redir", "=https", "--connect-timeout", "20", "--max-time", "1800",
                          "--max-filesize", str(most), "--output", str(to) if to else "-", SOURCE + name], capture_output=True, creationflags=0x08000000)
    if out.returncode:
        raise Offline("GitHub could not be reached. Is this computer online?")
    return out.stdout


def read_offer() -> dict:
    try:
        offer = json.loads(fetch("update.json"))
        good = (re.fullmatch(r"\d+(\.\d+){1,3}", offer["version"]) and re.fullmatch(r"[0-9a-f]{64}", offer["sha256"])
                and 0 < int(offer["size"]) <= MOST_BYTES and isinstance(offer["versions"], list))
    except (ValueError, KeyError, TypeError) as error:
        raise Problem("The list of versions on GitHub could not be read.") from error
    if not good:
        raise Problem("The list of versions on GitHub could not be read.")
    return offer


def notes_since(offer, here) -> str:
    """Also of the versions in between that were skipped."""
    news = [v for v in offer["versions"] if isinstance(v, dict) and number(here) < number(v.get("version")) <= number(offer["version"])]
    lines = []
    for one in news:
        if len(news) > 1:
            lines.append(f"Version {one['version']}:")
        lines += str(one.get("notes", "")).splitlines()
    return "\n".join(lines)


def check(state, say):
    for again in (True, False):
        offer = read_offer()
        state["checkedAt"], state["problem"], state["result"] = int(time.time()), "", "up-to-date"
        here = installed()
        if number(offer["version"]) <= number(here):
            state["available"] = None
            return
        version = offer["version"]
        state["available"] = {"version": version, "commit": "", "channel": "stable", "notes": notes_since(offer, here), "date": str(offer.get("date", ""))}
        state["result"] = "available"
        file = FOLDER / f"DynoShell-{version}.exe"
        FOLDER.mkdir(parents=True, exist_ok=True)
        if not (file.is_file() and fingerprint(file) == offer["sha256"]):
            if shutil.disk_usage(FOLDER).free < offer["size"] * 3:
                raise Problem(f"DynoShell {version} needs {offer['size'] * 3 // 10 ** 6} MB of free space on this disk.")
            part = file.with_name(file.name + ".part")
            say(f"Downloading DynoShell {version}…")
            fetch("DynoShell.exe", part, offer["size"], lambda percent: say(f"Downloading DynoShell {version}: {min(percent, 100)} %"))
            if fingerprint(part) != offer["sha256"]:
                part.unlink(missing_ok=True)
                if again:  # a newer one may have been put there in between
                    continue
                raise Problem("The download is not what the release says it is, so it was thrown away. Try again in a few minutes.")
            patiently(lambda: os.replace(part, file))
        state["prepared"] = {"version": version, "commit": "", "file": file.name, "sha256": offer["sha256"], "selfTest": "The download is complete and unchanged"}
        return


# =================================
# INSTALL, THE FIRST HALF: IN THE SHELL THAT RUNS
# =================================

def start(command, **more):
    """A program that outlives this one and shares nothing with it (this one is unpacked to a folder that goes when it ends)."""
    base = str(getattr(sys, "_MEIPASS", "")).lower()
    env = {k: v for k, v in os.environ.items() if not k.startswith(("_PYI", "_MEI")) and k not in ("QT_PLUGIN_PATH", "QML_IMPORT_PATH", "QML2_IMPORT_PATH")}
    if base:
        env["PATH"] = os.pathsep.join(p for p in env.get("PATH", "").split(os.pathsep) if not p.lower().startswith(base))
    env["PYINSTALLER_RESET_ENVIRONMENT"] = "1"
    kernel = ctypes.windll.kernel32
    kernel.SetDllDirectoryW(None)
    try:
        for flags in (0x01000200, 0x200):  # CREATE_BREAKAWAY_FROM_JOB, where that is allowed; CREATE_NEW_PROCESS_GROUP
            try:
                return subprocess.Popen([str(c) for c in command], env=env, creationflags=flags, close_fds=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                        stderr=subprocess.DEVNULL, **more)
            except PermissionError:
                if flags == 0x200:
                    raise
    finally:
        if base:
            kernel.SetDllDirectoryW(str(sys._MEIPASS))


def writable(folder) -> bool:
    probe = folder / f"dynoshell-{os.getpid()}.tmp"
    try:
        probe.write_bytes(b"")
        probe.unlink()
        return True
    except OSError:
        return False


def replace_with(kind, version, installer, source):
    """Starts the installer. When it gets far enough, it closes this program: coming back from here means that it did not."""
    if not FROZEN:
        raise Problem("This DynoShell runs from its source, so there is no program to replace.")
    if not writable(PROGRAM.parent):
        raise Problem(f"DynoShell may not change the folder it is in ({PROGRAM.parent}). Move DynoShell.exe to a folder of your own, such as Documents, and start it from there.")
    refused = f"Windows did not let DynoShell {version} start, so nothing was changed. Smart App Control or a virus scanner may be in the way."
    try:
        run = start([installer, "--install-update", f"--kind={kind}", f"--version={version}", f"--old={installed()}", f"--source={source}", f"--target={PROGRAM}",
                     f"--pids={os.getpid()},{os.getppid()}"], cwd=FOLDER)
    except OSError as error:
        raise Problem(refused) from error
    print("[update] the installer runs:", run.pid)
    try:
        print("[update] it ended by itself:", run.wait(STARTS_WITHIN))
    except subprocess.TimeoutExpired:
        end_tree(run.pid)
    raise Problem(load()["problem"] or refused)


def apply(state):
    ready = state["prepared"]
    if not ready:
        raise Problem("There is no update to install.")
    file = FOLDER / ready["file"]
    if fingerprint(file) != ready["sha256"]:
        state["prepared"] = None
        raise Problem("The downloaded update was changed or damaged, so it is not installed. Press Check now to get it again.")
    replace_with("update", ready["version"], file, file)


def go_back(state, index):
    if not 1 <= index <= len(state["history"]):
        raise Problem("There is no earlier version.")
    earlier = state["history"][index - 1]
    source = FOLDER / earlier["file"]
    if fingerprint(source) != earlier["sha256"]:
        raise Problem("The earlier version was changed or damaged, so it is not used.")
    # The one that runs now does the work: it is known to run here.
    helper = FOLDER / "DynoShell-helper.exe"
    patiently(lambda: shutil.copyfile(PROGRAM, helper))
    replace_with("rollback", earlier["version"], helper, source)


def handle(args, say=lambda text: None, metered=lambda: False, online=lambda: True) -> dict:
    """The answer to `dynoshell-update <args>`."""
    print("[update] asked:", *args)
    with BUSY:
        state = load()
        try:
            if "--confirm" in args:
                if state["pending"]:
                    state["pending"], state["result"] = False, "started-fine"
            elif "--apply" in args:
                when = args[args.index("--restart") + 1]
                if when == "now":
                    # Not again by itself at the next start if this goes wrong.
                    state["installAtLogin"], state["problem"] = False, ""
                    save(state)
                    apply(state)
                state["installAtLogin"] = when == "login" and state["prepared"] is not None
            elif "--rollback" in args:
                state["problem"] = ""
                save(state)
                go_back(state, int(args[args.index("--rollback") + 1]))
            elif "--channel" in args:
                automatic = "--auto" in args
                if automatic and metered():
                    state["result"] = "skipped-metered"
                else:
                    try:
                        for _ in range(60 if automatic else 0):  # right after signing in, Wi-Fi is not there yet
                            if online():
                                break
                            time.sleep(2)
                        check(state, say)
                    except Offline:
                        if not automatic:
                            raise
                        state["result"] = "offline"
        except Problem as problem:
            state = {**load(), "available": state["available"], "prepared": state["prepared"], "checkedAt": state["checkedAt"], "problem": str(problem)}
        except OSError as error:
            state["problem"] = f"Windows refused: {error.strerror or error}"
        finally:
            say("")
        if not state["pending"]:
            tidy(state)
        save(state)
        print("[update] answer:", state["result"], "|", state["problem"])
        return {**state, "channel": "stable", "current": {"version": installed(), "commit": ""}}


def told(version) -> bool:
    """Whether the person heard of this version already; from now on they have."""
    with BUSY:
        state = load()
        if state["told"] == version:
            return True
        state["told"] = version
        save(state)
        return False


# =================================
# INSTALL, THE SECOND HALF: IN A PROGRAM OF ITS OWN
# =================================

def end_tree(pid):
    import psutil
    try:
        top = psutil.Process(pid)
        for one in top.children(recursive=True) + [top]:
            one.kill()
    except psutil.Error:
        pass


def close_old(pids, target):
    """Asks it to close, as Quit in its menu does. One that does not listen is ended."""
    import psutil
    name = "DynoShell-" + os.environ.get("USERNAME", "me")  # app.NAME
    try:
        with open(rf"\\.\pipe\{name}", "wb", buffering=0) as pipe:
            pipe.write(b"quit")
            time.sleep(0.5)
    except OSError as error:
        print("no answer from the old one:", error, flush=True)
    old = []
    for pid in pids:
        try:
            one = psutil.Process(pid)
            if os.path.normcase(one.exe()) == os.path.normcase(str(target)):
                old.append(one)
        except psutil.Error:
            pass
    for one in psutil.wait_procs(old, 25)[1]:
        print("ended", one.pid, flush=True)
        one.kill()


def put(source, target):
    """All of it or nothing: the target is the old or the new one at any moment."""
    part = target.with_name(target.name + ".new")
    try:
        shutil.copyfile(source, part)
        patiently(lambda: os.replace(part, target), 40)
    finally:
        part.unlink(missing_ok=True)


def came_up(run) -> bool:
    """The shell says `--confirm` once it has been there for a few seconds."""
    until = time.monotonic() + int(os.environ.get("DYNO_UPDATE_WAIT", STARTS_WITHIN))
    while time.monotonic() < until:
        if not load()["pending"]:
            return True
        if run.poll() is not None:
            return not load()["pending"]
        time.sleep(0.5)
    return False


def install(argv) -> int:
    option = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
    FOLDER.mkdir(parents=True, exist_ok=True)
    sys.stdout = sys.stderr = open(FOLDER / "install.log", "w", encoding="utf-8", errors="replace", buffering=1)
    print(time.strftime("%F %T"), option, flush=True)
    target, source, version, old = Path(option["target"]), Path(option["source"]), option["version"], option["old"]
    backup = FOLDER / f"DynoShell-{old}-before.exe"
    closed = False

    def failed(why):
        state = load()
        state.update(pending=False, problem=why, prepared=None, installAtLogin=False, declined=version if closed else state["declined"])
        if closed:
            state["history"] = []
        save(state)
        print("problem:", why, flush=True)
        return 1

    try:
        # Everything that can go wrong with the old one still there.
        if backup == source:
            backup = FOLDER / f"DynoShell-{old}-left.exe"
        patiently(lambda: shutil.copyfile(target, backup))
        kept = {"version": old, "commit": "", "file": backup.name, "sha256": fingerprint(backup), "leftAt": int(time.time()), "reason": option["kind"]}
        settings = paths.CONFIG / "dynoshell" / "settings.json"
        if settings.is_file():
            shutil.copy2(settings, FOLDER / f"settings-of-{old}.json")
        trial = target.with_name(target.name + ".new")
        shutil.copyfile(source, trial)
        if fingerprint(trial) != fingerprint(source):
            raise OSError("the copy is not the same")
        close_old([int(p) for p in option["pids"].split(",")], target)
        closed = True
        put(source, target)
        state = load()
        state.update(pending=True, problem="", prepared=None, available=None, installAtLogin=False, history=[kept],
                     declined=old if option["kind"] == "rollback" else "", told=old if option["kind"] == "rollback" else state["told"])
        save(state)
        run = start([target], cwd=target.parent)
        if came_up(run):
            print("up", flush=True)
            return 0
        print("it did not come up", flush=True)
        end_tree(run.pid)
        put(backup, target)
    except Exception as error:
        code = failed(f"DynoShell {version} could not be installed: {getattr(error, 'strerror', None) or error}. You still have {old}.")
        target.with_name(target.name + ".new").unlink(missing_ok=True)
        if closed:
            if not target.is_file() or fingerprint(target) != fingerprint(backup):
                put(backup, target)
            start([target], cwd=target.parent)
        return code
    failed(f"DynoShell {version} did not start on this computer, so {old} is back.")
    start([target], cwd=target.parent)
    return 1
