"""What Windows knows and can do. Nothing here touches Qt; every function may run on any thread."""
from __future__ import annotations

import ctypes
import os
import re
import subprocess
import threading
import time
import sys
import winreg
from ctypes import POINTER, Structure, WINFUNCTYPE, byref, c_byte, c_int, c_long, c_ubyte, c_ulong, c_void_p, c_wchar, sizeof, wintypes

import psutil

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
gdi32 = ctypes.WinDLL("gdi32")
dwmapi = ctypes.WinDLL("dwmapi")
shell32 = ctypes.WinDLL("shell32")
HWND = wintypes.HWND
user32.GetWindowLongPtrW.restype = ctypes.c_ssize_t
user32.GetWindowLongPtrW.argtypes = [HWND, c_int]
user32.SetWindowLongPtrW.restype = ctypes.c_ssize_t
user32.SetWindowLongPtrW.argtypes = [HWND, c_int, ctypes.c_ssize_t]
user32.SetWindowPos.argtypes = [HWND, HWND, c_int, c_int, c_int, c_int, wintypes.UINT]
user32.MonitorFromWindow.restype = c_void_p
user32.MonitorFromWindow.argtypes = [HWND, wintypes.DWORD]
user32.GetMonitorInfoW.argtypes = [c_void_p, c_void_p]
user32.GetForegroundWindow.restype = HWND
user32.GetWindow.restype = HWND
user32.GetWindow.argtypes = [HWND, wintypes.UINT]
user32.PostMessageW.argtypes = [HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.ShowWindow.argtypes = [HWND, c_int]
user32.GetKeyboardLayout.restype = c_void_p
user32.GetKeyboardLayout.argtypes = [wintypes.DWORD]
user32.GetDC.restype = c_void_p
user32.GetDC.argtypes = [HWND]
user32.ReleaseDC.argtypes = [HWND, c_void_p]
gdi32.SetDeviceGammaRamp.argtypes = [c_void_p, c_void_p]
for _name in ("IsWindow", "IsHungAppWindow", "IsWindowVisible", "IsIconic", "IsZoomed", "GetWindowTextLengthW", "SetForegroundWindow", "BringWindowToTop"):
    getattr(user32, _name).argtypes = [HWND]
user32.GetWindowTextW.argtypes = [HWND, wintypes.LPWSTR, c_int]
user32.GetClassNameW.argtypes = [HWND, wintypes.LPWSTR, c_int]
user32.GetWindowRect.argtypes = [HWND, c_void_p]
user32.GetWindowThreadProcessId.argtypes = [HWND, c_void_p]
dwmapi.DwmGetWindowAttribute.argtypes = [HWND, wintypes.DWORD, c_void_p, wintypes.DWORD]
dwmapi.DwmSetWindowAttribute.argtypes = [HWND, wintypes.DWORD, c_void_p, wintypes.DWORD]
kernel32.CreateFileW.restype = c_void_p
kernel32.CreateFileW.argtypes = [wintypes.LPCWSTR, wintypes.DWORD, wintypes.DWORD, c_void_p, wintypes.DWORD, wintypes.DWORD, c_void_p]
kernel32.DeviceIoControl.argtypes = [c_void_p, wintypes.DWORD, c_void_p, wintypes.DWORD, c_void_p, wintypes.DWORD, c_void_p, c_void_p]
kernel32.CloseHandle.argtypes = [c_void_p]

NO_WINDOW = 0x08000000


def powershell(script: str, timeout: float = 30) -> str:
    """Windows' own PowerShell, for the few things without a small call. `script` never holds text from outside."""
    done = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
                           "[Console]::OutputEncoding=[Text.Encoding]::UTF8;" + script],
                          capture_output=True, timeout=timeout, creationflags=NO_WINDOW)
    return done.stdout.decode("utf-8", "replace")


# =================================
# DYNOSHELL'S OWN WINDOWS
# =================================

GWL_EXSTYLE = -20
EX_TOPMOST, EX_TRANSPARENT, EX_TOOLWINDOW, EX_LAYERED, EX_NOACTIVATE = 0x8, 0x20, 0x80, 0x80000, 0x08000000
SWP = 0x1 | 0x2 | 0x10  # no size, no move, no activate


def set_style(hwnd: int, click_through: bool, takes_keyboard: bool) -> None:
    old = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
    new = old | EX_TOOLWINDOW | EX_LAYERED
    new = new | EX_TRANSPARENT if click_through else new & ~EX_TRANSPARENT
    new = new & ~EX_NOACTIVATE if takes_keyboard else new | EX_NOACTIVATE
    if new != old:
        user32.SetWindowLongPtrW(hwnd, GWL_EXSTYLE, new)


def slipped(hwnd: int) -> str:
    """Why a window that was put above the apps is not there ("" when it is). Windows now and then loses it after a fullscreen app."""
    if not user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & EX_TOPMOST:
        return "not topmost"
    over = hwnd
    for _ in range(500):
        over = user32.GetWindow(over, 3)  # the next one above
        if not over:
            break
        if not user32.GetWindowLongPtrW(over, GWL_EXSTYLE) & EX_TOPMOST and is_app(over):
            return "below an app"
    return ""


def set_above(hwnd: int, above: bool) -> str:
    """Puts a window above the apps, or below them. Says what it took, "" when nothing did."""
    if not above:
        user32.SetWindowPos(hwnd, HWND(-2), 0, 0, 0, 0, SWP)
        user32.SetWindowPos(hwnd, HWND(1), 0, 0, 0, 0, SWP)
        return "below"
    if user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & EX_TOPMOST:
        user32.SetWindowPos(hwnd, HWND(-2), 0, 0, 0, 0, SWP)  # else it is taken for done and stays where it is

    def raised():
        user32.SetWindowPos(hwnd, HWND(-1), 0, 0, 0, 0, SWP)
        return not slipped(hwnd)

    if raised():
        return "asked"
    # Windows sometimes does nothing here while another program is in front. Sharing that program's input helps.
    other = user32.GetForegroundWindow()
    mine, front = kernel32.GetCurrentThreadId(), user32.GetWindowThreadProcessId(other, None)
    if front and not user32.IsHungAppWindow(other) and front != mine and user32.AttachThreadInput(mine, front, True):
        try:
            if raised():
                return "shared input"
        finally:
            user32.AttachThreadInput(mine, front, False)
    # A key that no keyboard has: nobody hears it, and the last input is ours.
    user32.keybd_event(0xE8, 0, 0, 0)
    user32.keybd_event(0xE8, 0, 2, 0)
    if raised():
        return "own input"
    # Shown anew.
    user32.ShowWindow(hwnd, 0)
    done = raised()
    user32.ShowWindow(hwnd, 8)
    return "shown anew" if done and not slipped(hwnd) else ""


def take_focus(hwnd: int) -> None:
    """Windows gives the focus only to who had the last input; a pressed Alt counts as that."""
    if user32.GetForegroundWindow() == hwnd:
        return
    if not user32.SetForegroundWindow(hwnd):
        user32.keybd_event(0x12, 0, 0, 0)
        user32.keybd_event(0x12, 0, 2, 0)
        user32.SetForegroundWindow(hwnd)


def give_focus(hwnd: int) -> None:
    if hwnd and user32.IsWindow(hwnd):
        user32.SetForegroundWindow(hwnd)


def round_corners(hwnd: int) -> None:
    value = c_int(2)
    dwmapi.DwmSetWindowAttribute(hwnd, 33, byref(value), 4)


def keep_over(ours: list[int]) -> None:
    """Puts these windows on top again when another one is above them."""
    for hwnd in ours:
        over = hwnd
        for _ in range(500):
            over = user32.GetWindow(over, 3)
            if not over:
                break
            if over not in ours and user32.IsWindowVisible(over):
                user32.SetWindowPos(hwnd, HWND(0 if user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & EX_TOPMOST else -1), 0, 0, 0, 0, SWP)
                break


class KBDLLHOOKSTRUCT(Structure):
    _fields_ = [("vk", wintypes.DWORD), ("scan", wintypes.DWORD), ("flags", wintypes.DWORD), ("time", wintypes.DWORD), ("extra", ctypes.c_size_t)]


KEYPROC = WINFUNCTYPE(ctypes.c_ssize_t, c_int, wintypes.WPARAM, wintypes.LPARAM)
user32.SetWindowsHookExW.restype = c_void_p
user32.SetWindowsHookExW.argtypes = [c_int, KEYPROC, c_void_p, wintypes.DWORD]
user32.CallNextHookEx.restype = ctypes.c_ssize_t
user32.CallNextHookEx.argtypes = [c_void_p, c_int, wintypes.WPARAM, wintypes.LPARAM]
user32.UnhookWindowsHookEx.argtypes = [c_void_p]
kernel32.GetModuleHandleW.restype = c_void_p
kernel32.GetModuleHandleW.argtypes = [wintypes.LPCWSTR]


class KeyGuard:
    """While DynoShell's lock screen is up: no Start menu, no Alt+Tab, no Alt+F4. It looks only for those keys and keeps nothing.
    Ctrl+Alt+Del and Win+L always work. When the program hangs, every key goes through again."""

    def __init__(self):
        self.alive = time.monotonic()
        self.thread = 0
        self.ended = False
        self.win_held = False
        self.paused = False
        self.works = False
        threading.Thread(target=self._run, daemon=True).start()

    def _run(self):
        self.thread = kernel32.GetCurrentThreadId()
        called = KEYPROC(self._key)
        hook = user32.SetWindowsHookExW(13, called, kernel32.GetModuleHandleW(None), 0)
        self.works = bool(hook)
        if not hook:
            print("[lock] the keys that leave a window could not be held back:", ctypes.get_last_error())
            return
        msg = wintypes.MSG()
        while not self.ended and user32.GetMessageW(byref(msg), None, 0, 0) > 0:
            pass
        user32.UnhookWindowsHookEx(hook)

    def _key(self, code, what, data):
        if code == 0 and not self.paused and time.monotonic() - self.alive < 3:
            key = KBDLLHOOKSTRUCT.from_address(data)
            up, alt = bool(key.flags & 0x80), bool(key.flags & 0x20)
            if key.vk in (0x5B, 0x5C):
                self.win_held = not up
                return 1
            if self.win_held and key.vk == 0x4C and not up:
                user32.LockWorkStation()
                return 1
            if self.win_held or alt and key.vk in (0x09, 0x1B, 0x20, 0x73) or key.vk == 0x1B and user32.GetAsyncKeyState(0x11) & 0x8000:
                if not up:
                    return 1
        return user32.CallNextHookEx(None, code, what, data)

    def pause(self, on):
        """While Windows is locked. The key that locked it may never be seen to go up."""
        self.paused, self.win_held = on, False

    def stop(self):
        self.ended = True
        if self.thread:
            user32.PostThreadMessageW(self.thread, 0x12, 0, 0)


def buttons_down() -> bool:
    return any(user32.GetAsyncKeyState(key) & 0x8000 for key in (1, 2, 4))


class APPBARDATA(Structure):
    _fields_ = [("cbSize", wintypes.DWORD), ("hWnd", HWND), ("uCallbackMessage", wintypes.UINT), ("uEdge", wintypes.UINT),
                ("rc", wintypes.RECT), ("lParam", wintypes.LPARAM)]


_bars: dict[int, int] = {}


def reserve_top(hwnd: int, left: int, top: int, right: int, height: int) -> None:
    """Keeps `height` real pixels at the top free, as a taskbar does. 0 gives them back."""
    data = APPBARDATA(cbSize=sizeof(APPBARDATA), hWnd=hwnd, uCallbackMessage=0x8001, uEdge=1)
    if height <= 0:
        if _bars.pop(hwnd, None) is not None:
            shell32.SHAppBarMessage(1, byref(data))
        return
    if _bars.get(hwnd) == height:
        return
    if hwnd not in _bars:
        shell32.SHAppBarMessage(0, byref(data))
    _bars[hwnd] = height
    data.rc = wintypes.RECT(left, top, right, top + height)
    shell32.SHAppBarMessage(2, byref(data))
    data.rc.bottom = data.rc.top + height
    shell32.SHAppBarMessage(3, byref(data))


def release_all() -> None:
    for hwnd in list(_bars):
        reserve_top(hwnd, 0, 0, 0, 0)


# =================================
# OTHER WINDOWS
# =================================

class MONITORINFO(Structure):
    _fields_ = [("cbSize", wintypes.DWORD), ("rcMonitor", wintypes.RECT), ("rcWork", wintypes.RECT), ("dwFlags", wintypes.DWORD)]


def monitor_of(hwnd: int) -> MONITORINFO:
    info = MONITORINFO(cbSize=sizeof(MONITORINFO))
    user32.GetMonitorInfoW(user32.MonitorFromWindow(hwnd, 2), byref(info))
    return info


EnumProc = WINFUNCTYPE(wintypes.BOOL, HWND, wintypes.LPARAM)
_programs: dict[int, str] = {}
_order: list[int] = []
SHELL_CLASSES = {"Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow"}


def program_of(hwnd: int) -> str:
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, byref(pid))
    if pid.value not in _programs:
        try:
            _programs[pid.value] = re.sub(r"\.exe$", "", psutil.Process(pid.value).name(), flags=re.I)
        except psutil.Error:
            return "app"
    return _programs[pid.value]


def is_app(hwnd: int) -> bool:
    """A window of another app that the user can see: no menu, no hidden one, nothing of Windows itself."""
    if not user32.IsWindowVisible(hwnd) or user32.GetWindow(hwnd, 4):
        return False
    if user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE) & EX_TOOLWINDOW or user32.GetWindowTextLengthW(hwnd) == 0:
        return False
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, byref(pid))
    if pid.value == os.getpid():
        return False
    cloaked = c_int()
    dwmapi.DwmGetWindowAttribute(hwnd, 14, byref(cloaked), 4)
    if cloaked.value:
        return False
    name = ctypes.create_unicode_buffer(256)
    user32.GetClassNameW(hwnd, name, 256)
    return name.value not in SHELL_CLASSES


def windows() -> list[dict]:
    found = []

    def look(hwnd, _):
        if not is_app(hwnd):
            return True
        title = ctypes.create_unicode_buffer(512)
        user32.GetWindowTextW(hwnd, title, 512)
        rect = wintypes.RECT()
        user32.GetWindowRect(hwnd, byref(rect))
        found.append({"hwnd": int(hwnd), "title": title.value, "app": program_of(hwnd), "x": rect.left, "y": rect.top,
                      "w": rect.right - rect.left, "h": rect.bottom - rect.top, "hidden": bool(user32.IsIconic(hwnd)),
                      "maximised": bool(user32.IsZoomed(hwnd))})
        return True

    user32.EnumWindows(EnumProc(look), 0)
    return found


def foreground() -> int:
    """The window with the keyboard. The lock screen of Windows is none to go back to: it is put to sleep afterwards."""
    hwnd = int(user32.GetForegroundWindow() or 0)
    return 0 if hwnd and program_of(hwnd) == "LockApp" else hwnd


def is_fullscreen() -> bool:
    hwnd = user32.GetForegroundWindow()
    if not hwnd:
        return False
    name = ctypes.create_unicode_buffer(256)
    user32.GetClassNameW(hwnd, name, 256)
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, byref(pid))
    if name.value in SHELL_CLASSES or pid.value == os.getpid():
        return False
    # With a taskbar that hides itself, a maximised app is as big as the screen too. It still has its frame; a game or a film has none.
    if user32.IsZoomed(hwnd) and user32.GetWindowLongPtrW(hwnd, -16) & 0x00040000:  # GWL_STYLE, WS_THICKFRAME
        return False
    rect, screen = wintypes.RECT(), monitor_of(hwnd).rcMonitor
    user32.GetWindowRect(hwnd, byref(rect))
    return rect.left <= screen.left and rect.top <= screen.top and rect.right >= screen.right and rect.bottom >= screen.bottom


PLACES = {"left": (0, 0, .5, 1), "right": (.5, 0, .5, 1), "top": (0, 0, 1, .5), "bottom": (0, .5, 1, .5), "centre": (.2, .1, .6, .8),
          "top-left": (0, 0, .5, .5), "top-right": (.5, 0, .5, .5), "bottom-left": (0, .5, .5, .5), "bottom-right": (.5, .5, .5, .5), "all": (0, 0, 1, 1)}


def window_action(hwnd: int, what: str) -> None:
    if not user32.IsWindow(hwnd):
        return
    if what == "close":
        user32.PostMessageW(hwnd, 0x10, 0, 0)
    elif what == "minimise":
        user32.ShowWindow(hwnd, 6)
    elif what in ("restore", "focus", "front"):
        if user32.IsIconic(hwnd):
            user32.ShowWindow(hwnd, 9)
        take_focus(hwnd)
    elif what in ("maximised", "fullscreen") or what == "maximise" and not user32.IsZoomed(hwnd):
        user32.ShowWindow(hwnd, 3)
    elif what in ("tiled", "floating", "maximise", "unfullscreen"):
        user32.ShowWindow(hwnd, 9)
    elif what in ("pin", "unpin"):
        user32.SetWindowPos(hwnd, HWND(-1 if what == "pin" else -2), 0, 0, 0, 0, SWP)
    elif what.startswith("place:") and what[6:] in PLACES:
        x, y, w, h = PLACES[what[6:]]
        area = monitor_of(hwnd).rcWork
        wide, high = area.right - area.left, area.bottom - area.top
        user32.ShowWindow(hwnd, 9)
        user32.SetWindowPos(hwnd, None, area.left + int(x * wide), area.top + int(y * high), int(w * wide), int(h * high), 0x14)
        take_focus(hwnd)
    elif what.startswith("workspace:"):
        try:
            import_pyvda()
            from pyvda import AppView, get_virtual_desktops
            AppView(hwnd).move(get_virtual_desktops()[int(what[10:]) - 1])
        except Exception as error:
            print("[windows] could not move to another desktop:", error)
    elif what == "screen:next":
        for key in (0x5B, 0x10, 0x27):
            user32.keybd_event(key, 0, 1 if key != 0x10 else 0, 0)
        for key in (0x27, 0x10, 0x5B):
            user32.keybd_event(key, 0, 3 if key != 0x10 else 2, 0)


def desktops_work() -> bool:
    try:
        import_pyvda()
        from pyvda import get_virtual_desktops
        return bool(get_virtual_desktops())
    except Exception as error:
        print("[desktops]", type(error).__name__, error)
        return False


def import_pyvda() -> None:
    """pyvda refuses a Windows whose name is not a number, such as the server that the tests run on."""
    import platform
    if "pyvda" not in sys.modules and not platform.release().isdigit():
        platform.release = lambda: "11"


def desktops() -> tuple[list[dict], int]:
    """The virtual desktops with how many windows each has, and the one shown."""
    try:
        import_pyvda()
        from pyvda import VirtualDesktop, get_apps_by_z_order, get_virtual_desktops
        count: dict[int, int] = {}
        for app in get_apps_by_z_order(switcher_windows=True, current_desktop=False):
            try:
                number = app.desktop.number
            except Exception:
                continue
            count[number] = count.get(number, 0) + 1
        return [{"id": d.number, "name": str(d.number), "windows": count.get(d.number, 0)} for d in get_virtual_desktops()], VirtualDesktop.current().number
    except Exception:
        return [{"id": 1, "name": "1", "windows": 1}], 1


def show_desktop(number: int) -> None:
    import_pyvda()
    from pyvda import get_virtual_desktops
    get_virtual_desktops()[number - 1].go()


# =================================
# APPS
# =================================

def apps() -> list[dict]:
    """Everything in the Start menu: [{ id, name }]. `id` is what shell:AppsFolder takes."""
    out = []
    for line in powershell("Get-StartApps | ForEach-Object { $_.AppID + \"`t\" + $_.Name }", 60).splitlines():
        app_id, _, name = line.strip().partition("\t")
        if name and not re.search(r"\.(url|html?|txt|pdf|chm)$|^https?:", app_id, re.I) and not re.match(r"uninstall\b", name, re.I):
            program = re.sub(r"\.exe$", "", re.split(r"[\\/!]", app_id)[-1], flags=re.I)
            out.append({"id": app_id, "name": name, "icon": "app:" + app_id, "program": program})
    return out


def launch(app_id: str) -> None:
    os.startfile("shell:AppsFolder\\" + app_id)


class GUID(Structure):
    _fields_ = [("a", wintypes.DWORD), ("b", wintypes.WORD), ("c", wintypes.WORD), ("d", c_ubyte * 8)]

    @classmethod
    def of(cls, text: str) -> "GUID":
        import uuid
        return cls.from_buffer_copy(uuid.UUID(text).bytes_le)


class SIZE(Structure):
    _fields_ = [("w", c_long), ("h", c_long)]


class BITMAPINFOHEADER(Structure):
    _fields_ = [("biSize", wintypes.DWORD), ("biWidth", c_long), ("biHeight", c_long), ("biPlanes", wintypes.WORD), ("biBitCount", wintypes.WORD),
                ("biCompression", wintypes.DWORD), ("biSizeImage", wintypes.DWORD), ("a", c_long), ("b", c_long), ("c", wintypes.DWORD), ("d", wintypes.DWORD)]


shell32.SHCreateItemFromParsingName.argtypes = [wintypes.LPCWSTR, c_void_p, c_void_p, c_void_p]


def app_icon(app_id: str, size: int) -> tuple[bytes, int, int] | None:
    """The picture of an app as premultiplied BGRA, from the shell itself (also for Store apps)."""
    ctypes.windll.ole32.CoInitializeEx(None, 2)
    item = c_void_p()
    path = app_id if os.path.isabs(app_id) and os.path.exists(app_id) else "shell:AppsFolder\\" + app_id
    if shell32.SHCreateItemFromParsingName(path, None, byref(GUID.of("bcc18b79-ba16-442f-80c4-8a59c30c463b")), byref(item)) != 0 or not item:
        return None
    table = ctypes.cast(ctypes.cast(item, POINTER(c_void_p))[0], POINTER(c_void_p))
    bitmap = c_void_p()
    get_image = WINFUNCTYPE(c_long, c_void_p, SIZE, c_int, c_void_p)(table[3])
    result = get_image(item, SIZE(size, size), 0x4 | 0x1, byref(bitmap))
    WINFUNCTYPE(c_ulong, c_void_p)(table[2])(item)
    if result != 0 or not bitmap:
        return None
    head = BITMAPINFOHEADER(sizeof(BITMAPINFOHEADER), size, -size, 1, 32, 0)
    data = (c_ubyte * (size * size * 4))()
    dc = user32.GetDC(None)
    gdi32.GetDIBits.argtypes = [c_void_p, c_void_p, wintypes.UINT, wintypes.UINT, c_void_p, c_void_p, wintypes.UINT]
    lines = gdi32.GetDIBits(dc, bitmap, 0, size, data, byref(head), 0)
    user32.ReleaseDC(None, dc)
    gdi32.DeleteObject.argtypes = [c_void_p]
    gdi32.DeleteObject(bitmap)
    return (bytes(data), size, size) if lines else None


# =================================
# SOUND
# =================================

def _audio():
    from pycaw.pycaw import AudioUtilities
    return AudioUtilities


def _name_of(device_id: str) -> str:
    return "dev_" + re.sub(r"[^A-Za-z0-9]+", "_", device_id).strip("_")


def _level(endpoint) -> dict:
    percent = round(endpoint.GetMasterVolumeLevelScalar() * 100)
    return {"front-left": {"value_percent": f"{percent}%"}, "front-right": {"value_percent": f"{percent}%"}}


def _default(kind: str):
    tools = _audio()
    if kind == "sink":
        return tools.GetSpeakers()
    raw = tools.GetMicrophone()
    return tools.CreateDevice(raw) if raw is not None and not hasattr(raw, "EndpointVolume") else raw


def default_volume(kind: str = "sink"):
    device = _default(kind)
    return device.EndpointVolume if device is not None else None


def devices(kind: str) -> list[dict]:
    from pycaw.constants import DEVICE_STATE, EDataFlow
    flow = EDataFlow.eRender.value if kind == "sink" else EDataFlow.eCapture.value
    out = []
    for i, d in enumerate(_audio().GetAllDevices(flow, DEVICE_STATE.ACTIVE.value)):
        try:
            volume = d.EndpointVolume
            out.append({"index": i, "name": _name_of(d.id), "id": d.id, "description": d.FriendlyName, "mute": bool(volume.GetMute()),
                        "volume": _level(volume), "ports": [], "active_port": None, "channel_map": "", "balance": 0, "properties": {}})
        except Exception:
            continue
    return out


def device_named(kind: str, name: str):
    from pycaw.constants import DEVICE_STATE, EDataFlow
    flow = EDataFlow.eRender.value if kind == "sink" else EDataFlow.eCapture.value
    for d in _audio().GetAllDevices(flow, DEVICE_STATE.ACTIVE.value):
        if _name_of(d.id) == name:
            return d
    return None


def set_default_device(kind: str, name: str) -> bool:
    d = device_named(kind, name)
    if d is None:
        return False
    _audio().SetDefaultDevice(d.id)
    return True


def streams() -> list[dict]:
    out = []
    for s in _audio().GetAllSessions():
        if s.Process is None:
            continue
        try:
            volume = s.SimpleAudioVolume
            percent = round(volume.GetMasterVolume() * 100)
            out.append({"index": s.ProcessId, "sink": 0, "mute": bool(volume.GetMute()), "corked": s.State != 1,
                        "volume": {"front-left": {"value_percent": f"{percent}%"}},
                        "properties": {"application.name": re.sub(r"\.exe$", "", s.Process.name(), flags=re.I)}})
        except Exception:
            continue
    return out


def set_stream(pid: int, percent=None, mute=None) -> None:
    for s in _audio().GetAllSessions():
        if s.ProcessId == pid:
            if percent is not None:
                s.SimpleAudioVolume.SetMasterVolume(min(1.0, percent / 100), None)
            if mute is not None:
                s.SimpleAudioVolume.SetMute(int(mute), None)


def microphone_in_use() -> list[str]:
    """Windows writes down which app uses the microphone right now (the stop time is 0)."""
    using = []

    def walk(key, depth):
        for i in range(winreg.QueryInfoKey(key)[0]):
            name = winreg.EnumKey(key, i)
            with winreg.OpenKey(key, name) as sub:
                try:
                    if winreg.QueryValueEx(sub, "LastUsedTimeStop")[0] == 0 and winreg.QueryValueEx(sub, "LastUsedTimeStart")[0] != 0:
                        using.append(name.split("#")[-1])
                except OSError:
                    pass
                if depth == 0:
                    walk(sub, 1)

    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone") as key:
            walk(key, 0)
    except OSError:
        pass
    return using


# =================================
# BRIGHTNESS, NIGHT LIGHT
# =================================

def _lcd():
    handle = kernel32.CreateFileW(r"\\.\LCD", 0xC0000000, 3, None, 3, 0, None)
    return None if handle in (None, c_void_p(-1).value) else handle


def panel_brightness() -> int | None:
    handle = _lcd()
    if handle is None:
        return None
    try:
        out, size = (c_ubyte * 3)(), wintypes.DWORD()
        if not kernel32.DeviceIoControl(handle, 0x230498, None, 0, out, 3, byref(size), None):
            return None
        return int(out[1] if out[0] == 1 else out[2])
    finally:
        kernel32.CloseHandle(handle)


def set_panel_brightness(percent: int) -> bool:
    handle = _lcd()
    if handle is None:
        return False
    try:
        level, size = (c_ubyte * 3)(3, percent, percent), wintypes.DWORD()
        return bool(kernel32.DeviceIoControl(handle, 0x23049C, level, 3, None, 0, byref(size), None))
    finally:
        kernel32.CloseHandle(handle)


class PHYSICAL_MONITOR(Structure):
    _fields_ = [("handle", c_void_p), ("name", c_wchar * 128)]


_ddc_lock = threading.Lock()


def each_monitor(act) -> list:
    """act(number, handle) for each monitor that listens on its cable."""
    dxva2 = ctypes.WinDLL("dxva2")
    dxva2.GetNumberOfPhysicalMonitorsFromHMONITOR.argtypes = [c_void_p, c_void_p]
    dxva2.GetPhysicalMonitorsFromHMONITOR.argtypes = [c_void_p, wintypes.DWORD, c_void_p]
    dxva2.DestroyPhysicalMonitors.argtypes = [wintypes.DWORD, c_void_p]
    dxva2.GetMonitorBrightness.argtypes = [c_void_p, c_void_p, c_void_p, c_void_p]
    dxva2.SetMonitorBrightness.argtypes = [c_void_p, wintypes.DWORD]
    handles, results = [], []
    proc = WINFUNCTYPE(c_int, c_void_p, c_void_p, c_void_p, wintypes.LPARAM)
    user32.EnumDisplayMonitors(None, None, proc(lambda m, *_: handles.append(m) or 1), 0)
    with _ddc_lock:
        number = 0
        for monitor in handles:
            count = wintypes.DWORD()
            if not dxva2.GetNumberOfPhysicalMonitorsFromHMONITOR(monitor, byref(count)) or not count.value:
                continue
            many = (PHYSICAL_MONITOR * count.value)()
            if not dxva2.GetPhysicalMonitorsFromHMONITOR(monitor, count, many):
                continue
            for one in many:
                number += 1
                results.append(act(number, dxva2, one))
            dxva2.DestroyPhysicalMonitors(count, many)
    return results


def cable_brightness() -> list[tuple[int, str, int, int]]:
    def ask(number, dxva2, one):
        low, now, high = wintypes.DWORD(), wintypes.DWORD(), wintypes.DWORD()
        if dxva2.GetMonitorBrightness(one.handle, byref(low), byref(now), byref(high)) and high.value:
            return number, one.name, now.value, high.value
        return None
    return [r for r in each_monitor(ask) if r]


def set_cable_brightness(which: int, value: int) -> bool:
    return any(each_monitor(lambda number, dxva2, one: number == which and bool(dxva2.SetMonitorBrightness(one.handle, value))))


def set_warmth(kelvin: int, gamma: float = 1.0) -> bool:
    """A warmer screen through the gamma ramp. 6500 and 1.0: as it was."""
    import math
    t = max(1000, min(6500, kelvin)) / 100
    green = min(255, max(0, 99.4708025861 * math.log(t) - 161.1195681661)) / 255
    blue = 0 if t <= 19 else min(255, max(0, 138.5177312231 * math.log(t - 10) - 305.0447927307)) / 255
    if kelvin >= 6500:
        green = blue = 1
    ramp = (wintypes.WORD * 256 * 3)()
    for i in range(256):
        for c, part in enumerate((1, green, blue)):
            ramp[c][i] = min(65535, int(i * 257 * part * gamma))
    dc = user32.GetDC(None)
    try:
        return bool(gdi32.SetDeviceGammaRamp(dc, byref(ramp)))
    finally:
        user32.ReleaseDC(None, dc)


# =================================
# POWER
# =================================

class SYSTEM_POWER_STATUS(Structure):
    _fields_ = [("ac", c_ubyte), ("flag", c_ubyte), ("percent", c_ubyte), ("saver", c_ubyte), ("left", wintypes.DWORD), ("full", wintypes.DWORD)]


def battery() -> dict:
    s = SYSTEM_POWER_STATUS()
    kernel32.GetSystemPowerStatus(byref(s))
    if s.flag == 255 or s.flag & 128 or s.percent > 100:
        return {"present": False, "onBattery": False}
    charging = bool(s.flag & 8)
    state = 1 if charging else 4 if s.ac == 1 and s.percent >= 99 else 5 if s.ac == 1 else 2
    info = {"present": True, "onBattery": s.ac == 0, "percentage": s.percent / 100, "state": state,
            "timeToEmpty": s.left if s.left != 0xFFFFFFFF and s.ac == 0 else 0}
    try:
        from winrt.windows.devices.power import Battery
        report = Battery.aggregate_battery.get_report()
        full, design, left, rate = (report.full_charge_capacity_in_milliwatt_hours, report.design_capacity_in_milliwatt_hours,
                                    report.remaining_capacity_in_milliwatt_hours, report.charge_rate_in_milliwatts)
        if full and left is not None:
            info.update(energy=left / 1000, energyCapacity=full / 1000)
        if full and design:
            info["health"] = min(100, full / design * 100)
        if rate:
            info["changeRate"] = rate / 1000
            if rate > 0 and full and left is not None:
                info["timeToFull"] = (full - left) / rate * 3600
    except Exception:
        pass
    return info


MODES = {0: "961cc777-2547-4f9d-8174-7d86181b8a7a", 1: "00000000-0000-0000-0000-000000000000", 2: "ded574b5-45a0-4f42-8737-46345c09c238"}


def power_mode() -> int:
    guid = GUID()
    try:
        if ctypes.windll.powrprof.PowerGetEffectiveOverlayScheme(byref(guid)) == 0:
            for mode, text in MODES.items():
                if bytes(guid) == bytes(GUID.of(text)):
                    return mode
    except (AttributeError, OSError):
        pass
    return 1


def set_power_mode(mode: int) -> bool:
    try:
        return ctypes.windll.powrprof.PowerSetActiveOverlayScheme(GUID.of(MODES[mode])) == 0
    except (AttributeError, OSError):
        return False


def power(action: str) -> bool:
    if action == "suspend":
        return bool(ctypes.windll.powrprof.SetSuspendState(0, 0, 0))
    flag = {"poweroff": "/s", "reboot": "/r", "logout": "/l"}[action]
    return subprocess.run(["shutdown.exe", flag] + ([] if action == "logout" else ["/t", "0"]), creationflags=NO_WINDOW).returncode == 0


_claims: list[int] = []  # kept until the program ends; Windows gives them back, also after a crash


def claim(name: str, wait: float = 0) -> bool:
    """Whether this program is the only one with that name now. No two can hear yes."""
    if not _claims:
        kernel32.CreateMutexW.restype = c_void_p
        kernel32.CreateMutexW.argtypes = [c_void_p, wintypes.BOOL, wintypes.LPCWSTR]
        kernel32.WaitForSingleObject.argtypes = [c_void_p, wintypes.DWORD]
        handle = kernel32.CreateMutexW(None, False, "Local\\" + name)
        if not handle:
            return ctypes.get_last_error() != 5  # 5: it belongs to one that runs as administrator
        _claims.append(handle)
    return kernel32.WaitForSingleObject(_claims[0], int(wait * 1000)) in (0, 0x80)


def lock() -> None:
    user32.LockWorkStation()


class WTSINFOEX(Structure):
    _fields_ = [("level", wintypes.DWORD), ("unused", wintypes.DWORD), ("session", wintypes.ULONG), ("state", c_int), ("flags", c_long)]


def session_locked() -> bool | None:
    """Whether the lock screen of Windows is up. None: Windows does not say."""
    wts = ctypes.WinDLL("wtsapi32")
    wts.WTSQuerySessionInformationW.argtypes = [c_void_p, wintypes.DWORD, c_int, c_void_p, c_void_p]
    wts.WTSFreeMemory.argtypes = [c_void_p]
    data, size = c_void_p(), wintypes.DWORD()
    if not wts.WTSQuerySessionInformationW(None, 0xFFFFFFFF, 25, byref(data), byref(size)):
        return None
    try:
        info = WTSINFOEX.from_address(data.value)
        return {0: True, 1: False}.get(info.flags) if info.level == 1 else None
    finally:
        wts.WTSFreeMemory(data)


def wallpaper() -> str:
    path = ctypes.create_unicode_buffer(1024)
    user32.SystemParametersInfoW(0x73, 1024, path, 0)  # SPI_GETDESKWALLPAPER
    return path.value


def account_picture() -> str:
    """The picture of the Windows account."""
    try:
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList") as people:
            for i in range(winreg.QueryInfoKey(people)[0]):
                who = winreg.EnumKey(people, i)
                with winreg.OpenKey(people, who) as person:
                    home = os.path.expandvars(winreg.QueryValueEx(person, "ProfileImagePath")[0])
                if os.path.normcase(home) == os.path.normcase(os.environ.get("USERPROFILE", "")):
                    with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows\CurrentVersion\AccountPicture\Users" + "\\" + who) as pictures:
                        return winreg.QueryValueEx(pictures, "Image240")[0]
    except OSError:
        pass
    return ""


def screens_off() -> None:
    user32.PostMessageW(HWND(0xFFFF), 0x112, 0xF170, 2)


def keep_awake(on: bool) -> None:
    """Counts for the thread that calls it, for as long as that lives."""
    kernel32.SetThreadExecutionState(0x80000003 if on else 0x80000000)


class LASTINPUTINFO(Structure):
    _fields_ = [("cbSize", wintypes.UINT), ("dwTime", wintypes.DWORD)]


def idle_seconds() -> float:
    info = LASTINPUTINFO(cbSize=sizeof(LASTINPUTINFO))
    user32.GetLastInputInfo(byref(info))
    return ((kernel32.GetTickCount() - info.dwTime) & 0xFFFFFFFF) / 1000


# =================================
# WI-FI (wlanapi, as the Windows settings do it)
# =================================

class SSID(Structure):
    _fields_ = [("length", c_ulong), ("text", c_ubyte * 32)]

    def __str__(self):
        return bytes(self.text[:self.length]).decode("utf-8", "replace")


class INTERFACE(Structure):
    _fields_ = [("guid", GUID), ("description", c_wchar * 256), ("state", c_int)]


class NETWORK(Structure):
    _fields_ = [("profile", c_wchar * 256), ("ssid", SSID), ("bss", c_int), ("bssids", c_ulong), ("connectable", c_int), ("reason", c_ulong),
                ("phys", c_ulong), ("phy", c_int * 8), ("more", c_int), ("quality", c_ulong), ("secured", c_int), ("auth", c_int), ("cipher", c_int),
                ("flags", wintypes.DWORD), ("reserved", wintypes.DWORD)]


class CONNECT(Structure):
    _fields_ = [("mode", c_int), ("profile", wintypes.LPCWSTR), ("ssid", POINTER(SSID)), ("bssids", c_void_p), ("bss", c_int), ("flags", wintypes.DWORD)]


AUTH = {1: 0, 2: 1, 3: 5, 4: 4, 6: 7, 7: 6, 8: 9, 9: 8, 10: 10}  # DOT11_AUTH_ALGORITHM -> WifiSecurityType


class Wifi:
    def __init__(self):
        self.api = ctypes.WinDLL("wlanapi")
        self.handle = wintypes.HANDLE()
        version = wintypes.DWORD()
        self.ok = self.api.WlanOpenHandle(2, None, byref(version), byref(self.handle)) == 0
        self.api.WlanFreeMemory.argtypes = [c_void_p]
        self.wanted = ("", 0.0)

    def interface(self) -> INTERFACE | None:
        if not self.ok:
            return None
        found = c_void_p()
        if self.api.WlanEnumInterfaces(self.handle, None, byref(found)) != 0:
            return None
        count = ctypes.cast(found, POINTER(c_ulong))[0]
        item = INTERFACE.from_buffer_copy(ctypes.string_at(found.value + 8, sizeof(INTERFACE))) if count else None
        self.api.WlanFreeMemory(found)
        return item

    def state(self) -> dict:
        item = self.interface()
        if item is None:
            return {"present": False, "enabled": False, "networks": []}
        found, best = c_void_p(), {}
        if self.api.WlanGetAvailableNetworkList(self.handle, byref(item.guid), 0, None, byref(found)) == 0:
            count = ctypes.cast(found, POINTER(c_ulong))[0]
            for i in range(count):
                n = NETWORK.from_buffer_copy(ctypes.string_at(found.value + 8 + i * sizeof(NETWORK), sizeof(NETWORK)))
                name = str(n.ssid)
                if not name:
                    continue
                now = {"name": name, "connected": bool(n.flags & 1), "known": bool(n.flags & 2) or bool(n.profile), "signal": n.quality / 100,
                       "security": AUTH.get(n.auth, 6) if n.secured else 0, "connecting": False, "failed": 0}
                old = best.get(name)
                if old:
                    now = {**(now if now["signal"] > old["signal"] else old), "connected": now["connected"] or old["connected"], "known": now["known"] or old["known"]}
                best[name] = now
            self.api.WlanFreeMemory(found)
        name, since = self.wanted
        if name in best and not best[name]["connected"]:
            if time.time() - since < 20:
                best[name]["connecting"] = True
            else:
                best[name]["failed"] = 2
                self.wanted = ("", 0.0)
        elif name:
            self.wanted = ("", 0.0)
        return {"present": True, "enabled": item.state != 0, "name": item.description, "connected": item.state == 1, "networks": list(best.values())}

    def scan(self) -> None:
        item = self.interface()
        if item:
            self.api.WlanScan(self.handle, byref(item.guid), None, None, None)

    def connect(self, name: str, password: str) -> bool:
        from xml.sax.saxutils import escape
        item = self.interface()
        if item is None:
            return False
        network = next((n for n in self.state()["networks"] if n["name"] == name), None)
        if password or network and network["security"] in (0, 10) and not network["known"]:
            kind = network["security"] if network else 6
            auth, cipher = {0: ("open", "none"), 10: ("OWE", "AES"), 8: ("WPA3SAE", "AES"), 4: ("WPAPSK", "TKIP")}.get(kind, ("WPA2PSK", "AES"))
            key = f"<sharedKey><keyType>passPhrase</keyType><protected>false</protected><keyMaterial>{escape(password)}</keyMaterial></sharedKey>" if password else ""
            profile = (f'<?xml version="1.0"?><WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1"><name>{escape(name)}</name>'
                       f"<SSIDConfig><SSID><hex>{name.encode().hex().upper()}</hex><name>{escape(name)}</name></SSID></SSIDConfig><connectionType>ESS</connectionType>"
                       f"<connectionMode>auto</connectionMode><MSM><security><authEncryption><authentication>{auth}</authentication><encryption>{cipher}</encryption>"
                       f"<useOneX>false</useOneX></authEncryption>{key}</security></MSM></WLANProfile>")
            reason = wintypes.DWORD()
            if self.api.WlanSetProfile(self.handle, byref(item.guid), 0, ctypes.c_wchar_p(profile), None, 1, None, byref(reason)) != 0:
                return False
        self.wanted = (name, time.time())
        how = CONNECT(0, name, None, None, 1, 0)
        return self.api.WlanConnect(self.handle, byref(item.guid), byref(how), None) == 0

    def disconnect(self) -> None:
        item = self.interface()
        if item:
            self.api.WlanDisconnect(self.handle, byref(item.guid), None)

    def forget(self, name: str) -> None:
        item = self.interface()
        if item:
            self.api.WlanDeleteProfile(self.handle, byref(item.guid), ctypes.c_wchar_p(name), None)


def wired() -> dict:
    stats, addresses = psutil.net_if_stats(), psutil.net_if_addrs()
    for name, s in stats.items():
        if re.match(r"ethernet", name, re.I) and "virtual" not in name.lower():
            mac = next((a.address for a in addresses.get(name, []) if a.family == psutil.AF_LINK), "")
            return {"present": True, "name": name, "connected": s.isup, "speed": s.speed, "address": mac.replace("-", ":")}
    return {"present": False}


def internet() -> int:
    """NetworkConnectivity: 1 none, 3 limited, 4 full."""
    flags = wintypes.DWORD()
    if not ctypes.windll.wininet.InternetGetConnectedState(byref(flags), 0):
        return 1
    return 4


def metered() -> bool:
    """A connection that costs by the megabyte, or that the person marked so in Windows."""
    try:
        from winrt.windows.networking.connectivity import NetworkCostType, NetworkInformation
        profile = NetworkInformation.get_internet_connection_profile()
        return profile is not None and profile.get_connection_cost().network_cost_type in (NetworkCostType.FIXED, NetworkCostType.VARIABLE)
    except Exception as error:
        print("[update] metered or not:", type(error).__name__, error)
        return False


# =================================
# KEYBOARD LAYOUTS
# =================================

LANGUAGES = {0x409: ("us", "", "English (US)"), 0x809: ("gb", "", "English (UK)"), 0x407: ("de", "", "German"), 0x807: ("ch", "", "German (Switzerland)"),
             0x40C: ("fr", "", "French"), 0x40A: ("es", "", "Spanish"), 0xC0A: ("es", "", "Spanish"), 0x80A: ("latam", "", "Spanish (Latin American)"),
             0x410: ("it", "", "Italian"), 0x416: ("br", "", "Portuguese (Brazil)"), 0x816: ("pt", "", "Portuguese"), 0x413: ("nl", "", "Dutch"),
             0x415: ("pl", "", "Polish"), 0x405: ("cz", "", "Czech"), 0x41B: ("sk", "", "Slovak"), 0x40E: ("hu", "", "Hungarian"), 0x418: ("ro", "", "Romanian"),
             0x41D: ("se", "", "Swedish"), 0x406: ("dk", "", "Danish"), 0x414: ("no", "", "Norwegian"), 0x40B: ("fi", "", "Finnish"), 0x41F: ("tr", "", "Turkish"),
             0x419: ("ru", "", "Russian"), 0x422: ("ua", "", "Ukrainian"), 0x408: ("gr", "", "Greek"), 0x411: ("jp", "", "Japanese"), 0x412: ("kr", "", "Korean"),
             0x804: ("cn", "", "Chinese"), 0x401: ("ara", "", "Arabic"), 0x40D: ("il", "", "Hebrew"), 0x421: ("us", "", "Indonesian"), 0x439: ("in", "", "Indian"),
             0x424: ("si", "", "Slovenian"), 0x41A: ("hr", "", "Croatian"), 0x402: ("bg", "", "Bulgarian"), 0x42A: ("vn", "", "Vietnamese"), 0x41E: ("th", "", "Thai")}


def layouts() -> tuple[list[tuple[int, str, str]], int]:
    """[(handle, code, name)] and which of them the window in front uses."""
    count = user32.GetKeyboardLayoutList(0, None)
    many = (c_void_p * max(1, count))()
    user32.GetKeyboardLayoutList(count, many)
    out = [(int(h or 0), *(LANGUAGES.get((h or 0) & 0xFFFF, ("us", "", "Keyboard"))[i] for i in (0, 2))) for h in many]
    thread = user32.GetWindowThreadProcessId(user32.GetForegroundWindow(), None)
    now = user32.GetKeyboardLayout(thread) or 0
    return out, next((i for i, o in enumerate(out) if o[0] == now), 0)


def use_layout(index: int) -> None:
    out, _ = layouts()
    if 0 <= index < len(out):
        user32.PostMessageW(user32.GetForegroundWindow(), 0x50, 0, out[index][0])


# =================================
# THE REST
# =================================

def set_wallpaper(path: str, fill: str) -> bool:
    style, tile = {"fill": ("10", "0"), "fit": ("6", "0"), "stretch": ("2", "0"), "centre": ("0", "0"), "center": ("0", "0"), "tile": ("0", "1")}.get(fill, ("10", "0"))
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Control Panel\Desktop", 0, winreg.KEY_SET_VALUE) as key:
        winreg.SetValueEx(key, "WallpaperStyle", 0, winreg.REG_SZ, style)
        winreg.SetValueEx(key, "TileWallpaper", 0, winreg.REG_SZ, tile)
    return bool(user32.SystemParametersInfoW(20, 0, ctypes.c_wchar_p(path), 3))


def set_dark(dark: bool) -> None:
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize") as key:
        for name in ("AppsUseLightTheme", "SystemUsesLightTheme"):
            winreg.SetValueEx(key, name, 0, winreg.REG_DWORD, 0 if dark else 1)
    user32.SendNotifyMessageW(HWND(0xFFFF), 0x1A, 0, ctypes.c_wchar_p("ImmersiveColorSet"))


RUN_KEY = r"Software\Microsoft\Windows\CurrentVersion\Run"


def starts_with_windows() -> bool:
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY) as key:
            return bool(winreg.QueryValueEx(key, "DynoShell")[0])
    except OSError:
        return False


def start_with_windows(on: bool, program: str) -> None:
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, RUN_KEY) as key:
        if on:
            winreg.SetValueEx(key, "DynoShell", 0, winreg.REG_SZ, f'"{program}"')
        else:
            try:
                winreg.DeleteValue(key, "DynoShell")
            except OSError:
                pass


def system_name() -> str:
    build = int(winreg.QueryValueEx(winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows NT\CurrentVersion"), "CurrentBuild")[0])
    return "Windows 11" if build >= 22000 else "Windows 10"


def system_build() -> str:
    key = winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows NT\CurrentVersion")
    try:
        return winreg.QueryValueEx(key, "DisplayVersion")[0] + " (" + winreg.QueryValueEx(key, "CurrentBuild")[0] + ")"
    except OSError:
        return winreg.QueryValueEx(key, "CurrentBuild")[0]


def cpu_name() -> str:
    with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"HARDWARE\DESCRIPTION\System\CentralProcessor\0") as key:
        return winreg.QueryValueEx(key, "ProcessorNameString")[0].strip()


class DISPLAY_DEVICE(Structure):
    _fields_ = [("cb", wintypes.DWORD), ("name", c_wchar * 32), ("text", c_wchar * 128), ("flags", wintypes.DWORD), ("id", c_wchar * 128), ("key", c_wchar * 128)]


def gpu_name() -> str:
    d, i = DISPLAY_DEVICE(cb=sizeof(DISPLAY_DEVICE)), 0
    while user32.EnumDisplayDevicesW(None, i, byref(d), 0):
        if d.flags & 4:
            return d.text
        i += 1
    return "Unavailable"


def full_name() -> str:
    size = wintypes.DWORD(256)
    text = ctypes.create_unicode_buffer(256)
    return text.value if ctypes.windll.secur32.GetUserNameExW(3, text, byref(size)) else os.environ.get("USERNAME", "")
