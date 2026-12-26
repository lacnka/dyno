"""Media, notifications, Bluetooth and the radios: what only the WinRT calls of Windows give, on one thread of their own."""
from __future__ import annotations

import asyncio
import threading
import time
import traceback


class System:
    def __init__(self, native):
        self.native = native
        self.loop = asyncio.new_event_loop()
        self.sessions = None
        self.listener = None
        self.seen = {}
        self.watcher = None
        self.found = {}
        self.radios = []
        self.art_for = ""
        self.art_number = 0
        threading.Thread(target=self._run, daemon=True).start()

    def _run(self):
        asyncio.set_event_loop(self.loop)
        for name, every in (("media", 1.0), ("notifications", 1.0), ("bluetooth", 4.0)):
            self.loop.create_task(self._again(name, getattr(self, "_" + name), every))
        self.loop.run_forever()

    async def _again(self, name, look, every):
        failed = 0
        while True:
            try:
                await look()
                failed = 0
            except Exception as error:
                failed += 1
                if failed == 1:
                    print(f"[system] {name}: {type(error).__name__}: {error}")
            await asyncio.sleep(every * min(30, 1 + failed * 3))

    def ask(self, name, *args):
        async def job():
            try:
                await getattr(self, "do_" + name)(*args)
            except Exception:
                traceback.print_exc()
        asyncio.run_coroutine_threadsafe(job(), self.loop)

    # -- media
    async def _media(self):
        from winrt.windows.media.control import GlobalSystemMediaTransportControlsSessionManager as Manager
        from winrt.windows.media.control import GlobalSystemMediaTransportControlsSessionPlaybackStatus as Status
        if self.sessions is None:
            self.sessions = await Manager.request_async()
        session = self.sessions.get_current_session()
        if session is None:
            self.native.news("media", {})
            return
        info, playback, line = await session.try_get_media_properties_async(), session.get_playback_info(), session.get_timeline_properties()
        if info is None or playback is None or not (info.title or info.artist):
            self.native.news("media", {})
            return
        key = "\n".join((session.source_app_user_model_id, info.title or "", info.artist or "", info.album_title or ""))
        if key != self.art_for:
            art = await self._art(info.thumbnail)
            # Some players send the picture a moment after the title.
            if art or self.art_for.startswith("?" + key):
                self.art_for = key
            else:
                self.art_for = "?" + key
            if art != self.native.art:
                self.native.art = art
                self.art_number += 1
        playing = playback.playback_status == Status.PLAYING
        can = playback.controls
        length = (line.end_time - line.start_time).total_seconds() if line else 0
        position = line.position.total_seconds() if line else 0
        since = line.last_updated_time.timestamp() if line and line.last_updated_time.year > 2000 else time.time()
        now = {"app": session.source_app_user_model_id, "title": info.title or "", "artist": info.artist or "", "album": info.album_title or "",
               "art": f"image://dyno/art/{self.art_number}" if self.native.art else "", "playing": playing, "canNext": can.is_next_enabled, "canPrevious": can.is_previous_enabled,
               "canToggle": can.is_play_pause_toggle_enabled or can.is_play_enabled or can.is_pause_enabled, "length": length, "position": position, "at": round(since * 1000)}
        self.native.news("media", now)

    async def _art(self, reference):
        if reference is None:
            return b""
        from winrt.windows.storage.streams import Buffer, InputStreamOptions
        try:
            stream = await reference.open_read_async()
            if stream.size == 0 or stream.size > 20_000_000:
                return b""
            buffer = Buffer(stream.size)
            await stream.read_async(buffer, buffer.capacity, InputStreamOptions.READ_AHEAD)
            return bytes(buffer)
        except OSError:
            return b""

    async def do_media_key(self, what):
        session = self.sessions.get_current_session() if self.sessions else None
        if session is None:
            return
        await {"next": session.try_skip_next_async, "previous": session.try_skip_previous_async, "toggle": session.try_toggle_play_pause_async}[what]()
        await asyncio.sleep(0.15)
        await self._media()

    # -- notifications of the other apps
    async def _notifications(self):
        from winrt.windows.ui.notifications import KnownNotificationBindings, NotificationKinds
        from winrt.windows.ui.notifications.management import UserNotificationListener, UserNotificationListenerAccessStatus as Access
        if not self.native.notices_ready:
            return
        first = self.listener is None
        if first:
            listener = UserNotificationListener.current
            if await listener.request_access_async() != Access.ALLOWED:
                raise PermissionError("Windows does not let DynoShell read notifications (Settings > Privacy & security > Notifications).")
            self.listener = listener
        now = {n.id: n for n in await self.listener.get_notifications_async(NotificationKinds.TOAST)}
        for number in [n for n in self.seen if n not in now]:
            del self.seen[number]
            self.native.notificationRemoved.emit(number)
        for number, note in now.items():
            if number in self.seen:
                continue
            app_id = app = ""
            try:
                app, app_id = note.app_info.display_info.display_name, note.app_info.app_user_model_id
            except OSError:
                pass
            self.seen[number] = app_id
            # Those from before DynoShell started stay with Windows.
            if first:
                continue
            binding = note.notification.visual.get_binding(KnownNotificationBindings.toast_generic)
            words = [t.text for t in binding.get_text_elements()] if binding else []
            if any(words):
                actions = [{"identifier": "default", "text": "Open"}] if app_id else []
                self.native.notify(words[0], "\n".join(words[1:]), app or "Windows", 1, actions, "app:" + app_id if app_id else "", number)

    async def do_notification_open(self, number):
        if self.seen.get(number):
            self.native.launch(self.seen[number])

    async def do_notification_remove(self, number):
        if number in self.seen and self.listener is not None:
            del self.seen[number]
            self.listener.remove_notification(number)

    # -- bluetooth and radios
    async def _bluetooth(self):
        from winrt.windows.devices.bluetooth import BluetoothConnectionStatus, BluetoothDevice
        from winrt.windows.devices.enumeration import DeviceInformation
        from winrt.windows.devices.radios import Radio, RadioKind, RadioState
        if not self.radios:
            self.radios = list(await Radio.get_radios_async())
        radio = next((r for r in self.radios if r.kind == RadioKind.BLUETOOTH), None)
        if radio is None:
            self.radios = []
            self.native.news("bluetooth", {"present": False, "enabled": False, "devices": []})
            return
        devices = []
        if radio.state == RadioState.ON:
            for paired in (True, False):
                if not paired and self.watcher is None:
                    continue
                many = await DeviceInformation.find_all_async_aqs_filter(BluetoothDevice.get_device_selector_from_pairing_state(paired)) if paired else list(self.found.values())
                for d in many:
                    if not d.name or any(x["address"] == d.id for x in devices):
                        continue
                    connected = False
                    if paired:
                        device = await BluetoothDevice.from_id_async(d.id)
                        connected = device is not None and device.connection_status == BluetoothConnectionStatus.CONNECTED
                    devices.append({"address": d.id, "name": d.name, "paired": paired, "connected": connected, "icon": "", "pairFailed": False})
        self.native.news("bluetooth", {"present": True, "enabled": radio.state == RadioState.ON, "name": radio.name, "devices": devices})

    async def do_radio(self, kind, on):
        from winrt.windows.devices.radios import Radio, RadioKind, RadioState
        await Radio.request_access_async()
        for radio in await Radio.get_radios_async():
            if radio.kind == (RadioKind.WI_FI if kind == "wifi" else RadioKind.BLUETOOTH):
                await radio.set_state_async(RadioState.ON if on else RadioState.OFF)
        await self._bluetooth()

    async def do_bluetooth_scan(self, on):
        from winrt.windows.devices.bluetooth import BluetoothDevice
        from winrt.windows.devices.enumeration import DeviceInformation
        if self.watcher is not None:
            self.watcher.stop()
            self.watcher = None
            self.found = {}
        if on:
            self.watcher = DeviceInformation.create_watcher_aqs_filter(BluetoothDevice.get_device_selector_from_pairing_state(False))
            self.watcher.add_added(lambda _, d: self.found.__setitem__(d.id, d))
            self.watcher.start()

    async def do_bluetooth_pair(self, address):
        from winrt.windows.devices.enumeration import DeviceInformation
        device = await DeviceInformation.create_from_id_async(address)
        await device.pairing.pair_async()
        await self._bluetooth()

    async def do_bluetooth_forget(self, address):
        from winrt.windows.devices.enumeration import DeviceInformation
        device = await DeviceInformation.create_from_id_async(address)
        await device.pairing.unpair_async()
        await self._bluetooth()
