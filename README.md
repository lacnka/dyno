<div align="center">

# DynoShell

**A dynamic island for Windows, in one program. On Linux, a complete desktop shell for [Hyprland](https://hypr.land).**

[![CI](https://github.com/lacnka/dyno/actions/workflows/ci.yml/badge.svg)](https://github.com/lacnka/dyno/actions/workflows/ci.yml)
[![Windows](https://github.com/lacnka/dyno/actions/workflows/windows.yml/badge.svg)](https://github.com/lacnka/dyno/actions/workflows/windows.yml)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![Version](https://img.shields.io/badge/version-1.5.0-brightgreen)
![Status](https://img.shields.io/badge/status-stable-brightgreen)
![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078d4)
![Windows version](https://img.shields.io/badge/Windows%20version-1.1.2-0078d4)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55%2B%20(Lua%20config)-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-0.3.x-6c5ce7)
![Qt](https://img.shields.io/badge/Qt-6.12-41cd52)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.webp">
  <img alt="The Island with the pills beside it, and the Control Centre, the Calendar and the Weather popup" src="docs/images/hero-light.webp">
</picture>

**[Download for Windows](https://github.com/lacnka/dyno/releases/latest/download/DynoShell.exe)** · **[Windows](#windows)** · **[Linux](#linux)** · **[User manual](docs/MANUAL.md)** · **[What's new](CHANGELOG.md)**

### Feature tour

[<img alt="Feature tour: every part of DynoShell and what it does" src="docs/images/video-feature-tour.webp" width="640">](docs/videos/feature-tour.mp4)

### Short preview

[<img alt="Short preview: DynoShell for Windows in 51 seconds" src="docs/images/video-short-preview.webp" width="640">](docs/videos/short-preview.mp4)

<sub>The tour is 3:28 long, the preview 0:51. Click one to open its file, then download it to watch.<br>
The real interface of the Windows version, recorded with sample apps and data.<br>
Music: Janji – Heroes Tonight (feat. Johnning); it belongs to its owner and is not under the licence of this project.</sub>

</div>

A small pill at the top of the screen shows the time. Click it and it opens into everything else: Control Centre,
calendar, weather, notifications, search and Settings.

> This is a copy of [falaaaaaaafel/dynoshell](https://github.com/falaaaaaaafel/dynoshell) 1.5.0, with a version for
> Windows added and a Linux version that runs straight from its folder. [What is different](CHANGELOG.md).

## Windows

One file, `DynoShell.exe`. No Hyprland, no Linux, nothing else to install.

1. **[Download DynoShell.exe](https://github.com/lacnka/dyno/releases/latest/download/DynoShell.exe)** (about 80 MB). No GitHub account needed.
2. Put it where it can stay, and double-click it.
3. The program is not signed, so Windows may warn about it: **More info**, then **Run anyway**.

To update, choose **Quit** from its icon near the clock, download it again and replace the file. Your settings stay.
[Every version and what it brought](docs/RELEASES.md).

Right-click its icon near the clock for **Start with Windows** and **Quit**.

| Keys | Opens |
|---|---|
| Alt + Space | Search, run or calculate |
| Win + Alt + C | Control Centre |
| Win + Alt + H | System information |
| Win + Alt + V | Keyboard, clipboard history, emoji |
| Win + Alt + N | Notifications |
| Win + Alt + S | Settings |

Every build is opened and tried on a Windows machine of GitHub, with simulated clicks and key presses. That machine has no
speakers, Wi-Fi, Bluetooth, battery or music player, so those parts are not tested yet. All shortcuts, what differs
from Linux and where the log is: [windows/README.md](windows/README.md).

## Linux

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

## Features

Marked *Linux*: done by Hyprland or a Linux program, so not in the Windows version.

- **[The Island](docs/MANUAL.md#the-island)** with pills beside it for workspaces, tray, music, timers and
  notifications, in three shapes: squircle, notch or round. *Linux*: the tray.
- **[Popups](docs/MANUAL.md#popups)**: Control Centre, Calendar with reminders and a timer, Weather, System Dashboard,
  Spotlight search, clipboard and emoji, Power.
- **[Notifications](docs/MANUAL.md#notifications)** on the Island and in a grouped centre, with Do Not Disturb.
- **[Lock screen](docs/MANUAL.md#lock-screen)** with a large clock and what is playing, over the blurred desktop. On Windows it is
  a second lock with its own passcode: you see it after you sign in to Windows.
- **[Look](docs/MANUAL.md#settings-look-and-shell)**: light and dark, over 60 accent themes or the colours of the music
  that plays, 16 icon styles, wallpaper, and liquid glass if you like it. *Linux*: wallpaper parallax and blur behind
  the glass.
- **[Windows](docs/MANUAL.md#settings--windows)**: gaps, corners, borders, shadows, blur, animations and layouts from
  Settings, 20 ready styles, rules made by clicking an open app, title bars like macOS. *Linux*
- **[Shortcuts](docs/MANUAL.md#settings--keyboard--shortcuts-the-shortcut-editor)** for every action and any app, set by
  pressing the keys. *Linux*; the keys on Windows are fixed.
- **[Your computer](docs/MANUAL.md#settings-connections-and-devices)**: Wi-Fi, Bluetooth, sound, power, and
  [sounds and alarms](docs/MANUAL.md#settings--ringtones). *Linux*: VPN, displays, keyboard, touchpad gestures and most
  of accessibility.
- **[Updates with one click](docs/MANUAL.md#settings--updates)**, tested before they are installed, and a way back. *Linux*; on Windows,
  download the new file.

On Linux nothing polls while idle: everything follows events, and timers stop when nothing needs them.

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

<sub>Pictures are drawn by the real code with sample data. Every page has its picture in the [manual](docs/MANUAL.md), which is written for Linux.</sub>

## Optional programs on Linux

Everything works without these, apart from the feature named: `cliphist` and `wl-clipboard` (clipboard history), `grim`
(screenshots), `wf-recorder` (recording), `brightnessctl` or `ddcutil` (brightness), `libnotify` (reminders and battery
notices). Volume and sounds use what PipeWire brings. [The whole list](docs/COMPATIBILITY.md#external-programs).

## Install for good on Linux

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
- On Linux, Hyprland only. Made on CachyOS (Arch); other systems are untested.
- On Windows, notifications of Windows itself still appear beside DynoShell's.

## Help

On Windows, `%LOCALAPPDATA%\DynoShell\log.txt` tells what went wrong; read it before you post it, it can hold names from
your computer. On Linux, `scripts/bug-report.sh` writes a file about this computer and the DynoShell on it; it holds no names, networks or places.
Problems with this copy belong in [its own issues](https://github.com/lacnka/dyno/issues), not in those of the original.

[CONTRIBUTING.md](CONTRIBUTING.md) explains how to change something, [SECURITY.md](SECURITY.md) how to report a security
problem.

## License

DynoShell is made by [falaaaaaaafel](https://github.com/falaaaaaaafel). GPL-3.0-or-later, see [LICENSE](LICENSE). [NOTICE](NOTICE) lists the bundled icons and logos; each OS logo is a trademark
of its owner. The default icons are based on [Lucide](https://lucide.dev) (ISC).
