"""Uses DynoShell on a real Windows the way a person does: with the mouse and the keyboard of the system."""
import ctypes
import subprocess
import sys
import winreg
from ctypes import wintypes
from pathlib import Path

from . import paths, win

user32 = ctypes.windll.user32
NO_WINDOW = 0x08000000


def key(*codes):
    for code in codes:
        user32.keybd_event(code, 0, 0, 0)
    for code in reversed(codes):
        user32.keybd_event(code, 0, 2, 0)


def click(x, y):
    user32.SetCursorPos(int(x), int(y))
    yield 250  # as slow as a hand
    user32.mouse_event(2, 0, 0, 0, 0)
    yield 60
    user32.mouse_event(4, 0, 0, 0, 0)


def under(x, y):
    user32.WindowFromPoint.argtypes = [wintypes.POINT]
    return user32.GetAncestor(user32.WindowFromPoint(wintypes.POINT(int(x), int(y))), 2)


def taskbar_hides(on):
    data = win.APPBARDATA(cbSize=ctypes.sizeof(win.APPBARDATA), hWnd=user32.FindWindowW("Shell_TrayWnd", None), lParam=1 if on else 0)
    ctypes.windll.shell32.SHAppBarMessage(10, ctypes.byref(data))  # ABM_SETSTATE


def steps(runner):
    """Yields how long to wait; calls runner.check(name, good, more)."""
    native, panel = runner.native, runner.root
    check = runner.check
    ratio = panel.screen().devicePixelRatio()
    own = next(p["hwnd"] for p in native.panels if p["window"] is panel)
    popup = lambda: panel.property("activePopup")
    apps = lambda name: [w for w in win.windows() if name in w["app"].lower()]
    native.ask("island", "close")
    yield 1200

    g = panel.geometry()
    row = [x for x in range(0, g.width(), 4) if panel.takes(x, 26)]
    check("the Island takes the mouse only where it is", 0 < len(row) * 4 < 500, f"{len(row) * 4} of {g.width()} px")
    island = ((g.x() + row[-3]) * ratio, (g.y() + 26) * ratio)
    beside = ((g.x() + 20) * ratio, (g.y() + 300) * ratio)
    user32.SetCursorPos(int(beside[0]), int(beside[1]))
    yield 300
    check("a click beside the Island goes to the app below", under(*beside) != own, hex(under(*beside)))
    # Only the Island at rest: the pills beside it come with the pointer and go again.
    def everything(item):
        yield item
        for child in item.childItems():
            yield from everything(child)
    shell = next(i for i in everything(panel.contentItem()) if i.property("pillsTucked") is not None)
    beside_it = lambda: bool(shell.property("windowPillShown"))
    yield 3000
    rest = [beside_it()]
    for by in (0, 3, 6):
        user32.SetCursorPos(int((g.x() + g.width() // 2) * ratio) + by, int(island[1]))
        yield 400
    rest.append(beside_it())
    runner.picture("pills")
    user32.SetCursorPos(int(beside[0]), int(beside[1]))
    yield 1200
    rest.append(beside_it())
    yield 3000
    rest.append(beside_it())
    runner.picture("rest")
    check("the pills beside the Island come with the pointer and go again", rest == [False, True, True, False], rest)
    user32.SetCursorPos(int(island[0]), int(island[1]))
    yield 800  # it grows under the pointer first
    yield from click(*island)
    yield 1200
    check("a click on the Island opens it", under(*island) == own and (popup() != "" or panel.takes(g.width() // 2, 90)), f"popup {popup()!r}")
    yield from click(*beside)
    yield 1200
    check("a click elsewhere closes it", popup() == "" and not panel.takes(g.width() // 2, 90), f"popup {popup()!r}")

    # The cover of a song, before, during and after the pointer is on the Island.
    from PySide6.QtCore import QBuffer, QIODevice
    from PySide6.QtGui import QColor, QImage
    cover, data = QImage(300, 300, QImage.Format_RGB32), QBuffer()
    cover.fill(QColor(255, 0, 255))
    data.open(QIODevice.WriteOnly)
    cover.save(data, "PNG")

    def cover_pixels():
        whole = native.picture_of(native.screens_now[0]["name"])
        colours = (whole.pixelColor(x, y) for y in range(0, int(80 * ratio), 2) for x in range(0, whole.width(), 2))
        return sum(c.red() > 180 and c.green() < 60 and c.blue() > 180 for c in colours)
    real_news = native.news
    native.news = lambda name, value: name == "media" or real_news(name, value)  # this machine plays nothing
    native.art = bytes(data.data())
    real_news("media", {"app": "Music", "title": "A song", "artist": "Someone", "album": "", "art": "image://dyno/art/test", "playing": True, "canNext": True,
                        "canPrevious": True, "canToggle": True, "length": 0, "position": 0, "at": 0})
    yield 2000
    seen = [cover_pixels()]
    user32.SetCursorPos(int((g.x() + g.width() // 2) * ratio), int(island[1]))
    yield 1500
    seen.append(cover_pixels())
    user32.SetCursorPos(int(beside[0]), int(beside[1]))
    yield 1800
    seen.append(cover_pixels())
    runner.picture("cover")
    check("the cover is on the Island before, during and after hovering", seen[0] > 80 and seen[1] > seen[0] and seen[2] > 80, seen)
    native.news = real_news
    native.news("media", {})
    yield 1200

    key(0x12, 0x20)
    yield 1500
    check("Alt+Space opens the search", popup() != "", popup())
    check("the search has the keyboard", win.foreground() == own, hex(win.foreground()))
    for letter in "NOTEPAD":
        key(ord(letter))
        yield 60
    yield 900
    runner.picture("typed")
    middle = ((g.x() + g.width() // 2) * ratio, (g.y() + 200) * ratio)
    user32.SetCursorPos(int(middle[0]), int(middle[1]))  # the Island only takes the mouse where it points
    yield 300
    check("the search is above the other windows", under(*middle) == own)
    key(0x0D)
    for _ in range(20):
        yield 500
        if apps("notepad"):
            break
    check("typing a name and Enter starts the app", bool(apps("notepad")), [w["app"] for w in win.windows()])
    check("the search closed", popup() == "", popup())
    yield 1500
    if apps("notepad"):
        note = apps("notepad")[0]["hwnd"]
        check("the keyboard is with the app again", win.foreground() == note, hex(win.foreground()))
        for what, good in (("minimise", lambda: user32.IsIconic(note)), ("restore", lambda: not user32.IsIconic(note)), ("maximise", lambda: user32.IsZoomed(note))):
            native.windowAction(hex(note), what)
            yield 900
            check("window: " + what, bool(good()))
        r = wintypes.RECT()
        user32.GetWindowRect(note, ctypes.byref(r))
        check("a maximised window has the whole height", r.top <= 0, r.top)
        user32.SetCursorPos(int(island[0]), int(island[1]))  # it only takes the mouse where the pointer is
        yield 700
        check("the Island floats over it", under(*island) == own and not native.fullscreen, native.fullscreen)
        runner.picture("maximised")
        taskbar_hides(True)
        yield 2500
        native.windowAction(hex(note), "unfullscreen")
        yield 900
        native.windowAction(hex(note), "maximise")
        yield 1500
        runner.picture("hidden-taskbar")
        user32.GetWindowRect(note, ctypes.byref(r))
        high = user32.GetSystemMetrics(1)
        check("also with a taskbar that hides itself", r.bottom >= high and win.foreground() == note and under(*island) == own and not native.fullscreen,
              f"to {r.bottom} of {high}, fullscreen {native.fullscreen}")
        taskbar_hides(False)
        user32.SetCursorPos(int(middle[0]), int(middle[1]))
        yield 1500
        check("the app is above the Settings window", under(*middle) == note)
        native.windowAction(hex(note), "close")
        yield 1200
        check("window: close", not apps("notepad"))

    key(0x5B, 0x12, ord("C"))
    yield 1500
    check("Win+Alt+C opens the Control Centre", popup() != "", popup())
    check("and it has the keyboard", win.foreground() == own, hex(win.foreground()))
    key(0x1B)
    yield 1200
    check("Escape closes it", popup() == "", popup())

    subprocess.Popen([sys.executable, "island", "toggle", "dashboard"] if getattr(sys, "frozen", False) else [sys.executable, ".", "island", "toggle", "dashboard"])
    for _ in range(40):
        yield 500
        if popup():
            break
    check("a second start talks to the first", popup() != "", popup())
    native.ask("island", "close")
    yield 900

    subprocess.run(["powershell", "-NoProfile", "-Command", "Set-Clipboard 'copied by another app'"], creationflags=NO_WINDOW)
    yield 800
    check("the clipboard history has it", "copied by another app" in native.clipboard.listing())

    from .commands import pictures, videos
    count = lambda folder: len(list(folder.glob("*"))) if folder.is_dir() else 0
    shots, films = pictures() / "Screenshots", videos() / "ScreenRecordings"
    before = count(shots)
    native.ask("toggles", "screenshot")
    yield 3500
    check("a screenshot is saved", count(shots) > before, str(shots))
    native.ask("toggles", "recording")
    yield 6000
    native.ask("toggles", "recording")
    yield 3500
    films_now = [(f.name, f.stat().st_size) for f in films.glob("*")] if films.is_dir() else []
    check("a recording is saved", any(size > 5000 for _, size in films_now), f"{films_now} {native.record_problem}")

    if native.desktops_now and win.desktops_work():
        from pyvda import VirtualDesktop
        extra = VirtualDesktop.create()
        yield 1800
        check("a new virtual desktop shows in the Island", len(native.desktops_now) == 2, native.desktops_now)
        native.showDesktop(2)
        yield 1800
        check("the Island goes to desktop 2", native.values["desktop"] == 2, native.values["desktop"])
        yield from click(*island)
        yield 1200
        check("the Island is on every desktop", under(*island) == own)
        native.ask("island", "close")
        native.showDesktop(1)
        yield 1500
        extra.remove()
        yield 1200
    else:
        print("note: no virtual desktops here")

    # The second lock screen, with the real keys. Windows itself is not locked here: nobody could unlock this machine again.
    lock, true_lock, true_state = native.lock, win.lock, win.session_locked
    away, asked = [False], []
    win.lock, win.session_locked = lambda: asked.append(1), lambda: away[0]
    subprocess.Popen(["notepad.exe"])
    for _ in range(20):
        yield 500
        if apps("notepad"):
            break
    yield 1000
    note = apps("notepad")[0]["hwnd"]
    win.take_focus(note)
    yield 500
    lock.setPasscode("", "blue42")
    centre = ((g.x() + g.width() // 2) * ratio, (g.y() + 420) * ratio)
    user32.SetCursorPos(int(centre[0]), int(centre[1]))
    native.ask("lock", "lock")
    yield 3000
    own_lock = next(iter(lock.covers.values()), 0)
    held = lambda: own_lock and win.foreground() == own_lock and under(*centre) == own_lock and under(*island) == own_lock
    runner.picture("locked")
    check("the lock screen is over everything and has the keyboard", held(), f"{own_lock:#x}, foreground {win.foreground():#x}, there {under(*centre):#x}")
    check("Windows was asked to lock too", len(asked) == 1, len(asked))
    check("the keys that leave a window are held back", lock.guard is not None and lock.guard.works)
    for name, codes in (("Alt+Tab", (0x12, 0x09)), ("the Windows key", (0x5B,)), ("Win+D", (0x5B, 0x44)), ("Ctrl+Escape", (0x11, 0x1B)), ("Alt+F4", (0x12, 0x73)), ("Alt+Space", (0x12, 0x20))):
        key(*codes)
        yield 250
        soon = held()
        yield 700
        check(name + " does not leave it", soon and held() and popup() == "" and not user32.IsIconic(note), f"foreground {win.foreground():#x}")
    form = subprocess.Popen(["powershell", "-NoProfile", "-Command", "Add-Type -A System.Windows.Forms; $f=New-Object Windows.Forms.Form; $f.TopMost=$true; $f.WindowState='Maximized';"
                             "$f.Add_Shown({$f.Activate()}); $f.ShowDialog()"], creationflags=NO_WINDOW)
    yield 6000
    check("another window that wants to be on top does not cover it", held(), f"foreground {win.foreground():#x}, there {under(*centre):#x}")
    form.kill()

    def typed(text):
        for letter in text:
            key(ord(letter))
            yield 60
        key(0x0D)
        yield 1800
    yield from typed("WRONG")
    check("a wrong passcode does not open it with the keyboard", held() and lock.wrong == 1, lock.wrong)
    yield from typed("BLUE42")
    user32.SetCursorPos(int(island[0]), int(island[1]))
    yield 700
    check("the right one does with the keyboard", not lock.covers and not native.locked, len(lock.covers))
    check("the app has the keyboard again", win.foreground() == note, f"{win.foreground():#x}")
    check("the Island is back", under(*island) == own)
    user32.SetCursorPos(int(centre[0]), int(centre[1]))
    away[0] = True
    yield 2500
    away[0] = False
    yield 1000
    own_lock = next(iter(lock.covers.values()), 0)
    runner.picture("after-windows")
    check("it is there after Windows unlocks", held(), f"{own_lock:#x}, foreground {win.foreground():#x}")
    yield from typed("BLUE42")
    check("and opens", not lock.covers)
    lock.setPasscode("blue42", "")
    win.lock, win.session_locked = true_lock, true_state
    native.windowAction(hex(note), "close")
    yield 1200

    picture = Path(runner.out).resolve() / "screen-idle.png"
    native.setWallpaper(paths.to_shell(picture), "fill")
    yield 1500
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Control Panel\Desktop") as reg:
        now = winreg.QueryValueEx(reg, "WallPaper")[0]
    check("the wallpaper is set", Path(now).name == picture.name, now)

    for turn in range(5):  # Windows did not put it back every time
        form = subprocess.Popen(["powershell", "-NoProfile", "-Command", "Add-Type -A System.Windows.Forms; $f=New-Object Windows.Forms.Form; $f.FormBorderStyle='None'; $f.WindowState='Maximized';"
                                 "$f.Bounds=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $f.BackColor='DarkBlue'; $f.Add_Shown({$f.Activate()}); $f.ShowDialog()"], creationflags=NO_WINDOW)
        for _ in range(24):
            yield 500
            if native.fullscreen:
                break
        yield 700
        if turn == 0:
            runner.picture("fullscreen")
        check("a game in fullscreen covers the Island", native.fullscreen and under(*island) != own, native.fullscreen)
        form.kill()
        # Its middle: the pills beside it come and go, and move the edges.
        centre = ((g.x() + g.width() // 2) * ratio, island[1])
        waited = 0
        while waited < 6000:
            yield 250
            waited += 250
            user32.SetCursorPos(int(centre[0]), int(centre[1]) + waited // 250 % 2)
            if waited >= 750 and under(*centre) == own:
                break
        if turn == 0 or under(*centre) != own:
            runner.picture("after-fullscreen")
        name = ctypes.create_unicode_buffer(256)
        user32.GetClassNameW(under(*centre), name, 256)
        state = next((p["above"], p["through"]) for p in native.panels if p["window"] is panel)
        check("and the Island is back after it", under(*centre) == own,
              f"{waited} ms, fullscreen {native.fullscreen}, above and through {state}, there {name.value!r}, takes {panel.takes(g.width() // 2, 26)}, foreground {win.foreground():#x}")
        yield 1200
        front = win.foreground()
        user32.GetClassNameW(front, name, 256)
        check("the keyboard went back to an app", front and front not in [p["hwnd"] for p in native.panels], f"{front:#x} {name.value!r}")
        check("and the Island is still above it", under(*centre) == own)

    # The last one: the real thing, if this machine can do it.
    win.lock, win.session_locked = runner.real
    win.lock()
    yield 3000
    print("note: Windows locked:", win.session_locked(), "and the second lock screen is up:", bool(lock.covers))
    if win.session_locked():
        check("the second lock screen comes with the real one of Windows", bool(lock.covers))
