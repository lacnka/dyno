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
    yield from click(*island)
    yield 1200
    check("a click on the Island opens it", under(*island) == own and (popup() != "" or panel.takes(g.width() // 2, 90)), f"popup {popup()!r}")
    yield from click(*beside)
    yield 1200
    check("a click elsewhere closes it", popup() == "" and not panel.takes(g.width() // 2, 90), f"popup {popup()!r}")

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
        check("a maximised window leaves the top strip free", r.top >= 40 * ratio, r.top)
        runner.picture("maximised")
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

    picture = Path(runner.out).resolve() / "screen-idle.png"
    native.setWallpaper(paths.to_shell(picture), "fill")
    yield 1500
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Control Panel\Desktop") as reg:
        now = winreg.QueryValueEx(reg, "WallPaper")[0]
    check("the wallpaper is set", Path(now).name == picture.name, now)

    form = subprocess.Popen(["powershell", "-NoProfile", "-Command", "Add-Type -A System.Windows.Forms; $f=New-Object Windows.Forms.Form; $f.FormBorderStyle='None'; $f.WindowState='Maximized';"
                             "$f.Bounds=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $f.BackColor='DarkBlue'; $f.Add_Shown({$f.Activate()}); $f.ShowDialog()"], creationflags=NO_WINDOW)
    for _ in range(24):
        yield 500
        if native.fullscreen:
            break
    yield 700
    runner.picture("fullscreen")
    check("a game in fullscreen covers the Island", native.fullscreen and under(*island) != own, native.fullscreen)
    form.kill()
    yield 1500
    user32.SetCursorPos(int(island[0]), int(island[1]))
    yield 300
    check("and the Island is back after it", under(*island) == own)
