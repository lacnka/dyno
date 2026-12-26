"""Opens every part of the real shell, takes pictures and says what went wrong. usage: --test --out=<folder>"""
import sys
import time
from pathlib import Path

from PySide6.QtCore import QTimer
from PySide6.QtGui import QGuiApplication

POPUPS = ["control-centre", "dashboard", "spotlight", "calendar", "weather", "power", "input", "notifications"]


class Runner:
    def __init__(self, app, engine, native, root):
        self.app, self.native, self.root = app, native, root
        self.out = Path(next((a[6:] for a in sys.argv if a.startswith("--out=")), "test-out"))
        self.out.mkdir(parents=True, exist_ok=True)
        self.code = 0
        self.steps = [("idle", lambda: None, 2500)]
        for name in POPUPS:
            self.steps.append((name, lambda n=name: native.ask("island", "toggle", n), 2600))
            self.steps.append(("", lambda: native.ask("island", "close"), 900))
        self.steps += [("banner", lambda: native.notify("Hello from Windows", "The notification of an app", "Mail", 1, [{"identifier": "open", "text": "Open"}]), 1800),
                       ("", lambda: None, 4000), ("settings", lambda: native.ask("island", "settings"), 3500)]

    def start(self):
        if not self.steps:
            return self.finish()
        name, act, wait = self.steps.pop(0)
        print("STEP", name, flush=True)
        act()
        QTimer.singleShot(wait, lambda: self.after(name))

    def after(self, name):
        if name:
            whole = self.native.picture_of(self.native.screens_now[0]["name"])
            whole.save(str(self.out / f"screen-{name}.png"))
            for window in QGuiApplication.topLevelWindows():
                if hasattr(window, "grabWindow") and window.isVisible() and (window is self.root or name == "settings" and window.title()):
                    window.grabWindow().save(str(self.out / f"{name}{'-window' if window.title() else ''}.png"))
        self.start()

    def finish(self):
        values = {k: (v if k != "apps" else len(v)) for k, v in self.native.values.items()}
        print("VALUES", values, flush=True)
        self.app.quit()
