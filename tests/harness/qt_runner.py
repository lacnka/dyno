"""Runs the generated Harness.qml headlessly. Executed by run.py with a Python
that has PySide6 installed. usage: qt_runner.py <import-path> <qml-file> <timeout-seconds>"""
import os
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import QTimer, QUrl, QtMsgType, qInstallMessageHandler
from PySide6.QtCore import QPoint, QPointF, Qt
from PySide6.QtGui import QGuiApplication, QWheelEvent
from PySide6.QtTest import QTest
from PySide6.QtNetwork import QNetworkProxy, QNetworkProxyFactory, QNetworkProxyQuery
from PySide6.QtQuick import QQuickView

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


qInstallMessageHandler(handler)
app = QGuiApplication(sys.argv)

# The Weather popup fetches from a public API when it opens. A test must never
# reach the internet, so route every non-loopback request to a closed local
# port: it then fails immediately and locally, like a machine that is offline.
# Loopback stays open for the local servers used by service tests.
class OfflineProxyFactory(QNetworkProxyFactory):
    def queryProxy(self, query=QNetworkProxyQuery()):
        if query.peerHostName() in ("127.0.0.1", "localhost"):
            return [QNetworkProxy(QNetworkProxy.NoProxy)]
        return [QNetworkProxy(QNetworkProxy.HttpProxy, "127.0.0.1", 9)]


_proxy_factory = OfflineProxyFactory()
QNetworkProxyFactory.setApplicationProxyFactory(_proxy_factory)
view = QQuickView()
view.engine().addImportPath(sys.argv[1])
view.setSource(QUrl.fromLocalFile(sys.argv[2]))

if view.status() != QQuickView.Status.Ready:
    for error in view.errors():
        print("E|load|" + error.toString(), flush=True)
    sys.exit(3)

view.show()
view.rootObject().finished.connect(app.quit)


def move_pointer(x, y):
    QTest.mouseMove(view, QPoint(int(x), int(y)))


def click_at(x, y):
    QTest.mouseClick(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, QPoint(int(x), int(y)))


def drag_from_to(x1, y1, x2, y2):
    """A real press, a few moves and a release, as a hand dragging."""
    start = QPoint(int(x1), int(y1))
    QTest.mousePress(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, start)
    steps = 8
    for step in range(1, steps + 1):
        x = int(x1 + (x2 - x1) * step / steps)
        y = int(y1 + (y2 - y1) * step / steps)
        QTest.mouseMove(view, QPoint(x, y), 15)
    QTest.mouseRelease(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, QPoint(int(x2), int(y2)), 15)


_wheel_clock = 1000


def wheel_at(x, y, dy):
    """One mouse-wheel notch (dy = 120 scrolls up, -120 down) at a point."""
    point = QPointF(x, y)
    event = QWheelEvent(point, view.mapToGlobal(point), QPoint(0, 0), QPoint(0, int(dy)),
                        Qt.MouseButton.NoButton, Qt.KeyboardModifier.NoModifier,
                        Qt.ScrollPhase.NoScrollPhase, False)
    # A real wheel event carries the time it happened; Flickable uses it.
    global _wheel_clock
    _wheel_clock += 100
    event.setTimestamp(_wheel_clock)
    QGuiApplication.sendEvent(view, event)


def press_key(key, modifiers):
    QTest.keyClick(view, Qt.Key(int(key)), Qt.KeyboardModifier(int(modifiers)))


def hold_and_press(x, y, button, modifiers):
    """A mouse button with modifier keys held, as Super and the middle button."""
    QTest.mouseClick(view, Qt.MouseButton(int(button)), Qt.KeyboardModifier(int(modifiers)), QPoint(int(x), int(y)))


def type_text(text):
    for character in text:
        QTest.keyClick(view, character)


# Only the island harness asks for a real pointer; the service tests do not.
_root = view.rootObject()
if _root.metaObject().indexOfSignal("pointerRequested(double,double)") >= 0:
    _root.pointerRequested.connect(move_pointer)
if _root.metaObject().indexOfSignal("clickRequested(double,double)") >= 0:
    _root.clickRequested.connect(click_at)
if _root.metaObject().indexOfSignal("dragRequested(double,double,double,double)") >= 0:
    _root.dragRequested.connect(drag_from_to)
if _root.metaObject().indexOfSignal("wheelRequested(double,double,double)") >= 0:
    _root.wheelRequested.connect(wheel_at)
if _root.metaObject().indexOfSignal("keyRequested(int,int)") >= 0:
    _root.keyRequested.connect(press_key)
if _root.metaObject().indexOfSignal("buttonRequested(double,double,int,int)") >= 0:
    _root.buttonRequested.connect(hold_and_press)
if _root.metaObject().indexOfSignal("typeRequested(QString)") >= 0:
    _root.typeRequested.connect(type_text)
# Out of time is a failure, not an end: what was left has not been checked.
QTimer.singleShot(int(sys.argv[3]) * 1000, lambda: (print("TIMEOUT", flush=True), print(f"out of time after {sys.argv[3]} s", file=sys.stderr, flush=True), app.exit(4)))
sys.exit(app.exec())
