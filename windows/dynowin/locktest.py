"""Locks Windows for real and opens it again, twice, and then looks whether DynoShell still works. usage: --test --lock --out=<folder>
Only for a machine nobody sits at: a task of the system connects the session again, which opens it without a password."""
import ctypes
import faulthandler
import subprocess
import sys
import threading
import time

from . import win
from .handtest import NO_WINDOW, click, key, under


def system(command):
    """As the system itself, which may connect a session."""
    run = lambda *a: subprocess.run(["schtasks", *a], capture_output=True, text=True, creationflags=NO_WINDOW)
    made = run("/create", "/f", "/tn", "dyno-unlock", "/sc", "once", "/st", "00:00", "/ru", "SYSTEM", "/rl", "HIGHEST", "/tr", f'cmd /c "{command} > C:\\Windows\\Temp\\dyno-unlock.txt 2>&1"')
    print("[locktest]", command, "|", (made.stdout + made.stderr).strip().replace("\n", " ")[:160], "|", run("/run", "/tn", "dyno-unlock").returncode)


def steps(runner):
    native, panel, lock, check = runner.native, runner.root, runner.native.lock, runner.check
    win.lock, win.session_locked = runner.real
    ratio = panel.screen().devicePixelRatio()
    own = next(p["hwnd"] for p in native.panels if p["window"] is panel)
    popup = lambda: panel.property("activePopup")
    g = panel.geometry()
    beat = {"at": time.monotonic(), "worst": 0.0, "frames": 0}

    from PySide6.QtCore import Qt, QTimer
    pulse = QTimer(runner.app, interval=30)

    def alive():
        now = time.monotonic()
        beat["worst"] = max(beat["worst"], now - beat["at"])
        beat["at"] = now
    pulse.timeout.connect(alive)
    pulse.start()
    panel.frameSwapped.connect(lambda: beat.__setitem__("frames", beat["frames"] + 1), Qt.DirectConnection)

    def look():
        told = 0
        while True:
            time.sleep(0.5)
            if time.monotonic() - beat["at"] > 3 and told < 3:
                told += 1
                print("[locktest] the program does not answer:")
                faulthandler.dump_traceback(sys.stdout.file)
    threading.Thread(target=look, daemon=True).start()

    def front():
        hwnd = ctypes.windll.user32.GetForegroundWindow()
        name = ctypes.create_unicode_buffer(256)
        ctypes.windll.user32.GetClassNameW(hwnd, name, 256)
        return f"{hwnd or 0:#x} {name.value!r} {win.program_of(hwnd) if hwnd else ''}"

    def works(when):
        row = [x for x in range(0, g.width(), 4) if panel.takes(x, 26)]
        island = ((g.x() + g.width() // 2) * ratio, (g.y() + 26) * ratio)
        beside = ((g.x() + 20) * ratio, (g.y() + 400) * ratio)
        frames = beat["frames"]
        for by in (0, 3, 6, 3):  # it opens when the mouse moves on it
            ctypes.windll.user32.SetCursorPos(int(island[0]) + by, int(island[1]))
            yield 400
        wide = [x for x in range(0, g.width(), 4) if panel.takes(x, 26)]
        island = (island[0] + 130 * ratio, island[1])  # the last button, the Control Centre
        yield from click(*island)
        yield 1500
        runner.picture("opened-" + when)
        state = next((p["above"], p["through"]) for p in native.panels if p["window"] is panel)
        check(f"{when}: a click on the Island opens it", popup() != "" and under(*island) == own,
              f"popup {popup()!r}, frames {beat['frames'] - frames}, wide {len(row) * 4} then {len(wide) * 4}, fullscreen {native.fullscreen}, locked {native.locked}, above and through {state}, front {front()}")
        yield from click(*beside)
        yield 1200
        check(f"{when}: a click elsewhere closes it", popup() == "", popup())
        key(0x12, 0x20)
        yield 1300
        check(f"{when}: Alt+Space opens the search", popup() == "spotlight", popup())
        native.ask("island", "close")
        yield 1200
        check(f"{when}: the Island still draws", beat["frames"] - frames > 60, beat["frames"] - frames)
        check(f"{when}: it never stood still", beat["worst"] < 1.5, f"{beat['worst']:.1f} s")
        beat["worst"] = 0.0

    session = ctypes.c_ulong()
    ctypes.windll.kernel32.ProcessIdToSessionId(ctypes.windll.kernel32.GetCurrentProcessId(), ctypes.byref(session))
    native.ask("island", "close")
    yield 1200
    yield from works("before")
    lock.setPasscode("", "blue42")
    for when, start in (("after Win+L", lambda: win.lock()), ("after Lock in DynoShell", lambda: native.ask("lock", "lock"))):
        start()
        yield 5000
        print("[locktest]", when, "locked", win.session_locked(), "covers", len(lock.covers), "front", front(), "fullscreen", native.fullscreen)
        check(f"{when}: Windows is locked and the second lock screen is up", win.session_locked() and lock.covers)
        for command in (f"tscon {session.value} /dest:console", f"tsdiscon {session.value} & tscon {session.value} /dest:console"):
            system(command)
            for _ in range(16):
                yield 500
                if win.session_locked() is False:
                    break
            if win.session_locked() is False:
                break
        yield 1500
        print("[locktest] unlocked", win.session_locked() is False, "front", front(), "fullscreen", native.fullscreen, "worst", round(beat["worst"], 1))
        if not check(f"{when}: Windows is open again", win.session_locked() is False):
            return
        runner.picture("back-" + when)
        ours = next(iter(lock.covers.values()), 0)
        check(f"{when}: the lock screen has the keyboard", ours and win.foreground() == ours, front())
        for letter in "BLUE42":
            key(ord(letter))
            yield 60
        key(0x0D)
        yield 2500
        check(f"{when}: the passcode opens it", not lock.covers and not native.locked, len(lock.covers))
        yield from works(when)
