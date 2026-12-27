# Compatibility

## Systems

| System | State |
|---|---|
| CachyOS and other Arch-based systems | Made and used there |
| NixOS | Hyprland 0.55, 0.56 and 0.57 tried in virtual machines (see [TESTING.md](TESTING.md#tried-in-a-real-hyprland)) |
| Fedora, Ubuntu, Debian, openSUSE, ARM64 | Not tried. Needs a Quickshell package built for the installed Qt |
| Other Wayland compositors (GNOME, KDE Plasma, Sway...) | Not supported: shortcuts, windows, screens and input use Hyprland's own interface |
| X11 | Not supported |

## Minimum versions

| Component | Needed | Why |
|---|---|---|
| Hyprland | 0.55 or newer, **Lua configuration** (`hyprland.lua`); a hyprlang `hyprland.conf` is only read once, when DynoShell takes over as the config (1.4.0) | `hyprctl eval`, `hl.bind`, `hl.config` |
| Quickshell | 0.3.x | made and tried with 0.3 |
| Qt | 6.12.x | the Qt that Quickshell was built with must be the installed one |
| Mako (only when it is used) | 1.8 or newer | `makoctl list`, `history`, `mode -a/-r`, `invoke` (see [MAKO.md](MAKO.md)) |
| cliphist | any | `list -fields` is used when there is one, otherwise plain `cliphist list` |
| `ps` (procps) | any | finds a clipboard watcher you already run |

## Screens and graphics

The Island is on one screen; the lock screen and the wallpaper are on every screen. Fractional scales and a changing
scale are covered by the automated tests. Nothing is known yet about the speed on particular graphics cards.

## External programs

`scripts/check-dependencies.sh` reports which of these are installed, and *Settings > About* lists the missing ones
(`CapabilityManager`, which runs `command -v` once at start-up). Only `qs` is required; the others disable
just the feature listed.

| Program | Used for |
|---|---|
| `hyprctl`, `hyprlock`, `hyprshutdown` | Keyboard layouts, lock, log out |
| `systemctl`, `systemd-inhibit` | Shut down / restart / sleep, Caffeine |
| `getent` | Full name on the DynoShell lock screen (the user name is shown without it) |
| `makoctl`, `dbus-monitor` | Only when Mako runs already; DynoShell receives the notifications itself otherwise |
| `wl-paste`, `wl-copy`, `cliphist` | Clipboard history, screenshot copy |
| `grim`, `wf-recorder`, `pactl` | Screenshot, screen recording, microphone source |
| `pw-play` (PipeWire) or `paplay` (PulseAudio) | Ringtones, alarms and event sounds. `udevadm` (systemd) is also watched for USB plug sounds while they are on |
| `hyprsunset` | Night light (Settings > Display, and its button in the Control Centre) |
| `wpctl`, `brightnessctl` | Control Centre volume and brightness sliders, the volume and brightness keys (PipeWire/WirePlumber; backlight device) |
| `notify-send` (libnotify) | Reminders, battery notices and the notice of a saved recording |
| `ddcutil` | The brightness slider and keys also drive external monitors over DDC/CI. Needs the `i2c-dev` kernel module and access to `/dev/i2c-*` (usually the `i2c` group). Monitors are probed once (it takes seconds), and again when one is plugged in; each is scaled to its own maximum. Written against 2.x and 3.0 |
| `lspci` | GPU name in the System Dashboard |
| `localsend` | Optional LocalSend toggle |
| `g++`, `pkg-config` and Hyprland's headers (part of the `hyprland` package on Arch; they read those of `glslang`) | Building the title bars of app windows, only when they are turned on. Hyprland 0.55, 0.56 and 0.57 |
| `gsettings` | The side of the window buttons in GTK apps, only while title bars are on. GTK 4 reads it through a desktop portal; without one it reads `settings.ini`, which DynoShell writes too |
| `python3` | Settings > Updates and `dynoshell-update` (also its self-test) |
| `git` | Updates that follow the main branch |

Weather uses the public Open-Meteo HTTP API (via `WeatherManager`); it needs network access.

## Runtime ABI

The lock screen needs Quickshell's PAM, session-lock (`ext-session-lock-v1`) and screencopy modules. They are built
by default; a Quickshell package built without them cannot load the lock screen. In that case turn off *Settings >
Lock Screen > Use DynoShell lock screen* and lock with `hyprlock`.

Quickshell is linked to a specific Qt build. A Quickshell binary built against a different Qt minor/patch ABI may fail or crash after system upgrades. Use a package built for the installed Qt version and follow the distribution's Quickshell rebuild instructions. Do not treat a successful QML static check as ABI validation.
