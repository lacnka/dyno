"""`SecondLock`: DynoShell's own lock screen, behind the one of Windows. Windows checks who you are, and stays the lock that protects this
computer. This one goes up while Windows is locked, so it is what you see after signing in; it asks for a passcode of its own."""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import time

from PySide6.QtCore import Property, QObject, Qt, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QImage

from . import commands, paths

win = commands.win
WORK = {"n": 2 ** 14, "r": 8, "p": 1}
FREE_TRIES = 5


class SecondLock(QObject):
    passcodeChanged = Signal()
    sessionLockedChanged = Signal()
    letIn = Signal()  # Windows checked again who it is, for a forgotten passcode

    def __init__(self, native):
        super().__init__(native)
        self.native = native
        self.file = paths.STATE / "passcode.json"
        try:
            self.kept = json.loads(self.file.read_text(encoding="utf-8"))
            bytes.fromhex(self.kept["salt"] + self.kept["hash"])
        except (OSError, ValueError, KeyError, TypeError):
            self.kept = None
        self.covers = {}  # window -> hwnd
        self.session_locked = False
        self.asked = False
        self.forgotten = ""  # "", "asked", "locked"
        self.wrong, self.wait_until = 0, 0.0
        self.guard = None
        self.watch = QTimer(self)
        self.watch.setInterval(100)
        self.watch.timeout.connect(self._stay)

    # -- the passcode: only a salted hash of it is kept
    def _hash(self, text, salt):
        return hashlib.scrypt(text.encode("utf-8", "replace"), salt=salt, dklen=32, **WORK)

    def _right(self, text):
        return hmac.compare_digest(self._hash(text, bytes.fromhex(self.kept["salt"])), bytes.fromhex(self.kept["hash"]))

    @Slot(str, result="QVariant")
    def check(self, text):
        if self.kept is None:
            return {"good": True, "message": ""}
        left = self.wait_until - time.monotonic()
        if left > 0:
            return {"good": False, "message": f"Too many attempts. Try again in {int(left) + 1} seconds."}
        if self._right(text):
            self.wrong = 0
            return {"good": True, "message": ""}
        self.wrong += 1
        if self.wrong >= FREE_TRIES:
            wait = min(300, 30 * 2 ** (self.wrong - FREE_TRIES))
            self.wait_until = time.monotonic() + wait
            return {"good": False, "message": f"Too many attempts. Try again in {wait} seconds."}
        return {"good": False, "message": "Wrong passcode. Try again."}

    @Slot(str, str, result=str)
    def setPasscode(self, now, new):
        """An empty new one takes it away. Answers what is wrong, or ""."""
        if self.kept is not None:
            answer = self.check(now)
            if not answer["good"]:
                return answer["message"].replace("Wrong passcode. Try again.", "The current passcode is not right.")
        if new and len(new) < 4:
            return "Use at least 4 characters."
        try:
            self._keep(new)
        except OSError as error:
            return f"It could not be saved: {error.strerror or error}"
        return ""

    def _keep(self, new):
        if new:
            salt = os.urandom(16)
            kept = {"salt": salt.hex(), "hash": self._hash(new, salt).hex()}
            part = self.file.with_name(self.file.name + ".part")
            part.write_text(json.dumps(kept), encoding="utf-8")
            os.replace(part, self.file)
        else:
            kept = None
            self.file.unlink(missing_ok=True)
        self.kept, self.wrong, self.wait_until = kept, 0, 0.0
        self.passcodeChanged.emit()

    @Slot()
    def forgot(self):
        """Windows locks, and whoever can sign in to it again gets in here without the passcode, which is then gone."""
        self.forgotten = "asked"
        QTimer.singleShot(8000, self._forgot_nothing)
        win.lock()

    def _forgot_nothing(self):
        if self.forgotten == "asked":
            self.forgotten = ""

    # -- Windows locks and unlocks
    def session(self, locked):
        if locked == self.session_locked:
            return
        self.session_locked = locked
        print("[lock] Windows is", "locked" if locked else "unlocked")
        if locked and self.forgotten == "asked":
            self.forgotten = "locked"
        if self.guard is not None:
            self.guard.pause(locked)
        self.sessionLockedChanged.emit()
        if locked:
            return
        if self.forgotten == "locked":
            self._keep("")
            self.native.notify("Your DynoShell passcode is gone", "Choose a new one in Settings > Lock Screen.")
            self.letIn.emit()
        self.forgotten = ""
        self._stay()

    @Slot()
    def askedFor(self):
        """Locked from DynoShell: Windows locks too, once this one is up."""
        self.asked = True
        if self.covers:
            self._lock_windows()

    def _lock_windows(self):
        if self.asked and self.covers and not self.session_locked:
            win.lock()
        self.asked = False

    # -- its windows
    @Slot(QObject)
    def cover(self, window):
        first = not self.covers
        self.covers[window] = int(window.winId())
        if first:
            front = win.foreground()
            if front and front not in [p["hwnd"] for p in self.native.panels] + list(self.covers.values()):
                self.native.focus_owner = front
            self.native.locked = True
            self.guard = win.KeyGuard()
            self.guard.pause(self.session_locked)
            self.watch.start()
            QTimer.singleShot(1000, self._lock_windows)
        self._stay()

    @Slot(QObject)
    def uncover(self, window):
        if self.covers.pop(window, None) is None or self.covers:
            return
        # Not at once: when a screen comes or goes, all of them are made anew.
        QTimer.singleShot(0, self._over)

    def _over(self):
        if self.covers or not self.native.locked:
            return
        self.watch.stop()
        self.guard.stop()
        self.guard = None
        self.asked = False
        self.native.unlocked()

    def _stay(self):
        """Above everything and with the keyboard, for as long as it is there."""
        if self.guard is not None:
            self.guard.alive = time.monotonic()
        if not self.covers or self.session_locked or win.session_locked():
            return
        there = list(self.covers.values())
        win.keep_over(there)
        if win.foreground() not in there:
            next(iter(self.covers)).requestActivate()
            win.take_focus(there[0])

    # -- what it shows
    def backdrop(self, width, height):
        """While Windows is locked no program can see the desktop: the wallpaper then."""
        image = QImage(win.wallpaper())
        if image.isNull():
            return image
        image = image.scaled(width, height, Qt.KeepAspectRatioByExpanding, Qt.SmoothTransformation)
        return image.copy((image.width() - width) // 2, (image.height() - height) // 2, width, height)

    def _avatar(self):
        for one in (str(paths.HOME / ".face"), win.account_picture()):
            if one and os.path.isfile(one):
                return QUrl.fromLocalFile(one).toString()
        return ""

    passcodeSet = Property(bool, lambda self: self.kept is not None, notify=passcodeChanged)
    sessionLocked = Property(bool, lambda self: self.session_locked, notify=sessionLockedChanged)
    avatar = Property(str, _avatar, notify=sessionLockedChanged)
