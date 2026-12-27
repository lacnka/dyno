# Architecture

This describes the source as it is today. Statements about behaviour at run time were verified only as far
as [TESTING.md](TESTING.md) says.

## Project map

```text
shell.qml                     Composition root: windows, services, stored preferences
IslandSettings.qml            Design tokens; layout, motion and colour settings; the system commands
components/Island.qml         Island state: which popup is open, target size, close timing
components/island/            Surface, popup layer, hover layer, morph controller
components/idle|pill|tray|notifications|media/   What the Island and the pills beside it show
components/popup/             One file per popup, with folders for their parts
components/settings/          The Settings window; one file per page in pages/
components/lock|wallpaper|windows/   Lock screen, wallpaper, the menu of a window
components/services/          All access to the system (programs, D-Bus, Quickshell's services)
components/theme|animations/  Palettes, colour maths, motion tokens and behaviours
components/data|layout/       Pure JavaScript with unit tests
assets/                       Icons, OS logos, sounds, compiled shaders
config/                       What the installer can put into the Hyprland and Mako configs
plugins/titlebars/            The Hyprland plugin for title bars (C++)
scripts/                      Install, update, uninstall, reports, and the tools that make assets
tests/                        unit/ (Node) and harness/ (the real QML without a desktop)
```

## Composition

`shell.qml` is the composition root. It declares

- the main `PanelWindow` that hosts the `Island` (every popup, the notification centre and the notification banner
  live inside it),
- a window that only reserves the room above the app windows,
- the Settings window, an ordinary app window (`FloatingWindow`),
- **one** instance of every shared service (see [Services](#services-componentsservices)) and the `WallpaperLayer` (one
  background window per screen, only while the wallpaper is on),
- the persisted preferences (`FileView` + `JsonAdapter` writing `settings.json`),
- `panel.activePopup`: a single string naming the open popup, which is why at most one popup is open at a time.

`IslandSettings.qml` is the configuration object injected everywhere as `settings`. It contains the colour
bindings, layout/motion tokens and the definitions of the system commands the services run. Preferences
declared in `shell.qml` override matching tokens.

## The Island

| File | Responsibility |
|---|---|
| `components/Island.qml` | State machine: which module/popup is open, target geometry, close timing |
| `components/island/IslandMorphController.qml` | Animates the shared surface from its current to its target size/radius; reports completion |
| `components/island/IslandSurface.qml` | Draws the surface, input region and shadow |
| `components/island/IslandPopupLayer.qml` | One clipped viewport per popup, inside the island's window |
| `components/island/PopupViewport.qml` | One popup's clipped area below the module row; fades the content out at the start of a close; gives the popup the corners of the surface (`surfaceRadius`) only while it is shown, so closed popups, which stay loaded, do no work during a morph |
| `components/island/IslandHoverLayer.qml` | Hover/pointer tracking for the compact bar |

### Popup lifecycle

`shell.qml` owns one string, `panel.activePopup` (the module id of the open popup, or `""`), and one function that
changes it, `togglePopup(id)`: the module row, the pills, shortcuts and IPC all end there. The Island follows it in
`followActivePopup()` and keeps two references, `openPopup` and `closingPopup`, so at most one popup is open.

1. **Open:** the new popup becomes `openPopup`, a popup that was still closing is gone at once, and the close timer
   stops.
2. **Close:** the popup becomes `closingPopup` (it keeps rendering while the surface morphs back) and, if the
   pointer is outside the island, the close timer restarts.
3. **Settle:** when the morph finishes, `finishSurfaceMorph()` calls `clearSettledPopupClosingStates()`, which
   ends the closing state.

`popupSurfaceInputActive` (= any popup open or closing) keeps the input region on the popup surface.

### One description per popup

Each popup is one `IslandPopup` object in `Island.qml`: its module id, its size, gap, margin and corners. What follows
from them (how wide the surface becomes, how much smaller the popup is drawn on a low screen, how much room the window
keeps free) is worked out there once, for all popups the same way. `targetSurfaceWidth`, `targetSurfaceHeight` and
`targetSurfaceRadius` read `openPopup`; `reservedSurfaceWidth` and `reservedIslandHeight` take the maximum over
`popups`.

To add a popup: an `IslandPopup` (and its place in the `popups` list), a `PopupViewport` with the popup itself in
`IslandPopupLayer`, and its name in `data/IpcRoutes.js`.

## Services (`components/services/`)

All access to the operating system lives here: `Process` execution, D-Bus monitoring, Quickshell service APIs
(UPower, Networking, MPRIS, desktop entries, system tray). `scripts/validate-static.py` fails the build if a
visual component starts a process.

Whoever waits for the end of a program uses `Command` instead of `Process` (R75): Quickshell sends no `exited` for a
program that cannot be started, so "busy" would never end. `Command` ends such a run with code 127 and sets `missing`.

| Service | Talks to |
|---|---|
| `CommandManager`, `ApplicationManager`, `SystemActionsManager` | Spotlight commands (streamed, bounded output), application launching, power/lock/logout actions |
| `ConnectivityManager` | Quickshell Networking (NetworkManager) and Bluetooth |
| `QuickToggleManager`, `ControlCentreManager` | Screenshot (`grim`), recording (`wf-recorder`), DND (`makoctl`; the optional time-window schedule sets a Mako mode of its own, `dynoshell-schedule`, so it never takes back what a person switched on, and both come back when Mako restarts), caffeine (`systemd-inhibit`, with an optional auto-stop), LocalSend; facade for the control-centre popup |
| `InputManager` | `hyprctl` keyboard layouts and their variants (`"de(nodeadkeys)"`; add, remove, move, replace; written to `input.lua` as `kb_layout` and `kb_variant`), the system's list of every layout (the XKB rules file, read on demand by `XkbRegistry.js`), the layout remembered per window (`LayoutMemory.js`, from Hyprland's `activewindowv2`, `closewindow` and `activelayout` events), clipboard history (`wl-paste` + `cliphist`) |
| `LanguageManager` | The Keyboard page's system side, run only when the page asks, one command at a time: the XKB symbols files behind the keyboard picture (`cat`, parsed by `XkbSymbols.js`), the system language and formats (`localectl status`, `list-locales`, `set-locale`; the polkit agent asks for the password, never DynoShell), input methods (fcitx5 over D-Bus with `busctl --user`, `Fcitx.js`), the installed spell-checking dictionaries (`Locales.js`) |
| `InputOptionsManager` | Keyboard, mouse and touchpad options (`InputSettings.js`): only the options a person changed are stored (`inputOptionsJson`), written to `input-options.lua` and applied with `hyprctl eval 'hl.config(...)'`; reads Hyprland's real values with `hyprctl -j getoption`, and the window options (`WindowOptions.js`: one table that the Windows page, its search entries and the Lua all come from) with one `hyprctl descriptions`, which also says which options and limits the running version has; removing an option writes the file without it, reloads Hyprland and reads the values again before it builds the Lua; `curves`, `animations`, `places` (one workspace, screen or scratchpad), `layerRules` and `windowRules` are lists of their own (`InputSettings.BLOCKS`, cleaned and turned into Lua by `WindowAnimations.js`, `WindowPlaces.js` and `WindowRules.js`), and Hyprland is only reloaded when one of them loses something or stands before one that was there, not for a new value (`InputSettings.traces`); a refused step is reported and the next ones still run; re-applies after a Hyprland config reload (Hyprland Lua config only) and, when a window colour follows the theme (`ThemeTints.js`), after a change of the accent or of DynoShell's shadow. Since R52 also touchpad gestures (`hl.gesture`, each added after removing a same-finger one; any change reloads first), per-device settings (`hl.device`), the cursor theme and size (`hyprctl setcursor`, plus "Find my cursor"), the list of mice and touchpads (`hyprctl -j devices`) and of cursor themes with their arrow pictures (`PointerTools.js` reads XCursor files through `od`), read only when the page asks; the open apps, panels, workspaces and screens and the animations that count now (`hyprctl -j clients`, `layers`, `animations`, `workspaces`, `monitors`) only while the page sets `watchOpen`, then again after Hyprland's own events |
| `WindowModeManager` | Gaming and Power saver for app windows (`WindowModes.js`): looks for fullscreen apps on a screen when Hyprland sends an event (only while Gaming waits for them) and takes the battery state from `PowerManager`. `InputOptionsManager` lays its `overrides` over the options with `hyprctl eval`; Hyprland itself keeps the values from before (Lua table `dynoshell_mode`), so they come back right after a mode, a DynoShell that ended, or a crash |
| `WindowManager` | The app windows and what can be done with one (`WindowActions.js`): while something needs them (the window pill, the menu of a window, the Settings window) it reads Hyprland's windows and workspaces shortly after an event, never on a timer, and sends one `hyprctl eval` per action. Takes the minimise request of an app and the menu request of a DynoShell title bar from Hyprland's events |
| `AppWindowPlace` | Opens a window of DynoShell itself where it was (`WindowMemory.js`): Hyprland gets a window rule with the last place and shape before the window opens, and the place is kept while it is open |
| `TitleBarManager` | Title bars for every app window (`TitleBars.js`) and the colour that windows without focus lose (R77), both off until turned on: runs `plugins/titlebars/titlebars.sh`, which builds DynoShell's own Hyprland plugin for the Hyprland that runs (in `~/.local/state/dynoshell/titlebars`, again after an update), loads it, and keeps it from loading after a crash; then sends the look with `hyprctl dynotitlebars set …`, again after each change of theme or options. `gtk.sh` gives GTK apps with their own title bar the same buttons and gives the person's settings back |
| `NetworkDetailsManager` | `nmcli` (`NetworkSettings.js` builds every command from checked values): IP address, router, DNS, hardware address, saved Wi-Fi password, private Wi-Fi address, low data mode, hidden networks, hotspot, VPN import and connect. One command at a time with a time limit; saved connections found by UUID; a password goes on standard input only; after a change to the connection in use it checks the internet and puts the old settings back if it broke; a change asked for while another runs waits for it (combined with others that wait); nmcli's own wait for a connection (40 s) is shorter than the manager's limit (50 s); reads nothing until Settings is open (`ready`) and never polls |
| `NotificationManager` | `NotificationDaemon` (Quickshell's `NotificationServer`), loaded unless Mako runs already; then `makoctl` and a bounded-retry `dbus-monitor` |
| `MediaManager`, `PowerManager`, `SystemInfoManager` | MPRIS, UPower, a one-shot system snapshot |
| `SystemLevelsManager` | Volume (`wpctl`) and brightness (`brightnessctl` for the panel, `ddcutil` for external monitors; one value for all screens, a level for each, and the brightness keys, which come in over IPC); while the Control Centre or the level HUD is active, volume follows `pactl subscribe` events (restart with backoff, falls back to a slow timer after 4 quick exits) and brightness is re-read every 4 s only if a backlight answered; coalesces slider drags; `ddcutil detect` runs once for the external screens that are on, and again three seconds after one is added or when one stops answering; opening the Control Centre or the Displays page only reads the level of those that are known (at most once a minute) |
| `ConfigManager` | Preferences store logic on top of `ConfigSchema.js` / `ConfigStore.js`: validation, migrations, reset, export/import, profiles. `shell.qml` owns the `FileView`s (settings, export) |
| `HyprlandConfigManager` | DynoShell as the Hyprland config (1.4.0), off until the person asks: copies screens, keyboard layout, variables and login apps from the config before (`OldHyprConfig.js` reads hyprlang and Lua, `HyprlandSetup.js` decides), then runs `scripts/hyprland-config.sh take`, asks "Keep this?" and goes back without an answer. Writes `environment.lua`, `startup.lua` and `kept.lua`. See **DynoShell as the Hyprland config** below |
| `KeybindingsManager` | Shortcuts of the shell (`Keybindings.js`) and of windows (`WindowShortcuts.js`), kept in one text so that a clash between them is always found: writes `keybinds.lua` and applies changes live with `hyprctl eval 'hl.bind(...)'` / `hl.unbind(...)` (Hyprland Lua config only); re-applies after a Hyprland config reload. While a Settings field listens it puts Hyprland into the empty `dynoshell-capture` submap (Hyprland's `submap` event says when it really entered or left), reads the person's own binds with `hyprctl binds` (as JSON and as text: 0.55 and 0.56 name a `code:` bind only in the text) and keeps a clash in `pending` until the person confirms |
| `IdleTransientManager` | Level HUD (follows `SystemLevelsManager`, which owns `pactl subscribe`) and the mini media state (`mediaActive` while a track with a title exists, playing or paused); exposes `mode` ("hud" or "") and `mediaVisible` to the idle surface and the pill module (`IdleTransient.js`) |
| `PrivacyManager` | Microphone-in-use flag for the red privacy dot: follows `pactl subscribe` events (restart with backoff, gives up with one warning after 4 quick exits), then reads `pactl list short sources` and `source-outputs` (`PrivacyIndicators.js`, monitor sources ignored); never polls. The orange recording dot comes from `QuickToggleManager.recordingActive` |
| `AudioDevicesManager` | Settings > Sound. Runs only while that page is open: `pactl subscribe` events (restart with backoff, gives up with one warning after 4 quick exits), then one read of `pactl --format=json info`, `list sinks`, `list sources`, `list sink-inputs`, `list cards` (`AudioDevices.js`; monitor sources and event sounds left out). Output and input devices with their ports, volume and left/right balance (kept together: a volume change on a balanced output sends both levels), each app's volume, mute and output, the cards' profiles. When only PipeWire's "Dummy Output" is left it finds out why, once (`systemctl --user is-active pipewire wireplumber pipewire-pulse`, `/proc/asound/cards`, the cards' profiles: card off, no driver, service down...) and offers the fix (turn the card's profile on, or `systemctl --user restart` of the three). Test sound (`paplay` of a bundled file) and a 3-second microphone test (`parecord` under `timeout`, played back, then the file is removed). Changes are argument lists, one at a time, with only the newest value of a slider waiting; unsafe names and indexes give no command; never polls |
| `DisplayManager` | Settings > Display. Reads `hyprctl -j monitors all` once when the page opens and again on monitor events while it is open (`Displays.js`). A change (mode, rate, scale, rotation, position, VRR, 10-bit, mirror, on/off) is one `hl.monitor({...})` through `hyprctl eval`; a risky one shows *Keep these settings?* and is undone after 15 s without an answer. Kept settings are stored in `displaySettingsJson` and written to `monitors.lua` in the config folder (the user may `dofile` it); they are applied again when the shell starts, after Hyprland reloads its config and when a display is plugged in, but only for a display that is not already as it should be (`Displays.meets`), because Hyprland sets the mode anew for each rule it is sent. Never edits `hyprland.lua` |
| `NightLightManager` | Night light through `hyprsunset`: when it is turned on, a running hyprsunset (the user's own) is driven over its IPC (`hyprctl hyprsunset temperature`/`identity`); otherwise DynoShell starts its own and stops it when turned off. A schedule is one timer to the next start or end (at most 10 minutes, as timers do not count during suspend). Nothing runs while it is off |
| `WallpaperManager` | Settings > Wallpaper and the wallpaper windows (`Wallpaper.js`): which picture each screen shows (its own, the slideshow's or the common one), the folder's pictures (one `find -maxdepth 1` when the page opens or the slideshow starts), the slideshow (its place follows from the clock, so it goes on where it should be after a restart or sleep; one timer, only while on), and other wallpaper programs (`pgrep -l -x swww-daemon awww-daemon hyprpaper swaybg mpvpaper wpaperd`, once; *Stop* is `pkill -x` of that name only). `WallpaperView` decodes a picture once, in the background, at no more than the screen's pixels, uncached, and fades a new one in over the old one. **Parallax** (off by default): each wallpaper window reads its screen's `Hyprland.monitorFor(screen).activeWorkspace` (event-driven, no polling); `Wallpaper.js` turns the workspace into a place on a picture up to 30 % larger than the screen, and the view slides there with one 700 ms animation |
| `TimeDateManager` | Settings > Date & Time and the calendar's world clocks (`TimeDate.js`): reads `timedatectl show` when the page opens, the zone list (`timedatectl list-timezones`) once when first searched, and sets the time zone, automatic time and the date and time with one `timedatectl` command each (polkit asks for the password; DynoShell never sees it). One command at a time, with a watchdog. World clocks read each zone's offset once (`env TZ=<zone> date +%z`) and again once an hour, only while they are shown (the page or the calendar with world clocks). Nothing runs otherwise |
| `UpdateManager` | Settings > Updates and the quiet dot on the System Dashboard's Settings button (R54). All the work is done by `scripts/dynoshell-update` (Python, also installed as `~/.local/bin/dynoshell-update`); the service only runs it with argument lists from `UpdateModel.js`: `--status` a few seconds after the shell starts (no network), then `--confirm` when an update was just installed (the shell's "started fine"), the daily `--auto` check when a day has passed (the script skips a metered connection, from NetworkManager's `Metered` property), and one timer to the next due time. **Update now** and **Go back** run detached (they restart the shell) and only when the screen is not locked and no window is full screen (`FullscreenWatcher`); **At next login** installs at the next shell start, and **Not at next login** takes that back. The script: stable releases from the GitHub API (pre-releases count; a release needs `dynoshell-<version>.tar.xz` and its `.sha256`, and the archive must match it), or the main branch from a private bare clone in `~/.local/share/dynoshell/source.git` (fast-forward only: a rewritten history is refused); downloads only from GitHub hosts over HTTPS; the new tree must pass `validate-static.py` and, with Node.js, every unit test before it is offered; settings are copied to `~/.local/state/dynoshell/backups/` first; the new version's own `install.sh` installs it (files only); after a restart the shell has 30 s to confirm or the previous version is put back with one notice, and that version is not offered again. State: `~/.local/state/dynoshell/update/` (`state.json`, `history.json` with the last 3 versions, `pending.json`). Never polls |
| `ReminderManager` | The Calendar popup's reminders (R55). Kept in `<config>/reminders.json`, apart from `settings.json`, so profiles, imports and Reset never touch them; written at once (atomically) on every change, and never when the file cannot be read (then reminders pause and the problem is shown). All rules live in `ReminderModel.js`: dates in local time (09:00 stays 09:00 across daylight saving), repeats (daily, weekly, monthly with month-end clamping, yearly), early alerts, snooze, done. One timer waits for the next alert only (at most a minute at a time, because a timer stands still during sleep; none without one); nothing runs while the screen is locked and unlocking checks at once (the usual way back from sleep). An alert is `notify-send --wait` with **Snooze 10 min** and **Done** buttons (the button pressed comes back on standard output); reminders that fell due more than two minutes ago (computer off or asleep) are shown once, together, in one "missed" notification. A missing or failing `notify-send` is shown on the popup. The popup side lives in `components/popup/calendar/`: `ReminderEditor` (the form, over the calendar; the shell takes the keyboard exclusively while it is open and Escape closes it first) and `AnalogClock` (a world clock drawn from plain items, so a tick only rotates three hands; one 1 s timer in `CalendarPopup`, aligned to the second, runs only while the popup is open, shows world clocks and no form covers them) |
| `SoundManager` | Ringtones (R63): plays the built-in tones in `assets/sounds/<pack>/<sound>.ogg` (30 packs of 17: the classic six made by `scripts/make-tones.py`, 24 more by `scripts/make-sounds.py`), the 24 long ringtones in `assets/sounds/ringtones/` and the 60 single sounds in `assets/sounds/alerts/` (R66, `scripts/make-sounds.py`: stereo 44.1 kHz with room reverb, all synthesised from maths and original), or a file of your own with `pw-play` (or `paplay` without PipeWire), from a pool of four processes; nothing runs between sounds. Previews in Settings have three players of their own and play one at a time (`preview`, `stopPreview`, `previewTone`). A long ringtone may only ring for alarms, the timer and reminders; alarms and the timer ring First Light unless you choose something else. `Ringtones.js` decides everything: which events are on, the pack, per-event and per-app tones, the volume, and the quiet rules (Do Not Disturb, quiet hours across midnight, an app in full screen). Alarms, timers and reminders ring through all of them. `ring()` repeats one tone until its owner stops it (an alarm starts at a fifth of the volume and grows), and stops by itself after the set minutes. Full screen comes from `FullscreenWatcher`; USB plugs come from `udevadm monitor` only while those sounds are on. The shell connects the events: `NotificationManager.arrived` (new, not muted), `ReminderManager.alerted`, `PowerAutomation.batteryLow`, the charger (`runningOnBattery`), `QuickToggleManager.screenshotTaken`, the lock screen's phase and failures, the volume and an update ready. Start-up reads make no sound (four seconds' grace). A missing or failing player is shown on the Ringtones page |
| `PactlEvents` | The sound server's events (`pactl subscribe`) for `SystemLevelsManager`, `AudioDevicesManager` and `PrivacyManager`: each has its own and decides which lines matter (R75: each had a copy of this). A pactl that stops is started again after 1, 2 and 4 seconds and left alone after four quick ends; a new look at the page, or a sound server that answers again, gives it a fresh chance |
| `CommandQueue` | Programs that run one after the other, each with a time limit, for the services that share it: `HyprlandConfigManager`, `LanguageManager`, `TimeDateManager` and `WindowManager` (R75). The answer comes once, whatever happens: 127 for a program that is not installed, 124 for one that was stopped because it took too long |
| `FullscreenWatcher` | Whether the window in front is full screen, for the sounds and a waiting update (R75: each had its own copy, and only one noticed that a full-screen window closed). Hyprland's `fullscreen` event gives the answer at once; that event and every change of focus also ask `hyprctl -j activewindow`, once for a burst of events. Never polls |
| `SoundEvents` | Which event makes which sound: connects the services above and below with `SoundManager.play()`. The first reads after the start make none (`armed`), nor does the volume of a new output device |
| `AlarmManager` | Alarms, the timer and the stopwatch (R63). Alarms live in `alarmsJson` (time, days, label, tone, on); all rules are in `Alarms.js`. One timer waits for the next alarm only (at most a minute at a time, because a timer stands still during sleep; none without an alarm); a check after unlocking catches up on an alarm missed in sleep (more than ten minutes late: skipped, and a one-off turns itself off). What comes due while another rings waits its turn (`waiting`), and every snooze is kept (`snoozes`). A one-off alarm turns itself off once it rang. Alarms ring on the lock screen too, through `SoundManager.ring` (softly at first, louder over `alarmRiseSeconds`, stopping by itself after `alarmRingMinutes`). `ringing` is what the Island shows with Snooze (`alarmSnoozeMinutes`; on a timer: one more minute) and Stop. The timer has one timer to its end; the stopwatch is only numbers. Faces that tick run their own timer only while shown |
| `IconStyleManager` | Icon styles (R61). Every UI icon goes through `settings.iconUrl(key)` (the key is its path under `assets/icons` without `.svg`): a single-icon swap if there is one, else the chosen style's drawing, else the built-in Lucide file. The other styles are packed files, `assets/icon-styles/<id>.json` (one per style, all icons, drawn in white, made by `scripts/pack-icon-styles.py` from the open-source sets), read once each when first needed (the chosen style, styles used by swaps, and styles a Settings preview shows) and turned into SVG data URLs. A swap can also be a picture of your own (SVG or PNG), which keeps its colours unless tinted. The battery and the OS logo are not included. All rules are in `components/theme/IconStyles.js`. App icons (Spotlight, tray, notifications) come from the icon theme chosen in Settings, else the system's |
| `AppIconThemeManager` | App icons from an installed icon theme (R61): `appIconTheme` names a theme folder (with an `index.theme`) in `~/.local/share/icons`, `~/.icons` or `/usr/share/icons`; "" keeps the system's theme. When the choice changes (and at start) one `find` lists that theme's `apps` and `status` pictures, and `settings.appIconUrl(name)` (Spotlight, notifications) and `settings.trayIconUrl(value)` (tray) take the best one (SVG first, then the largest PNG), falling back to `Quickshell.iconPath` and the tray's own picture. The installed themes are listed only when Settings asks. No polling. Rules in `components/theme/AppIconThemes.js` |
| `PowerAutomation` | Settings > Power's automatic parts (`PowerRules.js`), all off by default: the automatic power saver (on battery, or below a level; the previous mode comes back on charging, also after a restart, from the preference `powerSaverPrevious`; a mode picked by hand is kept), battery notices through `notify-send` (low, almost empty at 5 %, fully charged; each once), and idle actions through Quickshell's `IdleMonitor` (ext-idle-notify; one monitor per chosen action, none otherwise): lock, screens off (`hyprctl eval 'hl.dispatch(hl.dsp.dpms(...))'`, on again on input) and sleep (optionally only on battery). Nothing polls: steps run when UPower changes a value. While Keep awake runs no idle monitor exists. `pgrep -x hypridle` once when the page opens, to warn about a second idle tool |
| `WorkspaceManager` | Workspaces for the pill module and the switch badge (`Workspaces.js`): Quickshell's Hyprland connection (`Hyprland.workspaces`, `focusedWorkspace`), events only; workspaces without windows and special ones are left out, shown only with 2 or more; `activate(id)` switches |
| `SystemMetricsManager` | Live CPU, load, temperature, swap and network readings for the dashboard (`/proc`, sysfs); polls only while the dashboard is open (owned by `SystemDashboardPopup`) |
| `WeatherManager` | Open-Meteo geocoding and forecast over HTTP (location and units come from Settings > Weather) |
| `PopupInputGrab` | Compositor focus grab (`hyprland_focus_grab_v1` through Quickshell's `HyprlandFocusGrab`): while a popup or the notification centre is open, DynoShell owns pointer and keyboard input; the first click outside DynoShell's windows ends the grab, returns input to the active application and emits `dismissed`, which closes the popups (Hyprland consumes that click). Not active for the Settings window, which is full screen |
| `CapabilityManager` | One-shot `command -v` detection of optional programs |
| `LockScreenManager` | DynoShell's lock screen (on by default; while off, "lock" runs the configured command through `SystemActionsManager`): Quickshell's `WlSessionLock` (ext-session-lock-v1) and `PamContext` (PAM `login`); phases and texts from `LockScreen.js` (pure); one surface per screen from the `LockSurface` component that `shell.qml` injects (`components/lock/`, visual only); `hyprctl eval` turns on `misc:allow_session_lock_restore` before each lock and a state file in `$XDG_RUNTIME_DIR` makes a restarted shell lock again; reads the full name once with `getent passwd`; checks whether `~/.face` exists; a PAM check has a 60 s limit; there is no unlock command |

`NotificationManager` looks in `/proc` once for a notification program that runs. It keeps the history arranged by `components/data/NotificationModel.js` (newest first,
grouped by application), suppresses banners for muted applications (`notificationMutedApps`, a JSON array owned by the
preferences) and runs the action buttons (`makoctl invoke` with Mako). `components/data/DashboardModel.js` shortens the system
snapshot for the dashboard.

`WeatherManager` owns the Open-Meteo requests, caching and error states; `components/data/WeatherModel.js` builds
URLs and parses responses, `components/data/WeatherStory.js` turns a forecast into the ribbon, the bars and the two
sentences, and `components/theme/WeatherSky.js` holds the colours (all pure, unit-tested); `WeatherPopup` only renders.
Its sky is one shader, `assets/ui-shaders/weather-sky.frag`, with a plain gradient under Qt's software renderer.

### DynoShell as the Hyprland config (1.4.0)

`~/.config/hypr/hyprland.lua` is then three lines that load `~/.config/dynoshell/hyprland.lua`, a copy of
`config/hyprland.lua`. That file works without the DynoShell folder: a broken update never takes the keys
away. It loads what Settings writes, one `pcall` per file, and the person's `custom.lua` last:

`kept.lua` (options from before that Settings has no row for) → `environment.lua` → `monitors.lua` →
`input.lua` → `input-options.lua` → `keybinds.lua` → `startup.lua` → `custom.lua`

- **Only the script touches `~/.config/hypr`** (`scripts/hyprland-config.sh`; `--help` lists its commands).
  It moves the config from before into `~/.local/state/dynoshell/backups/`, follows links without changing
  what they point to, and puts back exactly what was there. The installer, the uninstaller and
  `HyprlandConfigManager` all use it.
- **Two clocks.** DynoShell asks for 20 seconds. The script counts to 45 by itself, in case DynoShell is what
  does not work with the new config.
- **`stateOf`** (`HyprlandSetup.js`) names where things stand: `other`, `none`, `own`, `next` (a
  `hyprland.conf` still runs, so it counts from the next login), `replaced` (something else took the place:
  shown in Settings, never undone by itself) and `explicit` (Hyprland was started with `--config`).
- **`custom.lua` has the last word, for shortcuts too.** `config/hyprland.lua` notes which binds are DynoShell's and
  switches one off when `custom.lua` binds the same key. `DYNOSHELL_YIELDED` names those keys, and DynoShell does not
  free them while it runs (`FREE_LUA` in `Keybindings.js`).
- **What was added is remembered** (`hyprlandConfigJson`): going back takes away only the shortcuts that came
  along and still have the same keys.

## Settings window (`components/settings/`)

`SettingsWindow.qml` is only the frame: a sidebar (search box and seven groups of pages), a header and a scrolling
page area. It knows no setting. Which pages exist, their group, icon, subtitle and what search can find is data in
`SettingsCatalog.js` (pure, unit-tested); each page is one file in `pages/` that owns its controls
(`required property var settings` and `preferences`, plus a service only where it needs one).

The shell hides the window around the frame, so it tells the frame with `open`. Only the open page is loaded, and only
while the window is open: closing it first takes focus from any text field (its text is saved), then unloads the page,
whose `Component.onDestruction` stops what it started (Wi-Fi and Bluetooth scans, connection details). A text field
saves on Enter or when it loses focus; a click on empty page space, a page change and closing all take its focus.
A page that checks typed text sets the field's `problem` and stores only what the settings file accepts.

* Groups (R54, by what you touch): **Look** (Appearance, Wallpaper, Icons), **Windows** (R71: Windows, Window Look,
  Window Motion, Workspaces, App Rules), **DynoShell** (Island & Popups,
  Control Centre, Notifications, Lock Screen, Weather), **Connections** (Wi-Fi, Bluetooth, Network, VPN), **Devices**
  (Display, Sound, Keyboard, Mouse & Touchpad, Power), **General** (Date & Time, Accessibility), **This computer**
  (Updates, Backup & Reset, About). No group has more than five pages (a unit test checks it). Popups is a tab of
  Island & Popups and System Info is the This computer tab of About; the old Animation, Shadow, Popups and System
  ids still open their tab.
* One home per option (R53): an option lives on one page. Where it used to be, a `SettingsMovedLink` names the new
  page and tab and opens it; the search entry points at the new place (`tab`).
* Pictures (R53): every page opens with a picture of what it sets: a page's own (`WindowStage`, `AccessibilityStage`,
  `PointerStage`, `IslandPartsPreview`, …) or the shared `PageStage.qml`, whose `mode` picks one small scene built
  through a `Loader` only for that page. A picture plays once when a setting changes (or on Play) and then rests;
  nothing moves while the page is only looked at. A unit test checks that every page has one.
* The five window pages (R70, split in R71; `WindowPage.qml` is what they share) are drawn from tables: `WindowOptionSections.qml` from `WindowOptions.js`, `WindowRuleList.qml`
  and `WindowRuleRow.qml` (App Rules) from `WindowRules.js`, `AnimationRow.qml` and
  `LivingColours.qml` from `WindowAnimations.js`, `WindowPlaceList.qml` and `WindowPlaceRow.qml` (Workspaces) from
  `WindowPlaces.js`, `WindowStyleList.qml` and `StyleTile.qml` (Styles) from `WindowStyles.js`,
  `NewWindowSettings.qml` from `NewWindows.js`, `TitleBarSettings.qml` from `TitleBars.js` (both with `AppChoiceList.qml`, a
  list of all installed apps), `WindowShortcutList.qml` (Shortcuts, with the `ShortcutField.qml` of the Keyboard page) from `WindowShortcuts.js`,
  `WindowModeList.qml` (Automatic) from `WindowModes.js`. `StyleTile.qml` and the kinds of glass are both a `PictureTile.qml`;
  `WindowFadeSettings.qml` (R77) stands under the rows of Gaps & corners. `OptionRow.qml` turns one line of a table into the control for its
  type with the arrow that takes the choice back. Rows inside something folded are built when it is first opened, and
  lists that are edited in place repeat over a number, so the row under the mouse is never built anew. Curves are
  drawn by `CurveGraph.qml`, picked in `CurveTiles.qml` and edited in `CurveEditor.qml`.
* Windows of the desktop (R71): `components/windows/` holds what stands over them. `WindowMenuLayer.qml` is the one
  overlay with a menu in it: the menu of a window (`WindowMenu.qml`, from a title bar's green button, the Settings
  window or the window pill), the layouts or the modes (`ChoiceMenu.qml`). The Settings window is a Quickshell
  `FloatingWindow`: an ordinary window for Hyprland, with its own title bar (`TrafficLights.qml`). Minimised windows are
  on the special workspace `hidden`; `WindowPill.qml` shows them beside the island.
* `plugins/titlebars/` is the only C++ in DynoShell: a Hyprland plugin built on the person's computer, never shipped as a
  binary. `compat.hpp` holds every difference between Hyprland 0.55, 0.56 and 0.57, `options.hpp` reads the one command
  that sets the look, `paint.cpp` draws title and buttons with Cairo, `titlebars.cpp` is the bar itself (place, clicks,
  drag, double click). A see-through bar is blurred by the rules of the window under it (`blurs`, `blurred`). `fade.cpp`
  (R77) takes colour out of windows without focus: one more element on top of such a window marks its shape in the stencil
  and mixes the pixels below with their own grey, only where the frame is drawn anew. `set bars=0&fade=40` does that alone. It opens nothing: a click on the green button is an event on Hyprland's socket
  (`dynotitlebar>>menu,…`). A window with a bar has the tag `dynoshell-bar-<height>`, so placing a window in a part of
  the screen leaves room for it. Hyprland rounds all four corners of what an app draws; `CSquareTopPass` takes the place
  of that drawing and leaves the two below the bar square. Change `VERSION` there whenever the C++ changes: it decides
  what is built again.
* Keyboard round 2 (R53): `KeyTester.qml`, `TypingSpeedTest.qml` (pure logic in `components/data/TypingTest.js`,
  results in `typingResultsJson`) and `ShortcutCheatSheet.qml` (`Keybindings.cheatSheet`/`cheatFilter`); the remap
  choices are `kb_options` groups in `InputSettings.js` (`exact` groups replace only their own tokens).
* Search matches whole-word prefixes of a setting's title, its page name and its keywords. A result opens its page and
  scrolls to the item whose `title`, `text` or `label` equals the entry's title (`top: true` entries open the page at
  its top). A unit test checks that every `title:` in a page file is in the index and that every entry exists on its
  page, so a setting cannot be added without being searchable.
* Old page ids (`general`, `idle`) are mapped by `Catalog.canonicalPage`, so nothing that still names them breaks.
* Sound (volume) and Display (brightness) use the same `SystemLevelsManager` as the Control Centre. The shell watches
  volume and brightness only while one of those pages is open (`levelsWanted`), exactly like the Control Centre does.
  `soundWanted`, `displayWanted` and `wallpaperWanted` start and stop their page's service the same way.
* Adding a page: add it to `PAGES` and its entries to `ENTRIES`, create `pages/<Name>Page.qml`, and add one `Component`
  and one line in `pageComponents` in the window. `settings_window_test.py` fails if any of these is missing.

## Lock screen (`components/lock/`)

`LockSurface` (a `WlSessionLockSurface`) holds a still copy of its screen and `LockScreenContent`, which
draws
`LockScreenManager.phase` and sends the password to `submit`. Every moving value comes from `LockMotion.frame(t, u)`
(`t` lock progress, `u` unlock progress), so a frame can be tested and rendered on its own; the content animates `t`
and `u` over `lockMs` / `unlockMs`, and the manager moves the phase on with timers of the same length. The island
pill is drawn only on the island's screen, from `islandStart` (the island when the lock starts) to the lock pill and
back to `islandGeometry` (its resting shape), which the shell fills in on `aboutToLock`. Because the desktop copy is
taken as the lock starts, `lock()` first closes an open island (`prepareToLock`, while the shell's `islandBusy` is
true) and locks once it has settled (at most 1.5 s). Hyprland draws the desktop under the lock surface only until
every screen has shown a lock frame, then black (read in its `Renderer.cpp` and `SessionLockManager.cpp`), and the
copy arrives a frame or two after the surface first shows. So the surface is see-through, nothing but the pill (drawn
exactly over the island) shows at first, and the lock animation starts once the copy is there (`backdropReady`, or
after `backdropWaitMs`, 300 ms, over a plain background). The blur layer stays on for the life of the surface
(switching it on mid-animation could drop a frame). The island and its shadow in the desktop copy are covered by the
strip of desktop above them, as far as the shadow reaches, and the pill casts the island's own shadow, so the
hand-over at both ends of the animation matches the real island.

Since R37 the copy normally comes from `LockBackdropCapture` (a 0x0 clipped item in the shell's top-bar window,
injected into the manager as `backdropCapture`): `lock()` asks it for one `ScreencopyView` per screen while the
desktop is still shown, turns each into a picture with `grabToImage`, and locks when all are done (at most
`captureTimeoutMs`, 600 ms). The lock surface then draws the picture as an `Image` loaded synchronously, so its first
frame already shows the desktop: Hyprland draws black under the lock surfaces as soon as all of them have drawn once,
which made the surface's own copy, one frame later, show as a black flash. The pictures are kept in a plain object
that is changed in place, so a surface reads its picture once and dropping them after the unlock cannot change a
surface still on screen. If the picture is missing or fails to load, the surface makes its own `ScreencopyView` as
before. The cover over the island (which also takes in the tray bubble and the notification pill, `islandCoverArea`
from the shell) and the pill's shadow follow `LockMotion.coverStrength(blur)`: none on the sharp desktop at either end
of the animation, where the copy shows the island's own shadow. The island's content in the pill is masked to the
pill's round shape, and fades back in as the unlock ends.

## Design tokens and theme

`components/theme/` resolves a palette from `PaletteCatalog.js` (accent theme × dark/light) through
`ColorManager`; `ColorMath.js` blends colours. Five classic themes are hand-made; the others (and the custom colour)
are built by `AccentGenerator.js` from one OKLCH hue and chroma at fixed tones. The Appearance options (custom colour,
surface tint, contrast, dark style) travel with the theme as one "theme key" (`IslandSettings.paletteKey`, built by
`PaletteCatalog.themeKey`, e.g. `cobalt;tint=subtle`) that every colour system reads; with all options at their
defaults the key is the plain theme id. `components/animations/` holds motion presets;
`MotionGlobal.motionEnabled` is false when animations are disabled, reduced motion is on, or the preset is
`reduced-motion`, and the island then snaps instead of animating.

## Island shape and reveal

* **Corners (R72).** `SmoothRectangle.qml` (`components/theme/`) stands in for `Rectangle` in the island, the pills, the
  popups and their cards: `radius` means the same, `smoothness` makes a squircle of it (a superellipse of exponent 2 to
  4.5) and `hang` a notch with concave shoulders. The geometry is pure and unit-tested (`components/layout/CornerShape.js`):
  a squircle reaches further along the edges so that it cuts off as much at the diagonal as the round corner it
  replaces, so the content needs no new insets, and `roundRadius` is the round corner that looks like it, for
  `RectangularShadow`. `assets/ui-shaders/corner.frag` draws it (one distance function, so the outline follows; built with
  `scripts/build-shaders.sh`, whose `built-from.txt` lets `validate-static.py` see a stale build). With round corners, and
  with Qt's software renderer, it is a plain `Rectangle`. Surfaces filled by a path (`PopupHero`) use
  `CornerShape.path`.
* **Liquid glass (R76).** `components/theme/Glass.js` (pure, unit-tested) holds the options, the ready-made looks and the sums:
  how clear a pane may get before its text falls below the contrast it needs over the brightest and the darkest desktop,
  what the rim is made of, and the layer rule for Hyprland. `GlassSettings.qml` (in `IslandSettings`) says whether glass
  counts now and where; `ShellSurface.qml` is the surface of the pills and menus, and `corner.frag` draws the light on the
  rim from the same distance function as the outline. A shell cannot read what is behind its window: Hyprland blurs it
  (`InputOptionsManager.glass`, a layer rule with `ignore_alpha`, so the blur follows the shape), and only while the blur
  of windows is on. Settings > Appearance > Glass is `GlassOptions.qml` with the picture `GlassPicture.qml`. Real bending of
  the backdrop needs a compositor plugin; the ideas for the rim come from [hyprglass](https://github.com/hyprnux/hyprglass)
  (BSD-3), none of its code is used.
* **Notch (R72).** `IslandSettings.notchAmount` eases 0 to 1 and everything follows it: `islandTop` (the offset goes to 0),
  the surface's `hang`, `pillInset` (a resting notch is 8 px taller, the pills float centred beside it) and, on the lock
  screen, the pill that starts as a notch (`lockY`, `lockH` in `LockMotion.pillRect`). The pills keep clear of the shoulders
  (`Island.pillsLeftEnd`, `pillsRightStart`); the shadow's rectangle starts above the screen, so no shadow shows there.
* **Reveal.** The pill-module viewport is clipped to the current surface and `PillModule` fades in with
  `LayoutMath.revealWindow(morphProgress, 0.35)` (smoothstep), so content never shows outside a growing island yet is
  complete when the spring first reaches its target (about 110 ms of a 430 ms settle).
* **Hovered idle radius.** `LayoutMath.hoverSurfaceRadius`: surface radius = radius of the nearest content + its edge
  inset (concentric rule), capped at half the short side. With media that content is the cover (corner ratio
  `mediaCoverHoverRatio`, scaled), without media the header row (a pill of `hoverContentHeaderHeight`, scaled).
  `Island.targetSurfaceRadius` uses it only for hovered idle without a HUD; the morph controller interpolates it.
* **Spotlight selection** is pure (`components/data/SpotlightSelection.js`): index -1 means none, the first arrow press
  selects result 0, later presses clamp at the ends.

## Media and artwork colour

The mini player is not a separate surface. While a track with a title exists (playing or paused) `IdleContent` puts a
round cover (`CoverArtwork`) on the left end and decorative `Waveform` bars on the right end of the idle content, and
`PillModule` does the same on the ends of the module. The surface width follows the content
(`LayoutMath.mediaDecor`); the hovered idle surface is the same layout scaled with the rest of the content. The
cover padding is *Settings > Island > Cover padding*. `MediaAccentExtractor`
(`components/theme/`) reads a 32x32 `Canvas` copy of the artwork and `ColorExtract.js` picks a dominant, readable accent for
the current surface. `shell.qml` binds the result to `IslandSettings.mediaAccentSource`; `IslandSettings` glides
`mediaAccent` in RGB (900 ms `ColorAnimation`) and `PillColorSettings.tinted()` / the dashboard accent properties mix it into
the pill and dashboard colours. Disabled by *Settings > Appearance > Colours from the artwork*.

The popup accent follows the artwork too: `AccentDerive.js` (`components/theme/`, pure and unit-tested) derives the six
accent keys (`primary`, `primaryContainer`, `selectedContainer` and their `textOn...` partners) from one hex colour and
blends them by `mediaAccentStrength`; `PopupPalette.getPopupPalette` applies it before the tone blends, so all popups and
Settings change together. With strength 0 the chosen accent is returned untouched.

### Charging indicator and clock format

`PowerManager.chargeMode` turns the UPower state into `"charging"` (Charging), `"plugged"` (FullyCharged,
PendingCharge) or `""` (on battery, no battery, unknown). `Island` passes it to `Idle`, and `IdleContent` puts
`PowerIndicator` in the header group after the clock, so the group (logo, clock, indicator) stays centred. The
indicator is a green bolt (4 s blink) or a dot in the clock colour (2.4 s blink), both with a soft glow; it takes no
space when hidden and does not blink with animations off, reduced motion or low-resource mode. Every clock format
comes from `ClockFormat.js` and the `clockSeparator` preference (`.` or `:`; anything else is the dot).

### Idle layout rule

`IdleContent.sideAt(progress)` reserves the same width on both sides (the wider of the cover and the waveform), so the
clock and date block is centred on the surface whatever sits on the ends. The cover art is
`LayoutMath.mediaCover()` interpolated between the resting circle and the hover square, whose height is
`hoverContentBlockHeight` (header + date). Nothing else may set these sizes.

### Scroll edge fade

Scrolling lists fade out through `ScrollEdgeMask` (`components/popup/`): the list gets `layer.effect` with an alpha mask,
so it dissolves into whatever is behind it, whatever the panel colour or opacity. The layer exists only while the content is
taller than the view. An edge fades only while more content lies past it, growing with the distance to that end, and
`horizontal: true` does the same for a sideways row. The geometry is pure and unit-tested (`components/layout/EdgeFade.js`),
and `reveal(start, end)` scrolls a keyboard selection clear of the fades (Spotlight). R58 replaced the old painted
`EdgeFade` strips everywhere: Spotlight, the input pages, the Control Centre device list, the tray menu (12 rows, then it
scrolls), Calendar reminders and the Settings sidebar, pages and tab bar. `ScrollEdgeMask` must be a sibling of a layout,
never a child of a `Column` (static check 16b).

## Invariants

1. Dashboard, Spotlight, Calendar, Weather, Power, Input and Control Centre are child viewports of the shared
   Island window, never separate windows. The notification centre is an island popup too, and a new notification turns the resting island into a banner card (`IslandBanner`).
2. A popup viewport's height uses the vertical `*PopupSideInset`; the horizontal `*PopupHorizontalInset`
   positions it left/right. Never use a width-derived inset in a height calculation (checked by the validator).
3. Workspace reservation does not depend on popup visibility.
4. Shared services are instantiated once per session, not once per module or screen (checked by the validator).
5. Static hardware facts are read once as a snapshot, not polled.
6. Whenever the island is settled, the rendered surface equals the target surface, no popup is "closing", and
   at most one popup viewport is visible. `tests/harness` asserts this for every scripted scenario.
7. External I/O (processes, network, D-Bus) belongs in `components/services/`.
8. Do not compensate for geometry bugs by changing global spring damping.

## Dependency direction

`shell.qml` → `Island` → (`island/*`, popups, pills) → `IslandSettings` / theme / motion. Services are
injected as properties; popups read them but do not own them. Pure logic (`Calculator.js`, `LayoutMath.js`,
`ColorMath.js`, `ColorExtract.js`, `PaletteCatalog.js`, `OsLogoCatalog.js`, `ClipboardRecording.js`, `MakoConfig.js`,
`ToggleRequirements.js`, `LockScreen.js`, `LockMotion.js`) is plain JavaScript with Node unit tests.

## Pills beside the island

The six small pills share one frame, `components/pill/SidePill.qml`: surface, shadow, hover, the fade, and when they
are there (`wanted`: there is something to show; `shownNow`: and the island is closed). `Island.leftPills` and
`Island.rightPills` list them from the island outwards; their places, the idle content's free sides and the area the
lock screen covers follow from these two lists. A new pill needs an entry there and its own input `Region` in
`shell.qml`.

With `sidePillsTuckAway` (Settings > Island, on in the Windows version) they are `tucked` while the island rests: `Island.pillsOut`
turns true with the pointer, the open island or one of their menus (`pillsHeld`) and false `pillsLingerMs` after that ended.

## Waveform pill (R50)

`components/media/WaveformPill.qml` sits one gap right of the resting island (`Island.qml`), the notification pill
one gap right of it. It shows while a player is present, `waveformPillEnabled` is on and the pill module is closed;
its bars run only while it is shown and music plays. `shell.qml` gives it its own input `Region`
(`waveformMaskRegion`) and includes it in the lock screen's cover area. The idle content keeps only the cover; its
right side mirrors the cover's width so the clock stays centred.

