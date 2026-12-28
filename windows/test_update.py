"""Updates a real DynoShell.exe on a real Windows, from a server on this computer. Run after the build.

The "new" versions are the same program with a few bytes behind it, so that their fingerprints differ. What it proves: a click fetches, checks and
installs it, the old one closes, the file is replaced and the new one runs; going back works; a download that is not what the release says is thrown
away; a program that cannot start changes nothing; one that starts but never comes up is taken back."""
import ctypes
import hashlib
import http.server
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

import psutil

HERE = Path(__file__).resolve().parent
BUILT = HERE / "dist" / "DynoShell.exe"
PLACE = Path(tempfile.mkdtemp(prefix="dyno update "))  # with a space, as in many real paths
PROGRAM, SERVED = PLACE / "DynoShell.exe", PLACE / "served"
STATE = Path(os.environ["LOCALAPPDATA"]) / "DynoShell"
UPDATES = STATE / "updates"
failed = 0


def check(name, good, more=""):
    global failed
    failed += not good
    print("CHECK", "ok  " if good else "FAIL", name, f"({more})" if more != "" else "", flush=True)
    if not good:
        raise SystemExit(1)  # the next ones build on it
    return good


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def wait(what, seconds):
    until = time.time() + seconds
    while time.time() < until:
        try:
            if what():
                return True
        except (OSError, ValueError, KeyError, TypeError, psutil.Error):  # nothing there yet
            pass
        time.sleep(0.5)
    return False


def state():
    return json.loads((UPDATES / "state.json").read_text(encoding="utf-8"))


def running():
    """The programs at that place, without the helper of an update."""
    found = []
    for p in psutil.process_iter(["exe"]):
        if p.info["exe"] and os.path.normcase(os.path.realpath(p.info["exe"])) == os.path.normcase(os.path.realpath(PROGRAM)):
            found.append(p.pid)
    return sorted(found)


def only_one():
    """Two processes: the program and the one that unpacked it. The unpacker of a copy that went again needs a moment to clean up; a second
    DynoShell would stay."""
    return wait(lambda: len(running()) == 2, 45) and not wait(lambda: len(running()) != 2, 3)


def tell(words):
    def act():
        with open(rf"\\.\pipe\DynoShell-{os.environ['USERNAME']}", "wb", buffering=0) as pipe:
            pipe.write(words.encode())
            time.sleep(0.3)
        return True
    return wait(act, 60)


def offer(version, tail, honest=True):
    data = BUILT.read_bytes() + tail
    SERVED.mkdir(exist_ok=True)
    (SERVED / "DynoShell.exe").write_bytes(data)
    sha = hashlib.sha256(data if honest else data + b"!").hexdigest()
    (SERVED / "update.json").write_text(json.dumps({"version": version, "date": "2030-01-01", "size": len(data), "sha256": sha,
                                                    "versions": [{"version": version, "date": "2030-01-01", "notes": "- Something new\n- Something fixed"}]}))
    return sha


class Server(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a):
        super().__init__(*a, directory=str(SERVED))

    def log_message(self, *a):
        pass


def launch(**more):
    env = {**os.environ, "DYNO_UPDATE_SOURCE": f"http://127.0.0.1:{server.server_address[1]}/", "DYNO_TRACE": "1", **more}
    subprocess.Popen([str(PROGRAM)], env=env, cwd=PLACE)


def stop():
    if running():
        tell("quit")
    wait(lambda: not running(), 20)


def logs(name):
    for file in (UPDATES / "install.log", STATE / "log.txt"):
        if file.exists():
            print(f"--- {name}: {file.name}\n" + "\n".join([x[:300] for x in file.read_text(encoding="utf-8", errors="replace").splitlines() if not x.startswith(("RUN", "MISSING"))][-60:]), flush=True)


for old in (STATE, Path(os.environ["APPDATA"]) / "dynoshell"):
    shutil.rmtree(old, ignore_errors=True)
SERVED.mkdir()
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Server)
threading.Thread(target=server.serve_forever, daemon=True).start()
shutil.copyfile(BUILT, PROGRAM)
old_sha = digest(PROGRAM)

try:
    # By itself: found at the start, fetched, and then it waits.
    new_sha = offer("90.1", b"\nnew")
    for _ in range(3):  # an impatient double-click
        launch()
        time.sleep(0.4)
    check("it finds and fetches the update after it starts", wait(lambda: state()["prepared"]["version"] == "90.1", 90))
    time.sleep(3)
    check("started three times at once, it is there once", only_one(), running())
    first = running()
    launch()
    time.sleep(12)
    check("and still once when it is started again", only_one() and running() == first, f"{first} then {running()}")
    check("and installs nothing by itself", digest(PROGRAM) == old_sha and state()["told"] == "90.1", state()["told"])

    before, begin = running(), time.time()
    tell("updates install")
    good = wait(lambda: digest(PROGRAM) == new_sha and not state()["pending"] and state()["history"] and running(), 150)
    check("Update now puts the new one in its place", good, f"{time.time() - begin:.0f} s")
    check("the new one runs and the old one is gone", running() and not set(before) & set(running()), f"{before} then {running()}")
    check("nothing is left beside it", sorted(p.name for p in PLACE.iterdir()) == ["DynoShell.exe", "served"], [p.name for p in PLACE.iterdir()])
    wait(lambda: not any(p.info["exe"] and Path(p.info["exe"]).parent == UPDATES for p in psutil.process_iter(["exe"])), 20)
    check("the installer has ended", not any(p.info["exe"] and Path(p.info["exe"]).parent == UPDATES for p in psutil.process_iter(["exe"])))
    logs("update")
    log = (STATE / "log.txt").read_text(encoding="utf-8", errors="replace")
    check("the new one has no errors", "Traceback" not in log and "E|" not in log)

    time.sleep(3)
    tell("updates back")
    check("going back brings the one from before", wait(lambda: digest(PROGRAM) == old_sha and not state()["pending"] and running(), 150), state()["problem"])
    time.sleep(3)
    tell("updates back")
    check("and forward again", wait(lambda: digest(PROGRAM) == new_sha and not state()["pending"] and running(), 150), state()["problem"])

    # A download that is not what the release says.
    offer("90.2", b"\nother", honest=False)
    tell("updates check")
    check("a wrong download is thrown away", wait(lambda: "thrown away" in state()["problem"], 60) and not list(UPDATES.glob("*90.2*")), state()["problem"])

    # A program that does not start at all: a text file.
    data = b"this is no program " * 200
    (SERVED / "DynoShell.exe").write_bytes(data)
    (SERVED / "update.json").write_text(json.dumps({"version": "90.3", "date": "", "size": len(data), "sha256": hashlib.sha256(data).hexdigest(), "versions": []}))
    tell("updates check")
    wait(lambda: state()["prepared"]["version"] == "90.3", 60)
    before = running()
    tell("updates install")
    check("one that cannot start changes nothing", wait(lambda: "did not let" in state()["problem"], 60) and digest(PROGRAM) == new_sha and running() == before, state()["problem"])
    stop()

    # One that starts but does not say that it is there: here because it gets far too little time for that.
    third = offer("90.4", b"\nthird")
    launch(DYNO_UPDATE_WAIT="3")
    tell("updates check")
    wait(lambda: state()["prepared"]["version"] == "90.4", 60)
    tell("updates install")
    seen = wait(lambda: digest(PROGRAM) == third, 90)
    check("one that never comes up is taken back", seen and wait(lambda: "did not start" in state()["problem"] and digest(PROGRAM) == new_sha and running(), 120), state()["problem"])
    logs("taken back")
finally:
    logs("end")
    try:
        print("state:", state(), [p.name for p in UPDATES.iterdir()], [(p.info["pid"], p.info["exe"]) for p in psutil.process_iter(["pid", "exe"]) if "DynoShell" in (p.info["exe"] or "")], flush=True)
    except OSError as error:
        print(error)
    stop()
    server.shutdown()
    shutil.rmtree(PLACE, ignore_errors=True)
sys.exit(1 if failed else 0)
