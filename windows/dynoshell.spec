# PyInstaller: everything in one file. Run windows/stage.py first.
from PyInstaller.utils.hooks import collect_all, collect_submodules

datas = [("build/shell", "shell"), ("qml", "qml"), ("dynoshell.ico", ".")]
binaries, hidden = [], collect_submodules("dynowin") + ["PySide6.QtQuick", "PySide6.QtMultimedia", "PySide6.QtSvg", "PySide6.QtNetwork"]
hidden += ["pyvda." + n for n in ("_version", "build", "com_base", "com_defns", "const", "pyvda", "utils", "winstring")]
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

# Room for deep calls in the threads of Qt and of the video encoders: the program's own 1 MB is too little.
import pefile
from pathlib import Path

path = Path(DISTPATH) / "DynoShell.exe"
data = bytearray(path.read_bytes())
pe = pefile.PE(data=bytes(data), fast_load=True)
at = pe.OPTIONAL_HEADER.get_field_absolute_offset("SizeOfStackReserve")
print("stack was", pe.OPTIONAL_HEADER.SizeOfStackReserve)
data[at:at + 8] = (16 * 1024 * 1024).to_bytes(8, "little")
path.write_bytes(data)
