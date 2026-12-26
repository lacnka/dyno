"""Records three seconds of the screen with the same code as the program."""
import faulthandler
import os
import sys
import tempfile
from pathlib import Path

from PySide6.QtCore import QTimer
from PySide6.QtWidgets import QApplication

faulthandler.enable()
from dynowin.native import Native  # noqa: E402

app = QApplication([])
native = Native(Path("."))
file = Path(tempfile.mkdtemp()) / "film.mp4"
print("start:", repr(native.record_start(str(file), False)), flush=True)
QTimer.singleShot(3000, lambda: (print("stop", flush=True), native.record_stop()))
QTimer.singleShot(6000, app.quit)
app.exec()
size = file.stat().st_size if file.exists() else 0
print("film:", size, native.record_problem, flush=True)
sys.stdout.flush()
os._exit(0 if size > 5000 else 1)
