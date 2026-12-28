"""DynoShell on Windows: one program, nothing to install."""
from __future__ import annotations

import faulthandler
import json
import os
import sys
import time
from pathlib import Path

os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
# Qt asks for the next frame when the monitor says so. After Windows was locked, a window that was there before may never hear from it again
# and stands still for good (Qt 6.12, qdxgivsyncservice.cpp: only a new frame would connect it anew). Timed by Qt itself it goes on.
os.environ.setdefault("QT_D3D_NO_VBLANK_THREAD", "1")
os.environ.setdefault("QT_QUICK_FLICKABLE_WHEEL_DECELERATION", "5000")

from PySide6.QtCore import QTimer, QUrl, QtMsgType, qInstallMessageHandler  # noqa: E402
from PySide6.QtGui import QAction, QFont, QIcon, QSurfaceFormat  # noqa: E402
from PySide6.QtNetwork import QLocalServer, QLocalSocket  # noqa: E402
from PySide6.QtQml import QQmlComponent, QQmlEngine  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon  # noqa: E402

from . import commands, layershell, paths, procs  # noqa: E402
from .native import Native, Pictures  # noqa: E402

FROZEN = getattr(sys, "frozen", False)
BASE = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parents[1]))
SHELL = BASE / "shell" if FROZEN else BASE / "build" / "shell"
NAME = "DynoShell-" + os.environ.get("USERNAME", os.environ.get("USER", "me"))


class Log:
    """What went wrong, for a bug report: %LOCALAPPDATA%\\DynoShell\\log.txt."""

    def __init__(self):
        self.file = open(paths.STATE / "log.txt", "w", encoding="utf-8", errors="replace", buffering=1)
        self.screen = sys.__stdout__

    def write(self, text):
        self.file.write(text)
        if self.screen:
            try:
                self.screen.write(text)
                self.screen.flush()
            except (OSError, UnicodeError):
                pass

    def flush(self):
        self.file.flush()


def said(mode, context, message):
    tag = {QtMsgType.QtDebugMsg: "D", QtMsgType.QtInfoMsg: "I", QtMsgType.QtWarningMsg: "W"}.get(mode, "E")
    print(f"{tag}|{(context.file or '').split('/')[-1]}:{context.line}|{message}", flush=True)


def already_running(words) -> bool:
    socket = QLocalSocket()
    socket.connectToServer(NAME)
    if not socket.waitForConnected(300):
        return socket.error() == QLocalSocket.LocalSocketError.SocketAccessError  # it runs as administrator
    socket.write(" ".join(words or ["island", "settings"]).encode())
    socket.waitForBytesWritten(1000)
    return True


def only_one(words) -> bool:
    """Two of them would each have an Island and a lock screen, and take the keyboard from each other. One that still starts does not answer
    yet, so the answer alone is not enough; versions up to 1.3 only answer."""
    win = commands.win
    if win.claim(NAME):
        return not already_running(words)
    if already_running(words):
        return False
    return win.claim(NAME, 10)  # it still starts, or it is just closing


def first_settings():
    file, done = paths.CONFIG / "dynoshell" / "settings.json", paths.STATE / "lock-screen-on"
    if not file.exists():
        file.write_text(json.dumps({"osLogoId": "windows"}), encoding="utf-8")
    elif not done.exists():
        # The first versions had no lock screen of their own and turned it off here.
        try:
            now = json.loads(file.read_text(encoding="utf-8"))
            now["lockScreenEnabled"] = True
            part = file.with_name(file.name + ".part")
            part.write_text(json.dumps(now, ensure_ascii=False, indent=2), encoding="utf-8")
            os.replace(part, file)
        except (OSError, ValueError, TypeError) as error:
            print("W|settings|", error)
    done.touch()


def main(argv=None):
    argv = list(sys.argv if argv is None else argv)
    form = QSurfaceFormat()
    form.setAlphaBufferSize(8)
    QSurfaceFormat.setDefaultFormat(form)
    QQuickWindow.setDefaultAlphaBuffer(True)
    app = QApplication(argv[:1])
    app.setApplicationName("DynoShell")
    app.setQuitOnLastWindowClosed(False)
    testing = "--test" in argv
    words = [a for a in argv[1:] if not a.startswith("--")]
    if not testing and not only_one(words):
        return 0

    # Only now: a second start must not empty the log of the first.
    sys.stdout = sys.stderr = Log()
    faulthandler.enable(sys.stdout.file)
    qInstallMessageHandler(said)
    first_settings()
    native = Native(SHELL)
    commands.native = native
    procs.router = commands.router
    layershell.native = native
    engine = QQmlEngine()
    engine.rootContext().setContextProperty("Native", native)
    engine.rootContext().setContextProperty("SecondLock", native.lock)
    engine.addImageProvider("dyno", Pictures(native))
    engine.addImportPath(str(BASE / "qml"))
    engine.warnings.connect(lambda errors: [print("W|engine|" + e.toString()) for e in errors])
    engine.setOutputWarningsToStandardError(False)
    if paths.IS_WINDOWS:
        QFont.insertSubstitution("sans-serif", "Segoe UI Variable Text")
        QFont.insertSubstitutions("sans-serif", ["Segoe UI"])
        QFont.insertSubstitutions("monospace", ["Cascadia Mono", "Consolas"])
        app.setFont(QFont("Segoe UI"))
    component = QQmlComponent(engine, QUrl.fromLocalFile(str(SHELL / "shell.qml")))
    root = component.create()
    if root is None:
        print("E|load|" + component.errorString())
        return 3

    server = QLocalServer()
    QLocalServer.removeServer(NAME)
    server.listen(NAME)

    def visitor():
        socket = server.nextPendingConnection()

        def read():
            parts = bytes(socket.readAll()).decode(errors="replace").split()
            print("[app] told:", *parts)
            if parts == ["quit"]:
                app.quit()
            elif len(parts) >= 2:
                native.ask(*parts)
        socket.readyRead.connect(read)
    server.newConnection.connect(visitor)

    tray = QSystemTrayIcon(QIcon(str(BASE / "dynoshell.ico")), app)
    menu = QMenu()
    for label, act in (("Control Centre", lambda: native.ask("island", "toggle", "control-centre")), ("Settings", lambda: native.ask("island", "settings"))):
        menu.addAction(label, act)
    startup = QAction("Start with Windows", menu, checkable=True, checked=commands.win.starts_with_windows())
    startup.toggled.connect(lambda on: commands.win.start_with_windows(on, sys.executable))
    menu.addAction(startup)
    menu.addAction("Check for updates", lambda: [native.ask("updates", "show"), native.ask("updates", "check")])
    menu.addSeparator()
    menu.addAction("Quit DynoShell", app.quit)
    tray.setContextMenu(menu)
    tray.setToolTip("DynoShell")
    tray.show()

    native.start()
    if paths.IS_WINDOWS:
        from . import hotkeys, system
        native.system = system.System(native)
        keys = hotkeys.Hotkeys(app, native)
        app.installNativeEventFilter(keys)
        keys.register()
    if testing:
        from . import selftest
        faulthandler.dump_traceback_later(75, repeat=True, file=sys.stdout.file)
        runner = selftest.Runner(app, engine, native, root)
        QTimer.singleShot(1500, runner.start)
    app.aboutToQuit.connect(native.close)
    code = app.exec()
    native.close()
    if testing:
        code = runner.code
    tray.hide()
    sys.stdout.flush()
    # At once: threads may still wait for an answer of Windows, and Qt must not be taken apart below them.
    os._exit(code)


if __name__ == "__main__":
    sys.exit(main())
