"""Starts the real shell.qml (through ShellStart.qml) with the stand-ins in
stubs/. Executed by shell_start_test.py with a Python that has PySide6.
usage: shell_runner.py <import-path> <qml-file> <timeout-seconds>

Quickshell's WlrLayershell settings are attached properties, which a QML
file cannot provide, so that one stand-in is registered here; everything
else lives in stubs/."""
import json
import os
import sys
import tempfile

# One named screen, like a Wayland output (the offscreen default has no name,
# and the lock screen matches screens by name).
_screens = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
# SHELL_TEST_SCALE runs the shell on a screen with that display scale, and a
# second screen at 1.0 that every window is moved to and back every
# SHELL_TEST_FLIP_MS ms: a display scale change while the shell is in use.
_scale = float(os.environ.get("SHELL_TEST_SCALE", "1"))
_screen_list = [{"name": "eDP-1", "x": 0, "y": 0, "width": 1280, "height": 800,
                 "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": _scale}]
if _scale != 1:
    _screen_list.append({"name": "HDMI-A-1", "x": 1280, "y": 0, "width": 1280, "height": 800,
                         "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": 1})
json.dump({"screens": _screen_list}, _screens)
_screens.close()
os.environ["QT_QPA_PLATFORM"] = "offscreen:configfile=" + _screens.name
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import QEvent, QObject, Property, QPoint, QPointF, QTimer, QUrl, Qt, QtMsgType, Signal, Slot, qInstallMessageHandler
from PySide6.QtGui import QGuiApplication, QKeyEvent, QWheelEvent, QWindow
from PySide6.QtTest import QTest
from PySide6.QtNetwork import QNetworkProxy, QNetworkProxyFactory, QNetworkProxyQuery
from PySide6.QtQml import QQmlApplicationEngine, QmlAnonymous, QmlAttached, QmlElement, QmlUncreatable

TAGS = {
    QtMsgType.QtDebugMsg: "D",
    QtMsgType.QtInfoMsg: "I",
    QtMsgType.QtWarningMsg: "W",
    QtMsgType.QtCriticalMsg: "C",
    QtMsgType.QtFatalMsg: "F",
}


def handler(mode, context, message):
    source = (context.file or "").split("/")[-1]
    print(f"{TAGS[mode]}|{source}:{context.line}|{message}", flush=True)


QML_IMPORT_NAME = "Quickshell.Wayland"
QML_IMPORT_MAJOR_VERSION = 1


EXCLUSIVE = 1  # WlrKeyboardFocus.Exclusive


class Compositor(QObject):
    """What the stand-ins need from Hyprland and from a real pointer. Visible
    to every QML file as `HarnessCompositor` (a context property)."""
    exclusiveKeyboardTaken = Signal()

    # A real left click: press and release through the window, so handlers,
    # grabs and focus see what a person's click would give them.
    @Slot(QObject, float, float)
    def click(self, window, x, y):
        if not isinstance(window, QWindow):
            print("E|click|not a window: " + str(window), flush=True)
            return
        QTest.mouseClick(window, Qt.LeftButton, Qt.NoModifier, QPoint(round(x), round(y)))

    # Two clicks as fast as a person's double click.
    @Slot(QObject, float, float)
    def doubleClick(self, window, x, y):
        if not isinstance(window, QWindow):
            print("E|doubleClick|not a window: " + str(window), flush=True)
            return
        point = QPoint(round(x), round(y))
        QTest.mouseClick(window, Qt.LeftButton, Qt.NoModifier, point)
        QTest.mouseDClick(window, Qt.LeftButton, Qt.NoModifier, point)

    # A press, a way in four steps and the release.
    @Slot(QObject, float, float, float, float)
    def drag(self, window, x, y, by_x, by_y):
        if not isinstance(window, QWindow):
            print("E|drag|not a window: " + str(window), flush=True)
            return
        QTest.mousePress(window, Qt.LeftButton, Qt.NoModifier, QPoint(round(x), round(y)))
        for step in range(1, 5):
            QTest.mouseMove(window, QPoint(round(x + by_x * step / 4), round(y + by_y * step / 4)), 10)
        QTest.mouseRelease(window, Qt.LeftButton, Qt.NoModifier, QPoint(round(x + by_x), round(y + by_y)))

    # Real key presses into the window's focused item.
    @Slot(QObject, str)
    def type(self, window, text):
        if not isinstance(window, QWindow):
            print("E|type|not a window: " + str(window), flush=True)
            return
        for char in text:
            key = Qt.Key(ord(char.upper())) if char.isalnum() else Qt.Key_Space if char == " " else Qt.Key_unknown
            for kind in (QEvent.KeyPress, QEvent.KeyRelease):
                QGuiApplication.sendEvent(window, QKeyEvent(kind, key, Qt.NoModifier, char))


    @Slot(QObject, float, float)
    def move(self, window, x, y):
        if isinstance(window, QWindow):
            QTest.mouseMove(window, QPoint(round(x), round(y)))

    # A wheel or a touchpad: 120 is one notch of a wheel, a touchpad sends less.
    @Slot(QObject, float, float, int)
    def wheel(self, window, x, y, dy):
        if not isinstance(window, QWindow):
            print("E|wheel|not a window: " + str(window), flush=True)
            return
        point = QPointF(x, y)
        QGuiApplication.sendEvent(window, QWheelEvent(
            point, QPointF(window.mapToGlobal(point)), QPoint(0, 0), QPoint(0, dy),
            Qt.NoButton, Qt.NoModifier, Qt.NoScrollPhase, False))

    # One key by its name: "Escape", "Up", "Enter".
    @Slot(QObject, str)
    def key(self, window, name):
        if not isinstance(window, QWindow):
            print("E|key|not a window: " + str(window), flush=True)
            return
        QTest.keyClick(window, getattr(Qt.Key, "Key_" + name))


compositor = Compositor()


@QmlAnonymous
class LayershellAttached(QObject):
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._layer = 2
        self._focus = 0
        self._namespace = ""

    def _get_layer(self):
        return self._layer

    def _set_layer(self, value):
        self._layer = value
        self.changed.emit()

    def _get_focus(self):
        return self._focus

    def _set_focus(self, value):
        # Hyprland ends every focus grab when a layer surface turns exclusive
        # keyboard on (LayerSurface.cpp, onCommit: setGrab(nullptr)). The real
        # change reaches the compositor with the window's next commit.
        turns_exclusive = value == EXCLUSIVE and self._focus != EXCLUSIVE
        self._focus = value
        self.changed.emit()
        if turns_exclusive:
            QTimer.singleShot(0, compositor.exclusiveKeyboardTaken.emit)

    def _get_namespace(self):
        return self._namespace

    def _set_namespace(self, value):
        self._namespace = value
        self.changed.emit()

    layer = Property(int, _get_layer, _set_layer, notify=changed)
    keyboardFocus = Property(int, _get_focus, _set_focus, notify=changed)
    namespace = Property(str, _get_namespace, _set_namespace, notify=changed)


@QmlElement
@QmlUncreatable("WlrLayershell only has attached properties.")
@QmlAttached(LayershellAttached)
class WlrLayershell(QObject):
    @staticmethod
    def qmlAttachedProperties(self, owner):
        return LayershellAttached(owner)


# A test must never reach the internet (the weather popup fetches when it opens).
class OfflineProxyFactory(QNetworkProxyFactory):
    def queryProxy(self, query=QNetworkProxyQuery()):
        if query.peerHostName() in ("127.0.0.1", "localhost"):
            return [QNetworkProxy(QNetworkProxy.NoProxy)]
        return [QNetworkProxy(QNetworkProxy.HttpProxy, "127.0.0.1", 9)]


qInstallMessageHandler(handler)
app = QGuiApplication(sys.argv)
_proxy_factory = OfflineProxyFactory()
QNetworkProxyFactory.setApplicationProxyFactory(_proxy_factory)

engine = QQmlApplicationEngine()
engine.rootContext().setContextProperty("HarnessCompositor", compositor)
engine.addImportPath(sys.argv[1])
engine.warnings.connect(lambda errors: [print("W|engine|" + e.toString(), flush=True) for e in errors])
engine.load(QUrl.fromLocalFile(sys.argv[2]))

if not engine.rootObjects():
    print("E|load|the driver did not load", flush=True)
    sys.exit(3)

engine.rootObjects()[0].finished.connect(app.quit)

_flips = {"n": 0}


def _flip_scale():
    _flips["n"] += 1
    target = app.screens()[_flips["n"] % len(app.screens())]
    for window in app.topLevelWindows():
        window.setScreen(target)


if _scale != 1:
    _flipper = QTimer()
    _flipper.timeout.connect(_flip_scale)
    _flipper.start(int(os.environ.get("SHELL_TEST_FLIP_MS", "130")))
QTimer.singleShot(int(float(sys.argv[3]) * 1000), lambda: (print("E|timeout|", flush=True), app.exit(4)))
code = app.exec()
os.unlink(_screens.name)
sys.exit(code)
