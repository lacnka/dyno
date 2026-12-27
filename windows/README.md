# DynoShell for Windows

One program, `DynoShell.exe`. No Hyprland, no Linux, nothing else to install. Start it; the Island appears at the top of the screen.
Right-click its icon near the clock for **Start with Windows** and **Quit**.

| Keys | What |
| --- | --- |
| Alt + Space | Search, run or calculate |
| Win + Alt + C | Control Centre |
| Win + Alt + H | System information |
| Win + Alt + V | Keyboard, clipboard history, emoji |
| Win + Alt + N | Notifications |
| Win + Alt + P | Screenshot |
| Win + Alt + Q | Battery and power mode |
| Win + Alt + S | Settings |

## What is different from Linux

- The Island floats over a maximised app and keeps no strip of the screen free. A game or a film in fullscreen covers it.
- The lock screen comes after the one of Windows. Lock as always (Win + L, the Control Centre, sleep), sign in to Windows, and DynoShell's
  lock screen is there. Choose its passcode in **Settings > Lock Screen**; without one, Enter opens it. Forgot it? Click **Forgot passcode?**
  there and sign in to Windows once more. Windows stays the lock that protects your computer: DynoShell is an ordinary program, and someone
  who can sign in to your Windows can end it. While it is up it holds back Alt + Tab, Alt + F4 and the Windows key.
- Windows still shows its own notifications beside DynoShell's. Reading them needs your permission (Settings > Privacy & security > Notifications).
- Window tiling, window effects and blur behind glass belong to Hyprland, so their settings pages are not here.
- Windows opens its own page to connect a Bluetooth device that is already paired.

## Updates

DynoShell looks for a new version once a day (not on a metered connection), fetches it and tells you: a notification, a card on the lock screen, a dot
on the Settings button. **Settings > Updates > Update now** installs it; DynoShell closes and is back in about half a minute. **Go back** brings the
version from before, and that happens by itself if a new one does not start. It must be able to write in the folder `DynoShell.exe` is in.
What it fetched is in `%LOCALAPPDATA%\DynoShell\updates`, with `install.log`.

Settings are in `%APPDATA%\dynoshell`, the log is `%LOCALAPPDATA%\DynoShell\log.txt`.

## How it works

`stage.py` copies the shell and changes the few places that need it. `qml/Quickshell` is the part of Quickshell that the shell uses,
written for Windows. `dynowin/commands.py` answers the Linux commands of the shell with calls to Windows; no command is run in a Linux shell.
The `windows` workflow builds the program and tries it with simulated clicks and key presses (`dynowin/handtest.py`).

A release is a push to `main` with a higher number in `windows/VERSION`, and its notes in `docs/RELEASES.md` and `windows/RELEASE.md`. The workflow puts
`DynoShell.exe` and `update.json` (number, SHA-256, notes; made by `manifest.py`) on the release, and every DynoShell updates from there
(`dynowin/updater.py`). `test_update.py` updates a real one and goes back before anything is published.
