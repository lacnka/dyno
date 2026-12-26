<div align="center">

# DynoShell

**A dynamic island and a complete desktop shell for [Hyprland](https://hypr.land), made with [Quickshell](https://quickshell.org).**

[![CI](https://github.com/lacnka/dyno/actions/workflows/ci.yml/badge.svg)](https://github.com/lacnka/dyno/actions/workflows/ci.yml)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![Version](https://img.shields.io/badge/version-1.5.0-brightgreen)
![Status](https://img.shields.io/badge/status-stable-brightgreen)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55%2B%20(Lua%20config)-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-0.3.x-6c5ce7)
![Qt](https://img.shields.io/badge/Qt-6.12-41cd52)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.webp">
  <img alt="The Island with the pills beside it, and the Control Centre, the Calendar and the Weather popup" src="docs/images/hero-light.webp">
</picture>

**[Run it](#run-it)** · **[User manual](docs/MANUAL.md)** · **[What's new](CHANGELOG.md)**

</div>

> This is a copy of [falaaaaaaafel/dynoshell](https://github.com/falaaaaaaafel/dynoshell) 1.5.0 that runs straight from
> its folder: no installer, no `hyprland.lua` to get or write, no Mako, no `playerctl`, no icon theme.
> [What is different](CHANGELOG.md).

## On Windows

`DynoShell.exe` is the same interface as one program for Windows 10 and 11, with nothing else to install. See [windows/README.md](windows/README.md).

## Run it

```sh
git clone https://github.com/lacnka/dyno.git
cd dyno
./dyno
```

- **Inside Hyprland** it starts next to the config you have, `hyprland.conf` or `hyprland.lua`. With a `hyprland.conf`
  it also binds Super + Space (search), C (Control Centre), D (dashboard) and . (emoji, clipboard), unless your config
  uses that key.
- **In a text console** it starts Hyprland with the config that comes along, so every part of Settings works. Your
  screens, keyboard layout and login apps are copied from your config the first time. Nothing in `~/.config/hypr` is
  changed: start Hyprland as before and you have your old desktop.

`./dyno stop` closes it, `./dyno check` lists what is missing, `./dyno help` shows the line that starts it at login.

Two programs have to be on the system, because they are built for it: **Hyprland 0.55+** and **Quickshell 0.3** (on Arch
`sudo pacman -S --needed hyprland quickshell`).

A small pill at the top of the screen shows the time. Click it and it opens into everything else: Control Centre,
calendar, weather, notifications, search, and a Settings window for the whole desktop. No config file to write.

## Features

- **[The Island](docs/MANUAL.md#the-island)** with pills beside it for workspaces, tray, music, timers and
  notifications, in three shapes: squircle, notch or round.
- **[Popups](docs/MANUAL.md#popups)**: Control Centre, Calendar with reminders and a timer, Weather, System Dashboard,
  Spotlight search, clipboard and emoji, Power.
- **[Notifications](docs/MANUAL.md#notifications)** on the Island and in a grouped centre, with Do Not Disturb.
- **[Lock screen](docs/MANUAL.md#lock-screen)** with a large clock and what is playing, over the blurred desktop.
- **[Look](docs/MANUAL.md#settings-look-and-shell)**: light and dark, over 60 accent themes or the colours of the music
  that plays, 16 icon styles, wallpaper with parallax, and liquid glass if you like it.
- **[Windows](docs/MANUAL.md#settings--windows)**: gaps, corners, borders, shadows, blur, animations and layouts from
  Settings, 20 ready styles, rules made by clicking an open app, title bars like macOS.
- **[Shortcuts](docs/MANUAL.md#settings--keyboard--shortcuts-the-shortcut-editor)** for every action and any app, set by
  pressing the keys.
- **[Your computer](docs/MANUAL.md#settings-connections-and-devices)**: Wi-Fi, Bluetooth, VPN, displays, sound, keyboard,
  touchpad gestures, power, accessibility, and [sounds and alarms](docs/MANUAL.md#settings--ringtones).
- **[Updates with one click](docs/MANUAL.md#settings--updates)**, tested before they are installed, and a way back.

Nothing polls while idle: everything follows events, and timers stop when nothing needs them.

<table>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/dashboard-dark.webp"><img src="docs/images/dashboard-light.webp" alt="System Dashboard"></picture><br><sub>System Dashboard</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/notifications-dark.webp"><img src="docs/images/notifications-light.webp" alt="Notification centre"></picture><br><sub>Notifications</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-popup-spotlight-dark.webp"><img src="docs/images/manual-popup-spotlight-light.webp" alt="Spotlight"></picture><br><sub>Spotlight</sub></td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings-light.png" alt="Settings, Appearance page"></picture><br><sub>Settings: colours</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-windows-styles-dark.png"><img src="docs/images/settings-windows-styles-light.png" alt="Settings, Window Look page, Styles tab"></picture><br><sub>Settings: window styles</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="docs/images/lock-screen.png" alt="Lock screen" width="70%"><br><sub>Lock screen</sub></td>
  </tr>
</table>

<sub>Pictures are drawn by the real code with sample data. Every page has its picture in the [manual](docs/MANUAL.md).</sub>

## Optional programs

Everything works without these, apart from the feature named: `cliphist` and `wl-clipboard` (clipboard history), `grim`
(screenshots), `wf-recorder` (recording), `brightnessctl` or `ddcutil` (brightness), `libnotify` (reminders and battery
notices). Volume and sounds use what PipeWire brings. [The whole list](docs/COMPATIBILITY.md#external-programs).

## Install for good

Not needed for `./dyno`. `scripts/install.sh` copies the shell to `~/.config/quickshell/dynoshell` and can make it your
Hyprland config; it asks before each step and keeps a copy of what it replaces. `scripts/uninstall.sh` undoes it.

## Documentation

| | |
|---|---|
| [User manual](docs/MANUAL.md) | every feature and every setting, commands for the terminal, troubleshooting |
| [Notifications with Mako](docs/MAKO.md) | only if you want to keep using Mako |
| [Compatibility](docs/COMPATIBILITY.md) | systems, versions, and the optional programs |
| [Architecture](docs/ARCHITECTURE.md) and [Testing](docs/TESTING.md) | for people who read or change the code |

## Limits

- One Island, on the main screen. The lock screen and the wallpaper are on every screen.
- Hyprland only.
- Made on CachyOS (Arch). Other systems are untested.

## Help

`scripts/bug-report.sh` writes a file about this computer and the DynoShell on it; it holds no names, networks or places.
Problems with this copy belong in [its own issues](https://github.com/lacnka/dyno/issues), not in those of the original.

[CONTRIBUTING.md](CONTRIBUTING.md) explains how to change something, [SECURITY.md](SECURITY.md) how to report a security
problem.

## License

DynoShell is made by [falaaaaaaafel](https://github.com/falaaaaaaafel). GPL-3.0-or-later, see [LICENSE](LICENSE). [NOTICE](NOTICE) lists the bundled icons and logos; each OS logo is a trademark
of its owner. The default icons are based on [Lucide](https://lucide.dev) (ISC).
