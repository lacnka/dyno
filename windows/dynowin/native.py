"""`Native`: everything the QML side asks of the system, and tells it when something changes."""
from __future__ import annotations

import hashlib
import itertools
import json
import os
import shutil
import sys
import threading
import time
import traceback
from concurrent.futures import Future
from pathlib import Path
from urllib.parse import quote, unquote

from PySide6.QtCore import Property, QBuffer, QIODevice, QMetaObject, QObject, QPoint, QRect, QSize, Qt, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QCursor, QGuiApplication, QImage, QPainter
from PySide6.QtQuick import QQuickImageProvider
from shiboken6 import isValid

from . import commands, lock, paths, updater
from .paths import IS_WINDOWS, to_shell, to_system
from .procs import POOL, detached, plain

win = commands.win


class Clipboard(QObject):
    """The clipboard history, kept in this computer's own folder. What a password manager marks is left out."""
    MOST = 200
    PRIVATE = ("ExcludeClipboardContentFromMonitorProcessing", "Clipboard Viewer Ignore", "x-kde-passwordManagerHint")

    def __init__(self, parent):
        super().__init__(parent)
        self.folder = paths.STATE / "clipboard"
        self.folder.mkdir(parents=True, exist_ok=True)
        self.file = self.folder / "history.json"
        try:
            self.items = json.loads(self.file.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            self.items = []
        self.recording = 0
        self.board = QGuiApplication.clipboard()
        self.board.dataChanged.connect(self.changed)

    def changed(self):
        if self.recording <= 0:
            return
        data = self.board.mimeData()
        if data is None or any(mark in name for name in data.formats() for mark in self.PRIVATE):
            return
        if data.hasImage() and not data.hasText():
            image = self.board.image()
            if image.isNull():
                return
            buffer = QBuffer()
            buffer.open(QIODevice.WriteOnly)
            image.save(buffer, "PNG")
            raw = bytes(buffer.data())
            key = hashlib.sha1(raw).hexdigest()[:16]
            (self.folder / (key + ".png")).write_bytes(raw)
            item = {"key": key, "mime": "image/png", "text": f"[Image {image.width()} x {image.height()}]"}
        elif data.hasText() and data.text().strip():
            text = data.text()[:200000]
            item = {"key": hashlib.sha1(text.encode("utf-8", "replace")).hexdigest()[:16], "mime": "text/plain", "text": text}
        else:
            return
        number = max([i["id"] for i in self.items], default=0) + 1
        self.items = [{**item, "id": number}] + [i for i in self.items if i["key"] != item["key"]]
        for old in self.items[self.MOST:]:
            self.forget_picture(old)
        self.items = self.items[:self.MOST]
        self.save()

    def forget_picture(self, item):
        if item["mime"] == "image/png":
            (self.folder / (item["key"] + ".png")).unlink(missing_ok=True)

    def save(self):
        self.file.write_text(json.dumps(self.items, ensure_ascii=False), encoding="utf-8", errors="replace")

    def listing(self):
        return "\n".join(f"{i['id']}\t{i['mime']}\t{' '.join(i['text'][:300].split())}" for i in list(self.items))

    def restore(self, number):
        item = next((i for i in self.items if str(i["id"]) == str(number)), None)
        if item is None:
            return False
        if item["mime"] == "image/png":
            self.board.setImage(QImage(str(self.folder / (item["key"] + ".png"))))
        else:
            self.board.setText(item["text"])
        return True

    def delete(self, number):
        for item in self.items:
            if str(item["id"]) == str(number):
                self.forget_picture(item)
        self.items = [i for i in self.items if str(i["id"]) != str(number)]
        self.save()

    def wipe(self):
        for item in self.items:
            self.forget_picture(item)
        self.items = []
        self.save()

    def copy_text(self, text):
        self.board.setText(text)


class Pictures(QQuickImageProvider):
    """image://dyno/app/<id>, image://dyno/art/<n> and image://dyno/screen/<name>/<n>."""

    def __init__(self, native):
        super().__init__(QQuickImageProvider.Image)
        self.native = native
        self.kept = {}

    def requestImage(self, name, size, wanted):
        kind, _, rest = name.partition("/")
        image = QImage()
        if kind == "app":
            side = max(32, min(256, wanted.width() if wanted.width() > 0 else 96))
            key = (rest, side)
            if key not in self.kept:
                found = win.app_icon(unquote(rest), side)
                if found:
                    raw, w, h = found
                    self.kept[key] = QImage(raw, w, h, w * 4, QImage.Format_ARGB32_Premultiplied).copy()
                else:
                    self.kept[key] = letter(unquote(rest), side)
            image = self.kept[key]
        elif kind == "art":
            image = QImage.fromData(self.native.art)
        elif kind == "screen":
            image = self.native.on_main(lambda: self.native.behind_lock(rest.rsplit("/", 1)[0]))
        if size is not None:
            size.setWidth(image.width())
            size.setHeight(image.height())
        return image


def letter(text, side):
    """For an app without a picture."""
    image = QImage(side, side, QImage.Format_ARGB32_Premultiplied)
    image.fill(Qt.transparent)
    painter = QPainter(image)
    painter.setRenderHint(QPainter.Antialiasing)
    painter.setBrush(Qt.darkGray)
    painter.setPen(Qt.NoPen)
    painter.drawRoundedRect(0, 0, side, side, side * .24, side * .24)
    painter.setPen(Qt.white)
    font = painter.font()
    font.setPixelSize(max(8, side // 2))
    painter.setFont(font)
    painter.drawText(image.rect(), Qt.AlignCenter, (text.split("\\")[-1] or "?")[0].upper())
    painter.end()
    return image


class Native(QObject):
    screensChanged = Signal()
    appsChanged = Signal()
    mediaChanged = Signal()
    batteryChanged = Signal()
    powerModeChanged = Signal()
    wifiChanged = Signal()
    wiredChanged = Signal()
    internetChanged = Signal()
    bluetoothChanged = Signal()
    desktopsChanged = Signal()
    desktopChanged = Signal()
    updateProgressChanged = Signal()
    windowEvent = Signal(str, str, arguments=["name", "data"])
    clickedOutside = Signal()
    notificationPosted = Signal("QVariant", arguments=["fields"])
    notificationRemoved = Signal(int, arguments=["id"])
    _call = Signal(object)
    _news = Signal(str, object)

    def __init__(self, shell_folder: Path):
        super().__init__()
        self.shell_folder = shell_folder
        self._call.connect(self._run_call, Qt.QueuedConnection)
        self._news.connect(self._take_news, Qt.QueuedConnection)
        self.main_thread = threading.get_ident()
        self.values = {"apps": [], "media": {}, "battery": {"present": False, "onBattery": False}, "powerMode": 1,
                       "wifi": {"present": False, "enabled": False, "networks": []}, "wired": {"present": False}, "internet": 0,
                       "bluetooth": {"present": False, "enabled": False, "devices": []}, "desktops": [{"id": 1, "name": "1", "windows": 1}], "desktop": 1, "updateProgress": ""}
        self.art = b""
        self.fullscreen = False
        self.screens_now = self._look_at_screens()
        self.panels = []
        self.focus_owner = 0
        self.grabbed = False
        self.was_down = False
        self.ipc = {}
        self.answered = {}
        self.own_buttons = {}  # notification -> what its buttons do
        self.numbers = itertools.count(1_000_000)
        self.notices_ready = False
        self.sounds = {}
        self.recording = False
        self.record_problem = ""
        self._recorder = None
        self.window_order = []
        self.held = 0  # how many looks a panel that takes no keyboard had it
        self.known_windows = []
        self.clipboard = Clipboard(self)
        self.wifi_api = win.Wifi()
        self.system = None  # winrt.py's part, set by app.py
        self.stopping = False
        self.locked = False  # DynoShell's own lock screen is up
        self.lock = lock.SecondLock(self)

        app = QGuiApplication.instance()
        app.screenAdded.connect(self._screens_moved)
        app.screenRemoved.connect(self._screens_moved)
        for screen in app.screens():
            screen.geometryChanged.connect(self._screens_moved)

        self.pointer = QTimer(self)
        self.pointer.setInterval(16)
        self.pointer.timeout.connect(self._follow_pointer)
        self.pointer.start()

    # -- between threads
    def _run_call(self, job):
        job()

    def on_main(self, act, wait=True):
        if threading.get_ident() == self.main_thread:
            return act()
        future = Future()

        def job():
            try:
                future.set_result(act())
            except Exception as error:
                future.set_exception(error)
        self._call.emit(job)
        return future.result(30) if wait else None

    def news(self, name, value):
        """From any thread: this is how it is now."""
        if self.values.get(name) != value:
            self._news.emit(name, value)

    def _take_news(self, name, value):
        if self.values.get(name) == value:
            return
        self.values[name] = value
        getattr(self, name + "Changed").emit()
        if name == "desktop":
            self.windowEvent.emit("workspacev2", str(value))

    def start(self):
        for every, look in ((0.2, self._look_windows), (2.0, self._look_power), (3.0, self._look_network), (0.8, self._look_desktops)):
            threading.Thread(target=self._again, args=(every, look), daemon=True).start()
        POOL.submit(self._look_apps)

    def _again(self, every, look):
        failed = 0
        while not self.stopping:
            try:
                look()
                failed = 0
            except Exception:
                failed += 1
                if failed == 1:
                    traceback.print_exc()
            time.sleep(every * min(20, 1 + failed))

    def _look_apps(self):
        try:
            self.news("apps", win.apps())
        except Exception:
            traceback.print_exc()

    def _look_power(self):
        self.news("battery", win.battery())
        self.news("powerMode", win.power_mode())

    def _look_network(self):
        self.news("wifi", self.wifi_api.state())
        self.news("wired", win.wired())
        self.news("internet", win.internet())

    def _look_desktops(self):
        many, now = win.desktops()
        self.news("desktops", many)
        self.news("desktop", now)

    def _look_windows(self):
        away = win.session_locked()
        if away is not None and away != self.lock.session_locked:
            self.on_main(lambda: self.lock.session(away))
        if self.locked or away:
            return
        full = win.is_fullscreen()
        if full != self.fullscreen:
            self.fullscreen = full
            self.windowEvent.emit("fullscreen", "1" if full else "0")
            self.on_main(self._restack, wait=False)
        elif not full:
            for p in list(self.panels):
                why = win.slipped(p["hwnd"]) if p["hwnd"] and p["above"] else ""
                p["slips"] = p.get("slips", 0) + 1 if why else 0
                if why and (p["slips"] <= 5 or p["slips"] % 25 == 0):  # not all the time, against an app that insists
                    p["above"] = None
                    self.on_main(self._restack, wait=False)
        front = win.foreground()
        # When a fullscreen app closes, Windows may pick the Island as the next one to type in.
        self.held = self.held + 1 if any(p["hwnd"] == front and p["focus"] == 0 for p in self.panels) else 0
        if self.held in (2, 10):
            self.on_main(self._keyboard_back, wait=False)
        if front and (not self.window_order or self.window_order[0] != front):
            if front not in [q["hwnd"] for q in self.panels]:
                self.focus_owner = front
            self.window_order = [front] + [h for h in self.window_order if h != front][:50]
            self.windowEvent.emit("activewindowv2", hex(front)[2:])
        now = win.windows()
        if now != self.known_windows:
            before = {w["hwnd"] for w in self.known_windows}
            self.known_windows = now
            for gone in before - {w["hwnd"] for w in now}:
                self.windowEvent.emit("closewindow", hex(gone)[2:])
            self.windowEvent.emit("openwindow", "")

    def clients(self):
        desktop = self.values["desktop"]
        out = []
        for w in self.known_windows:
            place = {"id": -98, "name": "special:hidden"} if w["hidden"] else {"id": desktop, "name": str(desktop)}
            order = self.window_order.index(w["hwnd"]) if w["hwnd"] in self.window_order else 99
            out.append({"address": hex(w["hwnd"]), "mapped": True, "class": w["app"], "title": w["title"], "at": [w["x"], w["y"]], "size": [w["w"], w["h"]],
                        "workspace": place, "floating": not w["maximised"], "fullscreen": 1 if w["maximised"] else 0, "pinned": False, "tags": [], "focusHistoryID": order})
        # The front window may be one that is not listed; then the first of these was it before.
        for i, c in enumerate(sorted(out, key=lambda c: c["focusHistoryID"])):
            c["focusHistoryID"] = i
        return out

    @property
    def desktops_now(self):
        return self.values["desktops"]

    # -- screens
    def _look_at_screens(self):
        app = QGuiApplication.instance()
        first = app.primaryScreen()
        out = []
        for i, s in enumerate([first] + [s for s in app.screens() if s is not first]):
            g = s.geometry()
            name = "eDP-1" if i == 0 and IS_WINDOWS and win.panel_brightness() is not None else f"DP-{i + 1}"
            out.append({"name": name, "x": g.x(), "y": g.y(), "width": g.width(), "height": g.height(), "devicePixelRatio": s.devicePixelRatio(), "refreshRate": s.refreshRate()})
        return out

    def _screens_moved(self, *_):
        self.screens_now = self._look_at_screens()
        self.screensChanged.emit()

    def picture_of(self, name):
        i = next((i for i, s in enumerate(self.screens_now) if s["name"] == name), 0)
        g = self.screens_now[i]
        screen = QGuiApplication.screenAt(QPoint(g["x"] + 5, g["y"] + 5)) or QGuiApplication.primaryScreen()
        return screen.grabWindow(0).toImage()

    def behind_lock(self, name):
        if not self.lock.session_locked:
            return self.picture_of(name)
        s = next((s for s in self.screens_now if s["name"] == name), self.screens_now[0])
        return self.lock.backdrop(round(s["width"] * s["devicePixelRatio"]), round(s["height"] * s["devicePixelRatio"]))

    def screenshot(self, path):
        image = self.picture_of(self.screens_now[0]["name"])
        if image.isNull() or not image.save(path):
            return False
        QGuiApplication.clipboard().setImage(image)
        return True

    # -- DynoShell's own windows
    @Slot(QObject)
    def panelAdded(self, window):
        # A list of [window, layer, keyboard, click-through now].
        self.panels.append({"window": window, "hwnd": 0, "through": None, "keyboard": None, "above": None, "layer": 2, "focus": 0})
        shell_layer = getattr(window, "_dyno_layer", None)
        if shell_layer:
            self.panels[-1].update(shell_layer)
        self.panelChanged(window)

    @Slot(QObject)
    def panelGone(self, window):
        for p in [p for p in self.panels if p["window"] is window]:
            if p["hwnd"]:
                win.reserve_top(p["hwnd"], 0, 0, 0, 0)
            self.panels.remove(p)

    def panel_of(self, window):
        return next((p for p in self.panels if p["window"] is window), None)

    @Slot(QObject)
    def panelChanged(self, window):
        p = self.panel_of(window)
        if p is None:
            return
        if window.isVisible():
            p["hwnd"] = int(window.winId())
            p["through"] = None
            p["above"] = None
            zone = int(window.property("exclusiveZone") or 0)
            if zone > 0:
                s = window.screen() or QGuiApplication.primaryScreen()
                g, ratio = s.geometry(), s.devicePixelRatio()
                left, top = round(g.x() * ratio), round(g.y() * ratio)
                win.reserve_top(p["hwnd"], left, top, left + round(g.width() * ratio), round(zone * ratio))
            self._restack()
            QTimer.singleShot(0, lambda: self._keyboard(p))
        elif p["hwnd"]:
            win.reserve_top(p["hwnd"], 0, 0, 0, 0)

    def layer_changed(self, window, layer, focus):
        p = self.panel_of(window)
        if p is None:
            window._dyno_layer = {"layer": layer, "focus": focus}
            return
        p["layer"], p["focus"] = layer, focus
        self._keyboard(p)

    def _keyboard(self, p):
        """1: takes the keyboard. 2: on a click. 0: never, and it goes back to the app that had it."""
        window, focus = p["window"], p["focus"]
        if not p["hwnd"] or not window.isVisible():
            return
        self._style(p)
        if focus == 1:
            self._take_keyboard(p)
        elif focus == 0 and not self.locked and win.foreground() == p["hwnd"]:
            win.give_focus(self.focus_owner)

    def _keyboard_back(self):
        """To the app that had it last and is still there."""
        if self.locked:
            return
        front = win.foreground()
        if not any(p["hwnd"] == front and p["focus"] == 0 for p in self.panels):
            return
        there = [w["hwnd"] for w in win.windows() if not w["hidden"]]
        for hwnd in [h for h in [self.focus_owner] + self.window_order if h in there] + there:
            win.give_focus(hwnd)
            if win.foreground() == hwnd:
                break

    def unlocked(self):
        """The lock screen is gone: everything as it was."""
        self.locked = False
        for p in self.panels:
            p["above"] = None
        self._restack()
        win.give_focus(self.focus_owner)

    def _take_keyboard(self, p):
        if self.locked:
            return
        front = win.foreground()
        if front not in [q["hwnd"] for q in self.panels]:
            self.focus_owner = front
        p["window"].requestActivate()
        win.take_focus(p["hwnd"])

    def _style(self, p, through=None):
        through = p["through"] if through is None else through
        win.set_style(p["hwnd"], bool(through if through is not None else True), p["focus"] != 0)

    def _restack(self):
        """Above the apps, but never above a game or a film in fullscreen."""
        if self.locked:
            return
        for p in self.panels:
            above = not self.fullscreen or p["layer"] >= 3
            if p["hwnd"] and p["window"].isVisible() and p["above"] != above:
                p["above"] = above
                how = win.set_above(p["hwnd"], above)
                if above and how != "asked":
                    print(f"[panels] {p['hwnd']:#x} above the apps: {how or 'Windows refused'}")

    @Slot(QObject)
    def windowShown(self, window):
        hwnd = int(window.winId())
        win.round_corners(hwnd)
        if self.locked:
            return
        window.raise_()
        window.requestActivate()
        win.take_focus(hwnd)

    @Slot(bool)
    def grab(self, on):
        self.grabbed = on
        self.was_down = True

    def _follow_pointer(self):
        at = QCursor.pos()
        inside = False
        self.panels[:] = [p for p in self.panels if isValid(p["window"])]  # one that went with its screen
        for p in self.panels:
            window = p["window"]
            if not window.isVisible() or not p["hwnd"]:
                continue
            g = window.geometry()
            takes = False
            if g.contains(at):
                # Straight from QML: the mask as it is in this moment.
                takes = bool(plain(window.takes(at.x() - g.x(), at.y() - g.y())))
            inside = inside or takes
            if p["through"] != (not takes):
                p["through"] = not takes
                self._style(p, not takes)
        if self.grabbed:
            down = win.buttons_down()
            if down and not self.was_down and not inside:
                self.clickedOutside.emit()
            self.was_down = down

    # -- files and places
    @Slot(str, result=str)
    def env(self, name):
        return {"HOME": to_shell(paths.HOME), "XDG_CONFIG_HOME": to_shell(paths.CONFIG), "XDG_RUNTIME_DIR": to_shell(paths.STATE), "XDG_CURRENT_DESKTOP": "DynoShell",
                "USER": os.environ.get("USERNAME", os.environ.get("USER", ""))}.get(name, "")

    @Slot(str, result=str)
    def shellPath(self, part):
        return to_shell(self.shell_folder / part)

    @Slot(str, result="QVariant")
    def readFile(self, path):
        try:
            return {"error": 0, "text": Path(to_system(path)).read_text(encoding="utf-8")}
        except FileNotFoundError:
            return {"error": 2, "text": ""}
        except (PermissionError, IsADirectoryError):
            return {"error": 3, "text": ""}
        except (OSError, UnicodeDecodeError):
            return {"error": 1, "text": ""}

    @Slot(str, str, result=int)
    def writeFile(self, path, text):
        target = Path(to_system(path))
        try:
            target.parent.mkdir(parents=True, exist_ok=True)
            part = target.with_name(target.name + ".part")
            part.write_text(text, encoding="utf-8", newline="\n")
            os.replace(part, target)
            return 0
        except PermissionError:
            return 3
        except OSError:
            return 1

    @Slot(str, str, result=str)
    def iconPath(self, name, fallback):
        for one in (name, fallback):
            if not one:
                continue
            if one.startswith(("image://", "file:", "data:")):
                return one
            if one.startswith("app:"):
                return "image://dyno/app/" + quote(one[4:], safe="")
            if one.startswith("/") and os.path.exists(to_system(one)):
                return QUrl.fromLocalFile(to_system(one)).toString()
            same = next((a for a in self.values["apps"] if one.lower() in (a["name"].lower(), a["program"].lower(), a["id"].lower())), None)
            if same:
                return "image://dyno/app/" + quote(same["id"], safe="")
        return ""

    @Slot("QVariant")
    def detached(self, command):
        detached(command)

    @Slot(str)
    def launch(self, app_id):
        POOL.submit(win.launch, app_id)

    # -- windows and desktops
    @Slot(str, str)
    def windowAction(self, address, what):
        number = int(address.replace("address:", "") or "0", 16)
        POOL.submit(win.window_action, number, what)

    @Slot(int)
    def showDesktop(self, number):
        POOL.submit(win.show_desktop, number)

    # -- small things
    @Slot()
    def lockWindows(self):
        win.lock()

    @Slot(result=float)
    def idleSeconds(self):
        return win.idle_seconds()

    @Slot(int)
    def setPowerMode(self, mode):
        self.values["powerMode"] = mode
        POOL.submit(win.set_power_mode, mode)

    @Slot(str, str)
    def setWallpaper(self, path, fill):
        if path:
            POOL.submit(win.set_wallpaper, to_system(path), fill)

    @Slot(bool)
    def setDark(self, dark):
        POOL.submit(win.set_dark, dark)

    # -- network
    @Slot()
    def wifiScan(self):
        POOL.submit(self.wifi_api.scan)

    @Slot(str, str)
    def wifiConnect(self, name, password):
        def job():
            if not self.wifi_api.connect(name, password):
                self.wifi_api.wanted = (name, 0.0)
            self._look_network()
        POOL.submit(job)

    @Slot()
    def wifiDisconnect(self):
        POOL.submit(self.wifi_api.disconnect)

    @Slot(str)
    def wifiForget(self, name):
        POOL.submit(self.wifi_api.forget, name)

    @Slot()
    def checkInternet(self):
        POOL.submit(self._look_network)

    # -- what winrt does
    def _system(self, name, *args):
        if self.system is not None:
            self.system.ask(name, *args)

    @Slot(str, bool)
    def setRadio(self, kind, on):
        self._system("radio", kind, on)

    @Slot(str)
    def mediaKey(self, what):
        self._system("media_key", what)

    @Slot(bool)
    def bluetoothScan(self, on):
        self._system("bluetooth_scan", on)

    @Slot(str)
    def bluetoothPair(self, address):
        self._system("bluetooth_pair", address)

    @Slot(str)
    def bluetoothForget(self, address):
        self._system("bluetooth_forget", address)

    @Slot()
    def bluetoothOpen(self):
        """Windows has no call to connect a paired device: its own page does it."""
        if IS_WINDOWS:
            os.startfile("ms-settings:bluetooth")

    # -- notifications
    def notify(self, title, body, app="DynoShell", urgency=1, actions=(), icon="", number=None, image=""):
        number = number or next(self.numbers)
        fields = {"id": number, "appName": app, "summary": title, "body": body, "urgency": urgency, "appIcon": icon, "image": image, "actions": list(actions)}
        self.notificationPosted.emit(fields)
        return number

    @Slot()
    def notificationsReady(self):
        self.notices_ready = True

    @Slot(int, str)
    def notificationAction(self, number, key):
        if number in self.own_buttons:
            self.own_buttons.pop(number).get(key, lambda: None)()
            return
        self.answered[number] = key
        self._system("notification_open", number)

    @Slot(int)
    def notificationClosed(self, number):
        self.own_buttons.pop(number, None)
        self.answered.setdefault(number, "")
        self._system("notification_remove", number)

    def update_news(self, args, state):
        """What a person should hear of an answer of the updater. The lock screen and Settings show it by themselves."""
        here, offer = state["current"]["version"], state["available"]
        show = lambda: self.ask("updates", "show")
        if "--confirm" in args and state["result"] == "started-fine":
            number = self.notify(f"DynoShell is now {here}", "The update is installed. Your settings are as they were.", actions=[{"identifier": "show", "text": "Updates"}])
            self.own_buttons[number] = {"show": show}
        elif "--channel" in args and offer and state["prepared"] and offer["version"] != state["declined"] and not updater.told(offer["version"]):
            number = self.notify(f"DynoShell {offer['version']} is ready", "DynoShell closes and is back in half a minute.",
                                 actions=[{"identifier": "install", "text": "Update now"}, {"identifier": "show", "text": "What's new"}])
            self.own_buttons[number] = {"install": lambda: self.ask("updates", "install"), "show": show}
        elif "--apply" in args or "--rollback" in args:
            self.ask("updates", "refresh")  # still here, so it did not work: Settings says why

    # -- sound
    def play(self, path, volume, key):
        from PySide6.QtMultimedia import QAudioOutput, QMediaPlayer
        output = QAudioOutput()
        output.setVolume(max(0.0, min(1.0, volume)))
        player = QMediaPlayer()
        player.setAudioOutput(output)
        self.sounds[key] = (player, output)

        def over(status):
            if status in (QMediaPlayer.EndOfMedia, QMediaPlayer.InvalidMedia):
                self.play_stop(key)
        player.mediaStatusChanged.connect(over, Qt.QueuedConnection)
        player.setSource(QUrl.fromLocalFile(path))
        player.play()
        return 0

    def play_stop(self, key):
        held = self.sounds.pop(key, None)
        if held:
            held[0].stop()

    def is_playing(self, key):
        return key in self.sounds

    # -- screen recording
    def record_start(self, path, microphone):
        from PySide6.QtMultimedia import QAudioInput, QMediaCaptureSession, QMediaFormat, QMediaRecorder, QScreenCapture
        self.record_problem = ""
        session, capture, recorder = QMediaCaptureSession(), QScreenCapture(), QMediaRecorder()
        capture.setScreen(QGuiApplication.primaryScreen())
        session.setScreenCapture(capture)
        parts = [session, capture, recorder]
        if microphone:
            sound = QAudioInput()
            session.setAudioInput(sound)
            parts.append(sound)
        form = QMediaFormat(QMediaFormat.MPEG4)
        form.setVideoCodec(QMediaFormat.VideoCodec.H264)
        if microphone:
            form.setAudioCodec(QMediaFormat.AudioCodec.AAC)
        recorder.setMediaFormat(form)
        recorder.setQuality(QMediaRecorder.HighQuality)
        recorder.setVideoFrameRate(30)
        recorder.setOutputLocation(QUrl.fromLocalFile(path))
        session.setRecorder(recorder)

        def wrong(*said):
            self.record_problem = str(said[-1]) or "The recording could not be made."
        recorder.errorOccurred.connect(wrong)
        capture.errorOccurred.connect(wrong)
        recorder.recorderStateChanged.connect(lambda state: setattr(self, "recording", state != QMediaRecorder.StoppedState))
        self._recorder = parts
        self.recording = True
        capture.start()
        recorder.record()
        return self.record_problem

    def record_stop(self):
        if self._recorder:
            self._recorder[2].stop()
            self._recorder[1].stop()

    # -- asked from outside (shortcuts, the tray, a second start)
    @Slot(str, QObject)
    def registerIpc(self, target, handler):
        self.ipc[target] = handler

    def ask(self, target, name, *args):
        if self.locked:
            return
        handler = self.ipc.get(target)
        if handler is not None:
            handler.call(name, list(args))
        # Opened by a key and not by a click: then the keyboard comes along, so that Escape closes it.
        QTimer.singleShot(60, lambda: [self._take_keyboard(p) for p in self.panels if p["focus"] == 2 and p["hwnd"] and p["window"].isVisible()])

    def close(self):
        self.stopping = True
        win.release_all()

    def _value(name):  # noqa: N805
        return lambda self: self.values[name]

    screens = Property("QVariant", lambda self: self.screens_now, notify=screensChanged)
    apps = Property("QVariant", _value("apps"), notify=appsChanged)
    media = Property("QVariant", _value("media"), notify=mediaChanged)
    battery = Property("QVariant", _value("battery"), notify=batteryChanged)
    powerMode = Property(int, _value("powerMode"), notify=powerModeChanged)
    wifi = Property("QVariant", _value("wifi"), notify=wifiChanged)
    wired = Property("QVariant", _value("wired"), notify=wiredChanged)
    internet = Property(int, _value("internet"), notify=internetChanged)
    bluetooth = Property("QVariant", _value("bluetooth"), notify=bluetoothChanged)
    desktops = Property("QVariant", _value("desktops"), notify=desktopsChanged)
    desktop = Property(int, _value("desktop"), notify=desktopChanged)
    updateProgress = Property(str, _value("updateProgress"), notify=updateProgressChanged)
