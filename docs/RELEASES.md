# DynoShell for Windows: every version

**[Download the newest](https://github.com/lacnka/dyno/releases/latest/download/DynoShell.exe)**

The numbers are those of the Windows version; it is made from [DynoShell by falaaaaaaafel](https://github.com/falaaaaaaafel/dynoshell) 1.5.0.
**2.0** would be a big redesign, **1.1** brings something new, **1.1.1** only fixes bugs. Up to 1.1.1 the program itself still says 1.5.0.

## 1.3.1 - 2026-12-28 (newest)

### Fixed
- DynoShell could run twice when it was started again while it was still starting, for example right after an update. The two lock screens then
  took the keyboard from each other, so the screen flickered and no passcode worked. Now there is only ever one.
- An update also closes a second DynoShell that an earlier version left running.

## 1.3 - 2026-12-27

### New
- **Make the Control Centre your own.** In **Settings > Control Centre** you choose which parts it shows and in which order: music, volume and
  brightness, Wi-Fi and Bluetooth, buttons. Drag them, or use the arrows.
- Choose its round buttons too, with four new ones: **Night Light**, **Mute**, **Lock** and **Settings**. More than six go in two rows.
- **Names under the buttons**, if you want them.
- A button beside the power button in the Control Centre opens that page.

## 1.2 - 2026-12-27

### New
- DynoShell updates itself. It looks for a new version once a day, fetches it, and then waits for you: **Settings > Updates > Update now**.
  It closes and comes back by itself in about half a minute, with your settings.
- A new version is announced by a notification, by a card on the lock screen and by a dot on the Settings button.
- **Go back** in Settings > Updates brings the version from before. If a new one does not start, that happens by itself.
- **Check for updates** in the menu of the icon near the clock.

## 1.1.2 - 2026-12-27

### Fixed
- The pills beside the Island (windows, music, the bell and the others) stayed after pointing at it. Now only the Island is there while it rests:
  they come when you point at it and go 2.5 seconds after you leave. To keep them always, turn off
  **Settings > Island & Popups > Around the Island > Only the Island at rest**.
- Settings > About shows the number of this version and what is new in it.

## 1.1.1 - 2026-12-27

### Fixed
- The Island stood still after Windows was locked and opened again.

## 1.1 - 2026-12-27

### New
- A second lock screen in DynoShell's style, after the one of Windows: large clock, your music, your picture and its own passcode.
  It comes after Win + L, after sleep and when you lock from the Control Centre. Set the passcode, or turn it off, in **Settings > Lock Screen**.
- **Forgot passcode?** on the lock screen: sign in to Windows again and the old passcode is gone.

### Known problem
- The Island stands still after Windows was locked and opened again (fixed in 1.1.1).

## 1.0.2 - 2026-12-26

### Fixed
- The Island sometimes stayed behind the other windows after a game or a film in fullscreen.
- After a fullscreen app closes, the keyboard goes back to your app and not to the Island.

## 1.0.1 - 2026-12-26

### Fixed
- The Island floats over a maximised app and does not push it down any more, also with a taskbar that hides itself.
- The cover of the playing song vanished from the small Island after pointing at it, and an empty space stayed.

### Known problem
- The Island can stay behind the other windows after a game or a film in fullscreen (fixed in 1.0.2).

## 1.0 - 2026-12-26

The first DynoShell for Windows.

### New
- The original interface in one program, `DynoShell.exe`, for Windows 10 and 11. No Hyprland, no Linux, nothing else to install.
- The Island with its popups: Control Centre, calendar, weather, notifications, search, clipboard and emoji, system information, power.
- Settings in a window of its own.
- Shortcuts, an icon near the clock, and **Start with Windows**.

### Known problems
- The Island keeps a strip at the top of the screen, so a maximised app starts below it (fixed in 1.0.1).
- The cover of the playing song vanishes from the small Island after pointing at it (fixed in 1.0.1).
- The Island can stay behind the other windows after a game or a film in fullscreen (fixed in 1.0.2).
