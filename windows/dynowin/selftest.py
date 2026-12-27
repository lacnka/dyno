"""Opens every part of the real shell, takes pictures and says what went wrong. usage: --test --out=<folder>"""
import sys
import traceback
from pathlib import Path

from PySide6.QtCore import QEvent, QRect, Qt, QTimer
from PySide6.QtGui import QGuiApplication, QImage, QKeyEvent, QPainter

from .commands import win

POPUPS = ["control-centre", "dashboard", "spotlight", "calendar", "weather", "power", "input", "notifications"]


class Runner:
    def __init__(self, app, engine, native, root):
        self.app, self.native, self.root = app, native, root
        self.out = Path(next((a[6:] for a in sys.argv if a.startswith("--out=")), "test-out"))
        self.out.mkdir(parents=True, exist_ok=True)
        self.code = 0
        self.pictures = []
        self.steps = [("idle", lambda: None, 2500)]
        for name in POPUPS:
            self.steps.append((name, lambda n=name: native.ask("island", "toggle", n), 2600))
            self.steps.append(("", lambda: native.ask("island", "close"), 900))
        lock = native.lock
        # Windows is really locked only at the very end: nobody could sign in to this machine again.
        self.real = win.lock, win.session_locked
        win.lock, win.session_locked = lambda: print("[test] Windows would lock"), lambda: lock.session_locked
        self.steps += [("", lambda: native.ask("lock", "lock"), 2500), ("lock-open", lambda: self.check("the lock screen covers every screen", len(lock.covers) == len(native.screens_now), len(lock.covers)), 200),
                       ("", lambda: self.enter(""), 1800), ("", lambda: self.check("without a passcode Enter opens it", not lock.covers and not native.locked), 100),
                       ("", lambda: self.check("a passcode of 3 letters is refused", lock.setPasscode("", "abc") != "" and not lock.passcodeSet), 100),
                       ("", lambda: self.check("a passcode is kept as a hash", lock.setPasscode("", "blue42") == "" and lock.passcodeSet and "blue42" not in lock.file.read_text()), 100),
                       ("", lambda: lock.session(True), 2500), ("lock-passcode", lambda: self.check("it comes when Windows locks", bool(lock.covers)), 300),
                       ("", lambda: lock.session(False), 500), ("", lambda: self.enter("wrong"), 1500),
                       ("lock-wrong", lambda: self.check("a wrong passcode does not open it", bool(lock.covers) and lock.wrong == 1), 200),
                       ("", lambda: self.enter("blue42"), 1800), ("", lambda: self.check("the right one does", not lock.covers and not native.locked), 100),
                       ("", lambda: native.ask("lock", "lock"), 2500), ("", lock.forgot, 300), ("", lambda: lock.session(True), 300), ("", lambda: lock.session(False), 1800),
                       ("", lambda: self.check("a forgotten passcode is gone after Windows checked", not lock.covers and not lock.passcodeSet), 3500)]
        self.steps += [("banner", lambda: native.notify("Hello from Windows", "The notification of an app", "Mail", 1, [{"identifier": "open", "text": "Open"}]), 1800),
                       ("", lambda: None, 4000), ("settings", lambda: native.ask("island", "settings"), 3500),
                       ("lock-page", lambda: self.page("lockscreen", 0), 1500), ("lock-page-passcode", lambda: self.page("lockscreen", 560), 900)]

        if "--lock" in sys.argv:
            self.steps = [("idle", lambda: None, 2500)]

    def start(self):
        if not self.steps:
            if sys.platform == "win32":
                from . import handtest, locktest
                self.hand = (locktest if "--lock" in sys.argv else handtest).steps(self)
                return self.next()
            return self.finish()
        name, act, wait = self.steps.pop(0)
        print("STEP", name, flush=True)
        act()
        QTimer.singleShot(wait, lambda: self.after(name))

    def page(self, name, down):
        """A page of the Settings window, and how far down."""
        def inside(item):
            yield item
            for child in item.childItems():
                yield from inside(child)
        window = next(w for w in QGuiApplication.topLevelWindows() if w.title() == "DynoShell Settings")
        items = list(inside(window.contentItem()))
        settings = next(i for i in items if i.property("currentPage") is not None)
        if settings.property("currentPage") != name:
            settings.openPage(name, "")
        for item in items:
            if (item.property("contentHeight") or 0) > item.height() + 300 and item.width() > 350:
                item.setProperty("contentY", down)

    def enter(self, text):
        """Types into the lock screen as a keyboard does."""
        window = next(iter(self.native.lock.covers), None)
        for key, letter in [(0, c) for c in text] + [(Qt.Key_Return, "\r")]:
            for kind in (QEvent.KeyPress, QEvent.KeyRelease):
                if window is not None:
                    QGuiApplication.sendEvent(window, QKeyEvent(kind, key, Qt.NoModifier, letter))

    def next(self):
        try:
            QTimer.singleShot(next(self.hand), self.next)
        except StopIteration:
            self.finish()
        except Exception:
            traceback.print_exc()
            self.code = 1
            self.finish()

    def check(self, name, good, more=""):
        print("CHECK", "ok  " if good else "FAIL", name, "" if more == "" else f"({more})", flush=True)
        if not good:
            self.code = 1
        return good

    def picture(self, name):
        whole = self.native.picture_of(self.native.screens_now[0]["name"])
        whole.save(str(self.out / f"screen-{name}.png"))
        self.pictures.append(whole)

    def after(self, name):
        if name:
            whole = self.native.picture_of(self.native.screens_now[0]["name"])
            whole.save(str(self.out / f"screen-{name}.png"))
            print("PICTURE", name, whole.width(), whole.height(), flush=True)
            self.pictures.append(whole)
            for window in QGuiApplication.topLevelWindows():
                if hasattr(window, "grabWindow") and window.isVisible() and (window is self.root or name in ("settings", "lock-page", "lock-page-passcode") and window.title()):
                    window.grabWindow().save(str(self.out / f"{name}{'-window' if window.title() else ''}.png"))
        self.start()

    def finish(self):
        values = {k: (v if k != "apps" else len(v)) for k, v in self.native.values.items()}
        print("VALUES", values, flush=True)
        # One small picture of them all.
        w, h = 512, 384
        sheet = QImage(w * 4, h * -(-len(self.pictures) // 4), QImage.Format_RGB32)
        sheet.fill(0)
        painter = QPainter(sheet)
        painter.setRenderHint(QPainter.SmoothPixmapTransform)
        for i, picture in enumerate(self.pictures):
            painter.drawImage(QRect(i % 4 * w, i // 4 * h, w, h), picture)
        painter.end()
        sheet.save(str(self.out / "sheet.jpg"), "JPG", 70)
        self.app.quit()
