# PyInstaller: everything in one file. Run windows/stage.py first.
from PyInstaller.utils.hooks import collect_all, collect_submodules

datas = [("build/shell", "shell"), ("qml", "qml"), ("dynoshell.ico", ".")]
binaries, hidden = [], collect_submodules("dynowin") + ["PySide6.QtQuick", "PySide6.QtMultimedia", "PySide6.QtSvg", "PySide6.QtNetwork"]
for name in ("winrt", "pyvda", "pycaw", "comtypes"):
    d, b, h = collect_all(name)
    datas += d
    binaries += b
    hidden += h

a = Analysis(["__main__.py"], pathex=["."], datas=datas, binaries=binaries, hiddenimports=hidden, excludes=["tkinter", "dynowin.fake"])

# Parts of Qt that the shell never opens; they are most of the size.
DROP = ("webengine", "quick3d", "qt63d", "qt6graphs", "qt6charts", "datavis", "qt6pdf", "virtualkeyboard", "designer", "quicktimeline", "qt6sensors", "qt6location",
        "qt6positioning", "remoteobjects", "scxml", "texttospeech", "qt6test", "opengl32sw", "labsstylekit", "fluentwinui3", "imagine", "universal", "material", "fusion")
keep = lambda entry: not any(word in entry[0].replace("\\", "/").lower().split("pyside6/")[-1] for word in DROP) or "pyside6" not in entry[0].lower()
a.binaries = [e for e in a.binaries if keep(e)]
a.datas = [e for e in a.datas if keep(e) and "translations" not in e[0].lower()]

exe = EXE(PYZ(a.pure), a.scripts, a.binaries, a.datas, name="DynoShell", icon="dynoshell.ico", console=False, upx=False)
