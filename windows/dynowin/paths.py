"""The shell writes paths as Unix does. "C:\\Users\\Me" is "/C:/Users/Me" there: absolute, and right behind "file://"."""
import os
import re
import sys
from pathlib import Path

IS_WINDOWS = sys.platform == "win32"


def to_shell(path) -> str:
    text = str(path).replace("\\", "/")
    return "/" + text if re.match(r"[A-Za-z]:", text) else text


def to_system(path: str) -> str:
    text = str(path)
    if re.match(r"/[A-Za-z]:", text):
        text = text[1:]
    return os.path.normpath(text) if IS_WINDOWS else text


HOME = Path(os.environ.get("DYNO_HOME") or Path.home())
CONFIG = Path(os.environ["APPDATA"]) if IS_WINDOWS and not os.environ.get("DYNO_HOME") else HOME / ".config"
STATE = (Path(os.environ["LOCALAPPDATA"]) if IS_WINDOWS and not os.environ.get("DYNO_HOME") else HOME / ".local/state") / "DynoShell"
STATE.mkdir(parents=True, exist_ok=True)
(CONFIG / "dynoshell").mkdir(parents=True, exist_ok=True)
