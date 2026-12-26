"""Shortcuts that work everywhere. Windows keeps most Win+key pairs for itself, so these are Win+Alt+key."""
import ctypes
from ctypes import wintypes

from PySide6.QtCore import QAbstractNativeEventFilter

ALT, WIN, NOREPEAT = 1, 8, 0x4000
KEYS = [
    (ALT, 0x20, "Alt+Space", ("island", "toggle", "spotlight")),
    (ALT | WIN, 0x20, "Win+Alt+Space", ("island", "toggle", "spotlight")),
    (ALT | WIN, ord("C"), "Win+Alt+C", ("island", "toggle", "control-centre")),
    (ALT | WIN, ord("H"), "Win+Alt+H", ("island", "toggle", "dashboard")),
    (ALT | WIN, ord("V"), "Win+Alt+V", ("island", "toggle", "input")),
    (ALT | WIN, ord("N"), "Win+Alt+N", ("island", "toggle", "notifications")),
    (ALT | WIN, ord("S"), "Win+Alt+S", ("island", "settings")),
    (ALT | WIN, ord("P"), "Win+Alt+P", ("toggles", "screenshot")),
    (ALT | WIN, ord("Q"), "Win+Alt+Q", ("island", "toggle", "power")),
]


class Hotkeys(QAbstractNativeEventFilter):
    def __init__(self, app, native):
        super().__init__()
        self.native = native
        app.aboutToQuit.connect(self.release)

    def register(self):
        for number, (mods, key, name, _) in enumerate(KEYS, 1):
            if not ctypes.windll.user32.RegisterHotKey(None, number, mods | NOREPEAT, key):
                print("[hotkeys] another program has", name)

    def release(self):
        for number in range(1, len(KEYS) + 1):
            ctypes.windll.user32.UnregisterHotKey(None, number)

    def nativeEventFilter(self, kind, message):
        if bytes(kind) in (b"windows_generic_MSG", b"windows_dispatcher_MSG"):
            msg = wintypes.MSG.from_address(int(message))
            if msg.message == 0x312 and 1 <= msg.wParam <= len(KEYS) and not msg.hWnd:
                self.native.ask(*KEYS[msg.wParam - 1][3])
                return True, 0
        return False, 0
