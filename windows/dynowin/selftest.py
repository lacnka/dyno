"""Opens every part of the real shell, takes pictures and says what went wrong. usage: --test --out=<folder>"""
import sys
import traceback
from pathlib import Path

from PySide6.QtCore import QRect, QTimer
from PySide6.QtGui import QGuiApplication, QImage, QPainter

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
        self.steps += [("banner", lambda: native.notify("Hello from Windows", "The notification of an app", "Mail", 1, [{"identifier": "open", "text": "Open"}]), 1800),
                       ("", lambda: None, 4000), ("settings", lambda: native.ask("island", "settings"), 3500)]

    def start(self):
        if not self.steps:
            if sys.platform == "win32":
                from . import handtest
                self.hand = handtest.steps(self)
                return self.next()
            return self.finish()
        name, act, wait = self.steps.pop(0)
        print("STEP", name, flush=True)
        act()
        QTimer.singleShot(wait, lambda: self.after(name))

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
                if hasattr(window, "grabWindow") and window.isVisible() and (window is self.root or name == "settings" and window.title()):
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
