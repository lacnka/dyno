"""Stands in for win.py where the shell is worked on (Linux): enough to see every part of it."""
import os
import subprocess

NO_WINDOW = 0
_state = {"volume": .42, "mute": 0, "brightness": 70}


class _Volume:
    def GetMasterVolumeLevelScalar(self): return _state["volume"]
    def SetMasterVolumeLevelScalar(self, v, _): _state["volume"] = v
    def GetMute(self): return _state["mute"]
    def SetMute(self, v, _): _state["mute"] = v


class _Device:
    id = "{0.0.0}.{speakers}"
    EndpointVolume = _Volume()


def _default(kind): return _Device()
def _name_of(i): return "dev_speakers"
def default_volume(kind="sink"): return _Volume()
def devices(kind): return [{"index": 0, "name": "dev_speakers", "description": "Speakers" if kind == "sink" else "Microphone", "mute": False, "volume": {"front-left": {"value_percent": "42%"}}, "ports": [], "properties": {}}]
def device_named(kind, name): return _Device()
def set_default_device(kind, name): return True
def streams(): return [{"index": 1, "sink": 0, "mute": False, "corked": False, "volume": {"front-left": {"value_percent": "80%"}}, "properties": {"application.name": "Spotify"}}]
def set_stream(pid, percent=None, mute=None): pass
def microphone_in_use(): return []
def panel_brightness(): return _state["brightness"]
def set_panel_brightness(v): _state["brightness"] = v; return True
def cable_brightness(): return []
def set_cable_brightness(a, b): return True
def set_warmth(k, g=1): return True
def battery(): return {"present": True, "onBattery": True, "percentage": .76, "state": 2, "timeToEmpty": 9000, "energy": 38, "energyCapacity": 50, "health": 91, "changeRate": -9.5}
def power_mode(): return 1
def set_power_mode(m): return True
def power(a): return True
def claim(name, wait=0): return True
def lock(): print("[fake] Windows locks")
def session_locked(): return False
def wallpaper(): return os.environ.get("DYNO_WALLPAPER", "")
def account_picture(): return ""
def keep_over(ours): pass
def screens_off(): pass
def keep_awake(on): pass
def idle_seconds(): return 0
def wired(): return {"present": False}
def internet(): return 4
def metered(): return False
def layouts(): return [(1, "us", "English (US)")], 0
def use_layout(i): pass
def set_wallpaper(p, f): return True
def set_dark(d): pass
def starts_with_windows(): return False
def start_with_windows(on, program): pass
def system_name(): return "Windows 11"
def system_build(): return "24H2 (26100)"
def cpu_name(): return "Test CPU"
def gpu_name(): return "Test GPU"
def full_name(): return "Someone"
def windows(): return [{"hwnd": 0xa1, "title": "Inbox", "app": "Mail", "x": 0, "y": 0, "w": 800, "h": 600, "hidden": False, "maximised": False}, {"hwnd": 0xa2, "title": "Song", "app": "Spotify", "x": 0, "y": 0, "w": 800, "h": 600, "hidden": True, "maximised": False}]
def foreground(): return 0xa1
def is_fullscreen(): return False
def window_action(h, w): print("[fake] window", h, w)
def desktops(): return [{"id": 1, "name": "1", "windows": 2}, {"id": 2, "name": "2", "windows": 1}], 1
def show_desktop(n): pass
def apps(): return [{"id": n, "name": n, "icon": "app:" + n, "program": n} for n in ("Calculator", "Discord", "Firefox", "Mail", "Notepad", "Photos", "Settings", "Spotify", "Steam", "Terminal")]
def launch(i): print("[fake] launch", i)
def app_icon(i, s): return None
def buttons_down(): return False
def set_style(*a): pass
def set_above(*a): return "asked"
def slipped(h): return ""
def take_focus(h): pass
def give_focus(h): pass
def round_corners(h): pass
def reserve_top(*a): pass
def release_all(): pass


class Wifi:
    def state(self): return {"present": True, "enabled": True, "name": "Wi-Fi", "connected": True, "networks": [
        {"name": "Home", "connected": True, "known": True, "signal": .82, "security": 6, "connecting": False, "failed": 0},
        {"name": "Cafe", "connected": False, "known": False, "signal": .5, "security": 0, "connecting": False, "failed": 0}]}
    def scan(self): pass
    def connect(self, n, p): return True
    def disconnect(self): pass
    def forget(self, n): pass


class KeyGuard:
    alive = 0
    works = True
    def pause(self, on): pass
    def stop(self): pass
