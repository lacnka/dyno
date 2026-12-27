"""Calls each part of win.py on a real Windows. What a machine does not have (sound, Wi-Fi, a battery) is allowed to be missing, not to crash."""
import sys
import time
import traceback

from dynowin import win

failed = 0


def check(name, act, ok=lambda value: True):
    global failed
    start = time.time()
    try:
        value = act()
        good = ok(value)
    except Exception:
        value, good = traceback.format_exc(limit=3), False
    failed += not good
    print("ok  " if good else "FAIL", f"{name} ({time.time() - start:.2f} s):", str(value)[:300], flush=True)
    return value if good else None


apps = check("apps", win.apps, lambda a: len(a) > 5 and all(x["name"] for x in a))
if apps:
    pictures = check("app icons", lambda: [bool(win.app_icon(a["id"], 96)) for a in apps[:12]], lambda many: sum(many) >= len(many) / 2)
check("windows", win.windows, lambda w: isinstance(w, list))
check("foreground", win.foreground)
check("fullscreen", win.is_fullscreen, lambda v: v is False)
check("desktops", win.desktops, lambda d: d[1] >= 1 and d[0])
check("desktops by pyvda", win.desktops_work)
check("battery", win.battery, lambda b: "present" in b)
check("power mode", win.power_mode, lambda m: m in (0, 1, 2))
check("idle", win.idle_seconds, lambda s: s >= 0)
check("backlight", win.panel_brightness)
check("monitors on a cable", win.cable_brightness)
check("Windows is not locked", win.session_locked, lambda v: v is False)
check("wallpaper", win.wallpaper)
check("account picture", win.account_picture)
check("wifi", lambda: win.Wifi().state(), lambda w: "networks" in w)
check("cable", win.wired)
check("internet", win.internet, lambda v: v in (1, 4))
check("metered", win.metered, lambda v: v in (True, False))
check("layouts", win.layouts, lambda v: len(v[0]) > 0)
check("names", lambda: (win.system_name(), win.system_build(), win.cpu_name(), win.gpu_name(), win.full_name()), lambda v: v[0].startswith("Windows"))
check("microphone in use", win.microphone_in_use, lambda v: isinstance(v, list))
check("start with Windows", lambda: (win.start_with_windows(True, r"C:\x.exe"), win.starts_with_windows(), win.start_with_windows(False, ""), win.starts_with_windows()), lambda v: v[1] and not v[3])
check("dark", lambda: (win.set_dark(True), win.set_dark(False)))


def sound():
    import comtypes
    comtypes.CoInitialize()
    return [d["description"] for d in win.devices("sink")], win.default_volume() is not None, win.streams()


try:
    print("note sound:", sound())
except Exception as error:
    print("note sound (this machine has none):", type(error).__name__, error)


def winrt_parts():
    import winrt.windows.devices.bluetooth, winrt.windows.devices.power, winrt.windows.devices.radios  # noqa: E401
    import winrt.windows.media.control as media, winrt.windows.ui.notifications as notes  # noqa: E401
    import winrt.windows.ui.notifications.management as listen
    from winrt.windows.devices.enumeration import DeviceInformation
    names = {DeviceInformation: ["create_watcher_aqs_filter", "find_all_async_aqs_filter", "create_from_id_async"],
             media.GlobalSystemMediaTransportControlsSession: ["try_toggle_play_pause_async", "try_get_media_properties_async"],
             listen.UserNotificationListener: ["get_notifications_async", "request_access_async", "remove_notification"], notes.KnownNotificationBindings: []}
    missing = [n for thing, wanted in names.items() for n in wanted if not hasattr(thing, n)]
    from winrt.windows.devices.power import Battery
    return missing, [n for n in dir(Battery.aggregate_battery.get_report()) if not n.startswith("_")], notes.KnownNotificationBindings.toast_generic


check("winrt", winrt_parts, lambda v: not v[0] and v[2] == "ToastGeneric")
sys.exit(1 if failed else 0)
