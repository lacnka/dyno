"""Quickshell.Io's Process, StdioCollector and SplitParser. A command never reaches a shell here: the
router in commands.py answers it with what Windows offers."""
from __future__ import annotations

import os
import traceback
from concurrent.futures import ThreadPoolExecutor

from PySide6.QtCore import ClassInfo, Property, QObject, Signal, Slot
from PySide6.QtQml import QJSValue, QmlElement

QML_IMPORT_NAME = "Quickshell.Io"
QML_IMPORT_MAJOR_VERSION = 1

POOL = ThreadPoolExecutor(max_workers=24, thread_name_prefix="command")
TRACE = bool(os.environ.get("DYNO_TRACE"))
router = None  # set by app.py: (command, Run) -> None


def plain(value):
    return value.toVariant() if isinstance(value, QJSValue) else value


class Missing(Exception):
    """No such program: the shell turns that one feature off."""


class Run(QObject):
    """One run of a command. A handler gets it to stream lines (`line`) or to be told to stop."""
    lineOut = Signal(str)
    done = Signal(int, str, str)
    gone = Signal()

    def __init__(self, command):
        super().__init__()
        self.command = command
        self.stdin = ""
        self.stopped = False
        self.signal_number = 0
        self.on_stop = []
        self.ended = False

    def line(self, text):
        if not self.stopped:
            self.lineOut.emit(text)

    def finish(self, code=0, out="", err=""):
        if not self.ended:
            self.ended = True
            self.done.emit(code, out, err)

    def missing(self):
        if not self.ended:
            self.ended = True
            self.gone.emit()

    def stop(self, number=15):
        self.stopped = True
        self.signal_number = number
        for hook in self.on_stop:
            hook()


@QmlElement
class StdioCollector(QObject):
    textChanged = Signal()
    streamFinished = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._text = ""

    def _get(self):
        return self._text

    def put(self, text):
        self._text = text
        self.textChanged.emit()
        self.streamFinished.emit()

    text = Property(str, _get, notify=textChanged)


@QmlElement
class SplitParser(QObject):
    read = Signal(str, arguments=["data"])
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._marker = "\n"

    def _get(self):
        return self._marker

    def _set(self, value):
        self._marker = value
        self.changed.emit()

    def put(self, text):
        # An empty marker: everything as it comes.
        for part in text.split(self._marker) if self._marker else [text]:
            if part:
                self.read.emit(part)

    splitMarker = Property(str, _get, _set, notify=changed)


@QmlElement
class Process(QObject):
    commandChanged = Signal()
    runningChanged = Signal()
    otherChanged = Signal()
    exited = Signal(int, int, arguments=["exitCode", "exitStatus"])
    started = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._command = []
        self._wanted = False
        self._run = None
        self._environment = None
        self._stdout = None
        self._stderr = None
        self._stdin = False

    # -- properties
    def _get_command(self):
        return self._command

    def _set_command(self, value):
        self._command = [str(x) for x in (plain(value) or [])]
        self.commandChanged.emit()
        self._start()

    def _get_running(self):
        return self._wanted

    def _set_running(self, value):
        if value == self._wanted:
            return
        self._wanted = value
        if value:
            self.runningChanged.emit()
            self._start()
        elif self._run is not None:
            self._run.stop(15)
            run = self._run
            # As a program that ends on SIGTERM.
            run.finish(0 if run.ended else 15)
        else:
            self.runningChanged.emit()

    def _start(self):
        if not self._wanted or self._run is not None or not self._command:
            return
        run = Run(list(self._command))
        self._run = run
        run.done.connect(lambda code, out, err: self._end(run, code, out, err))
        run.gone.connect(lambda: self._end(run, None, "", ""))
        run.lineOut.connect(lambda text: self._line(run, text))
        self.started.emit()
        if not self._stdin:
            self._launch(run)

    def _launch(self, run):
        if TRACE:
            print("RUN", repr(run.command)[:400], flush=True)

        def job():
            try:
                router(run.command, run)
            except Missing:
                if TRACE:
                    print("MISSING", repr(run.command)[:300], flush=True)
                run.missing()
            except Exception as error:  # a handler never takes the shell down
                if type(error).__name__ != "COMError":  # such as a computer without a sound card
                    traceback.print_exc()
                run.finish(1, "", str(error))
        POOL.submit(job)

    def _line(self, run, text):
        if run is self._run and self._stdout is not None:
            self._stdout.put(text)

    def _end(self, run, code, out, err):
        if run is not self._run:
            return
        self._run = None
        for sink, text in ((self._stdout, out), (self._stderr, err)):
            if isinstance(sink, StdioCollector):
                sink.put(text)
            elif sink is not None and text:
                sink.put(text)
        self._wanted = False
        if code is not None:
            self.exited.emit(code, 0)
        if not self._wanted:
            self.runningChanged.emit()

    @Slot(str)
    def write(self, text):
        if self._run is not None:
            self._run.stdin += text

    # The method has the slot's own name: PySide looks it up by that and otherwise calls itself for ever.
    @Slot(int)
    def signal(self, number):
        if self._run is not None:
            self._run.stop(number)

    @Slot()
    def startDetached(self):
        detached(self._command)

    def _get_env(self):
        return self._environment

    def _set_env(self, value):
        self._environment = plain(value)
        self.otherChanged.emit()

    def _get_out(self):
        return self._stdout

    def _set_out(self, value):
        self._stdout = value
        self.otherChanged.emit()

    def _get_err(self):
        return self._stderr

    def _set_err(self, value):
        self._stderr = value
        self.otherChanged.emit()

    def _get_in(self):
        return self._stdin

    def _set_in(self, value):
        was = self._stdin
        self._stdin = value
        self.otherChanged.emit()
        # Closing standard input is what starts a program that reads all of it.
        if was and not value and self._run is not None:
            self._launch(self._run)

    command = Property("QVariant", _get_command, _set_command, notify=commandChanged)
    running = Property(bool, _get_running, _set_running, notify=runningChanged)
    environment = Property("QVariant", _get_env, _set_env, notify=otherChanged)
    stdout = Property(QObject, _get_out, _set_out, notify=otherChanged)
    stderr = Property(QObject, _get_err, _set_err, notify=otherChanged)
    stdinEnabled = Property(bool, _get_in, _set_in, notify=otherChanged)


_detached = set()


def detached(command):
    command = [str(x) for x in (plain(command) or [])]
    if not command:
        return
    run = Run(command)
    _detached.add(run)
    if TRACE:
        print("DETACHED", repr(command)[:400], flush=True)

    def job():
        try:
            router(command, run)
        except Missing:
            print("[dyno] no Windows answer for", repr(command)[:200], flush=True)
        except Exception:
            traceback.print_exc()
        finally:
            _detached.discard(run)
    POOL.submit(job)
