# DynoShell user manual

The complete guide to DynoShell 1.5.0: every part of the Island, every popup, every page and option of the
Settings window, the lock screen, the command line, where your files live and what to do when something goes
wrong. It is written for people who are new to Linux: no step assumes you already know the terminal.

Pictures are rendered from the real QML with sample data, in the dark theme. The light theme looks the same with
light colours. Defaults are the values a fresh install starts with.

[Back to the README](../README.md)

## Contents

- [Getting started](#getting-started)
  - [What DynoShell is](#what-dynoshell-is)
  - [What you need](#what-you-need)
  - [Install](#install)
  - [Start DynoShell for the first time](#start-dynoshell-for-the-first-time)
  - [Open Settings](#open-settings)
  - [Where your settings and files are stored](#where-your-settings-and-files-are-stored)
  - [Update DynoShell](#update-dynoshell)
  - [Remove DynoShell](#remove-dynoshell)
  - [If something goes wrong](#if-something-goes-wrong)
- [The Island](#the-island)
  - [The resting Island](#the-resting-island)
  - [Hover over the Island](#hover-over-the-island)
  - [Click the Island: the pill bar](#click-the-island-the-pill-bar)
  - [Close a popup](#close-a-popup)
  - [The pills around the Island](#the-pills-around-the-island)
  - [The mini media player](#the-mini-media-player)
  - [The volume and brightness HUD](#the-volume-and-brightness-hud)
  - [A new notification on the Island](#a-new-notification-on-the-island)
  - [Scrolling](#scrolling)
  - [If something goes wrong](#if-something-goes-wrong-1)
- [Popups](#popups)
  - [Control Centre](#control-centre)
  - [Calendar](#calendar)
  - [Weather](#weather)
  - [System Dashboard](#system-dashboard)
  - [Notifications](#notifications)
  - [Spotlight](#spotlight)
  - [Input popup](#input-popup)
  - [Power popup](#power-popup)
  - [Screen recording dialog](#screen-recording-dialog)
- [Lock screen](#lock-screen)
  - [How to lock the screen](#how-to-lock-the-screen)
  - [What it shows](#what-it-shows)
  - [How to unlock](#how-to-unlock)
  - [How to sleep, restart or shut down from the lock screen](#how-to-sleep-restart-or-shut-down-from-the-lock-screen)
  - [Use hyprlock instead](#use-hyprlock-instead)
  - [If something goes wrong](#if-something-goes-wrong-2)
- [Using the Settings window](#using-the-settings-window)
  - [Opening and closing it](#opening-and-closing-it)
  - [The sidebar](#the-sidebar)
  - [Tabs](#tabs)
  - [Searching](#searching)
  - [Using the keyboard](#using-the-keyboard)
  - [How your changes are saved](#how-your-changes-are-saved)
  - [Profiles, export and import](#profiles-export-and-import)
- [Settings: Look and Shell](#settings-look-and-shell)
  - [Settings > Appearance](#settings--appearance)
  - [Settings > Wallpaper](#settings--wallpaper)
  - [Settings > Icons](#settings--icons)
  - [Settings > Windows](#settings--windows)
  - [Settings > Window Look](#settings--window-look)
  - [Settings > Window Motion](#settings--window-motion)
  - [Settings > Workspaces](#settings--workspaces)
  - [Settings > App Rules](#settings--app-rules)
  - [Settings > Island & Popups](#settings--island--popups)
  - [Settings > Control Centre](#settings--control-centre)
  - [Settings > Notifications](#settings--notifications)
  - [Settings > Lock Screen](#settings--lock-screen)
  - [Settings > Weather](#settings--weather)
- [Settings: Connections and Devices](#settings-connections-and-devices)
  - [Settings > Wi-Fi](#settings--wi-fi)
  - [Settings > Bluetooth](#settings--bluetooth)
  - [Settings > Network](#settings--network)
  - [Settings > VPN](#settings--vpn)
  - [Settings > Display](#settings--display)
  - [Settings > Sound](#settings--sound)
  - [Settings > Keyboard](#settings--keyboard)
  - [Settings > Mouse & Touchpad](#settings--mouse--touchpad)
  - [Settings > Power](#settings--power)
- [Settings: General and Computer](#settings-general-and-computer)
  - [Settings > Date & Time](#settings--date--time)
  - [Settings > Ringtones](#settings--ringtones)
  - [Settings > Accessibility](#settings--accessibility)
  - [Settings > Hyprland](#settings--hyprland)
  - [Settings > Updates](#settings--updates)
  - [Settings > Backup & Reset](#settings--backup--reset)
  - [Settings > About](#settings--about)
  - [Settings > Keyboard > Shortcuts (the shortcut editor)](#settings--keyboard--shortcuts-the-shortcut-editor)
- [Command line and shortcuts](#command-line-and-shortcuts)
  - [Control DynoShell from a terminal](#control-dynoshell-from-a-terminal)
  - [Keyboard shortcuts](#keyboard-shortcuts)
- [Files and folders](#files-and-folders)
  - [Your settings: `~/.config/dynoshell/`](#your-settings-configdynoshell)
  - [The program: `~/.config/quickshell/dynoshell/`](#the-program-configquickshelldynoshell)
  - [Backups and update state: `~/.local/state/dynoshell/`](#backups-and-update-state-localstatedynoshell)
  - [The updater's copy of the source: `~/.local/share/dynoshell/`](#the-updaters-copy-of-the-source-localsharedynoshell)
  - [Other places](#other-places)
  - [Logs](#logs)
- [Troubleshooting and FAQ](#troubleshooting-and-faq)
  - [Starting, updating and going back](#starting-updating-and-going-back)
  - [Settings](#settings)
  - [The Island and popups](#the-island-and-popups)
  - [Wi-Fi, Bluetooth and sound](#wi-fi-bluetooth-and-sound)
  - [Notifications (Mako)](#notifications-mako)
  - [Lock screen](#lock-screen-1)
  - [Shortcuts and the command line](#shortcuts-and-the-command-line)
  - [Clipboard and privacy](#clipboard-and-privacy)
- [Glossary](#glossary)

## Getting started

### What DynoShell is

DynoShell is a desktop shell for the Hyprland window manager. A "shell" is the part of the desktop you look at and
click: the bar at the top, the clock, the menus, the notifications and the lock screen.

DynoShell puts all of this into one small black pill at the top centre of your screen. We call this pill the
**Island**. The Island grows and changes shape to show more: a row of buttons, a calendar, the weather, a Control
Centre, a search box (Spotlight) and more. Small extra pills sit beside the Island for your workspaces, the tray
icons, music and notifications.

DynoShell is written in QML and runs on Quickshell. You do not need to know either of these to use it.

The current version is **1.5.0** (it is written in the file `VERSION`).

![DynoShell: the Island with the pills beside it, the Control Centre, the Calendar and the Weather popup](images/hero-dark.webp)

**Windows:** download `DynoShell.exe`, see the [README](../README.md#windows). The rest of this chapter is for Linux.

**Linux:** get DynoShell from the original, [falaaaaaaafel/dynoshell](https://github.com/falaaaaaaafel/dynoshell).

### What you need

You need these three things. Without them DynoShell does not run.

| You need | Notes |
|---|---|
| Hyprland **0.55 or newer** | Let DynoShell be your Hyprland config, so that every setting works: the installer asks, and **Settings > Hyprland** offers it later. Your old file is kept. |
| Quickshell **0.3.x**, built for Qt **6.12** | Quickshell gives you the `qs` command. |
| A Wayland session | DynoShell shows one Island, on the main screen. Several monitors are not supported yet. |

DynoShell was made and tested on CachyOS (an Arch Linux system). Other systems (Fedora, Ubuntu, Debian, openSUSE)
have not been tested. X11 is not supported.

Everything else is **optional**. If a program is missing, only the feature that needs it is switched off. The
table below shows which program each feature uses.

| Program | What it is used for |
|---|---|
| `hyprctl`, `hyprlock`, `hyprshutdown` | Keyboard layouts, locking with hyprlock, logging out |
| `systemctl`, `systemd-inhibit` | Shut down, restart and sleep; Caffeine |
| `getent` | Your full name on the lock screen (without it, your user name is shown) |
| `makoctl`, `dbus-monitor` | Only when Mako runs already. Otherwise DynoShell receives the notifications itself |
| `notify-send` | Reminders and battery notices |
| `wl-paste`, `wl-copy`, `cliphist` | Clipboard history; copying a screenshot |
| `grim`, `wf-recorder`, `pactl` | Screenshot, screen recording, the microphone for recordings |
| `wpctl`, `brightnessctl` | The volume and brightness sliders in the Control Centre |
| `ddcutil` | The brightness slider also changes external monitors |
| `lspci` | The graphics card name in the System Dashboard |
| `localsend` | The LocalSend button in the Control Centre |
| `python3` | Settings > Updates and the `dynoshell-update` command |
| `git` | Updates that follow the main branch |

Tray and app icons come from the icon theme of your system. **Settings > Icons** has the choice.

The Weather popup gets its data from the internet (the free Open-Meteo service), so it needs a network connection.

To see which programs you have, run this in a terminal from the DynoShell folder. It only reports; it installs
nothing:

```sh
scripts/check-dependencies.sh
```

Each line starts with `FOUND`, `OPTIONAL` (not found, feature switched off) or `MISSING` (a required program is not
found).

### Install

1. Open a terminal.
2. Download DynoShell with git and go into its folder:

   ```sh
   git clone https://github.com/falaaaaaaafel/dynoshell.git
   cd dynoshell
   ```

3. Check what is installed (optional, changes nothing):

   ```sh
   scripts/check-dependencies.sh
   ```

4. See what the installer would do, without changing anything:

   ```sh
   scripts/install.sh --dry-run
   ```

5. Install:

   ```sh
   scripts/install.sh
   ```

The installer works in five steps and shows a progress bar:

1. **Checking your system.** It stops with "Quickshell (qs) was not found." if the `qs` command is missing. It lists
   the optional programs it finds, and warns if it cannot find `hyprland.lua`.
2. **Installing the shell.** It copies DynoShell to `~/.config/quickshell/dynoshell`. If an older copy is there, it is
   moved to a backup folder first (nothing is deleted). It also adds the `dynoshell-update` command to
   `~/.local/bin`.
3. **Hyprland: config, autostart and shortcuts.** On a first install it asks whether DynoShell may be your Hyprland
   config (default: yes). Your old config is kept and can come back at any time; see
   [Settings > Hyprland](#settings--hyprland). If you say no, it asks: "Write `~/.config/dynoshell/autostart.lua` so
   DynoShell starts with Hyprland?" (default: yes), and then "Add this line to `hyprland.lua`? (a backup is kept)"
   (default: no). On an update it does not ask about the config.
4. **Notifications (Mako).** If your Mako config does not have DynoShell's two sections, it warns that "without it
   every notification shows twice" and asks to add them (default: yes, a backup is kept).
5. **Done.** A box shows how to start DynoShell, whether autostart is set up, and how to remove it again.

Answer each question with `y` (yes) or `n` (no) and press Enter. Just pressing Enter picks the default (the capital
letter in `[Y/n]` or `[y/N]`).

#### Installer options

| Option | What it does |
|---|---|
| `-y`, `--yes` | Asks nothing. Every question gets its default, but none of the extras (Hyprland config, autostart, Mako, `hyprland.lua`) is added unless you also give its option. |
| `--hyprland-config` / `--no-hyprland-config` | Make DynoShell the Hyprland config (or do not, and do not ask). |
| `--autostart` / `--no-autostart` | Write (or do not write) `autostart.lua`. |
| `--mako` / `--no-mako` | Add (or do not add) the DynoShell sections to the Mako config. |
| `--add-to-hyprland` / `--no-hyprland` | Add (or do not add) one `dofile` line to `hyprland.lua`. |
| `--dry-run` | Show what would happen; change nothing. |
| `--no-color` | Plain text, no colours. |
| `--ascii` | No box-drawing or Unicode symbols. |
| `-h`, `--help` | Show the list of options. |
| `--version` | Show the version. |

### Start DynoShell for the first time

Start the installed copy with:

```sh
qs -c dynoshell --no-duplicate
```

`--no-duplicate` makes sure only one copy runs.

You can also run DynoShell straight from the downloaded folder, without installing:

```sh
qs --path "$PWD" --no-duplicate
```

#### Start DynoShell with Hyprland every time

If DynoShell is your Hyprland config (**Settings > Hyprland**), it starts by itself. Nothing more to do.

With a config of your own: if you let the installer write `autostart.lua` and add its line to `hyprland.lua`, DynoShell starts by itself when
Hyprland starts. Nothing more to do.

If you said yes to `autostart.lua` but no to editing `hyprland.lua`, add this line to `~/.config/hypr/hyprland.lua`
yourself (the installer's final box shows the exact line):

```lua
dofile("/home/YOUR-NAME/.config/dynoshell/autostart.lua")
```

Replace `/home/YOUR-NAME` with your home folder. `autostart.lua` starts DynoShell and also loads the keyboard shortcuts
you set in Settings.

#### What you see at first

- The **Island** at the top centre: your system's logo and the clock.
- If you have two or more workspaces with windows, a small **workspace pill** to its left.
- If apps have tray icons, a **tray pill** further left.
- The default look is **dark** with the **amber** accent colour.

The next chapter explains every part.

### Open Settings

Settings is a large window over your desktop. There are three ways to open it:

1. **With the mouse:** click the **logo** on the Island. The System Dashboard opens. Click the **gear** button at the
   top right of it.
2. **From a terminal:**

   ```sh
   qs -c dynoshell ipc call island settings
   ```

3. **With a keyboard shortcut**, after you give the "Settings" action a shortcut in **Settings > Keyboard >
   Shortcuts** (see [Command line and shortcuts](#command-line-and-shortcuts)).

Settings is an ordinary window: drag it by its top, resize it, put it beside other windows, or minimise it. To close
it, press **Escape** or click the red button.

Inside Settings:

- The pages are grouped in seven groups in the sidebar: **Look**, **Windows**, **DynoShell**, **Connections**,
  **Devices**, **General** and **This computer**.
- **Ctrl+F** searches all settings.
- **Ctrl+Page Down** or **Ctrl+Tab** goes to the next page; **Ctrl+Page Up** or **Ctrl+Shift+Tab** goes to the
  previous page.
- **Ctrl+1** to **Ctrl+9** open the first to ninth tab of a page that has tabs. **Ctrl+Shift+Page Down** and
  **Ctrl+Shift+Page Up** go to the next and the previous tab.

![The Settings window on the Appearance page](images/settings-dark.png)

### Where your settings and files are stored

| What | Where |
|---|---|
| Your settings | `~/.config/dynoshell/settings.json` |
| Your reminders | `~/.config/dynoshell/reminders.json` |
| Your keyboard shortcuts for Hyprland | `~/.config/dynoshell/keybinds.lua` (appears after you set a shortcut) |
| The autostart file | `~/.config/dynoshell/autostart.lua` (if you let the installer write it) |
| The installed shell | `~/.config/quickshell/dynoshell` |
| Backups of earlier installs | `~/.local/state/dynoshell/backups` |
| The updater's own copy of the source | `~/.local/share/dynoshell` |
| Screenshots | `~/Pictures/Screenshots` |
| Screen recordings | `~/Videos/ScreenRecordings` |

If you set `XDG_CONFIG_HOME`, DynoShell uses that folder instead of `~/.config`. Screenshots and
recordings go to your own Pictures and Videos folder, also when it has another name (`~/Gambar`): `XDG_PICTURES_DIR` and
`XDG_VIDEOS_DIR` from the environment, or else from `~/.config/user-dirs.dirs`.

Good to know about `settings.json`:

- It is outside the install folder, so updates never touch it.
- Changes are saved a moment after you make them.
- When DynoShell starts, it checks the file. A value that is out of range goes back to its default.
- If the file cannot be read, DynoShell leaves it alone and does not save over it. Fix or remove the file first.
- **Settings > Backup & Reset** can reset everything, export or import a settings file and keep named profiles.
  Reminders are not part of these.
- **Settings > About** shows who makes DynoShell, the project's badges, what is new, where your settings are stored and which optional programs are missing.

### Update DynoShell

#### The easy way: Settings > Updates

**Settings > Updates** checks for a new version once a day (never on a metered connection). It downloads and tests
the new version in the background, shows what is new, and then waits for you to click **Update now** or **At next
login**. Your settings are backed up first. If the new version does not start within 30 seconds, the old one comes
back by itself. **Go back** keeps the last 3 versions. When an update is ready, a small dot appears on the Settings
(gear) button in the System Dashboard.

The same from a terminal:

```sh
dynoshell-update              # check, download and self-test; installs nothing
dynoshell-update --apply      # install what is ready and restart DynoShell
dynoshell-update --status     # what is installed and what is ready
dynoshell-update --rollback   # go back to the version before
```

This needs `python3` (and `git` if you follow the main branch).

#### The manual way, with git

`qs -c dynoshell` runs the installed copy, not your downloaded folder. So `git pull` alone changes nothing that runs.
Do this instead:

1. Go to your downloaded DynoShell folder:

   ```sh
   cd dynoshell
   ```

2. Get the new version:

   ```sh
   git pull
   ```

3. Install it again (your settings are kept, the old install is backed up):

   ```sh
   scripts/install.sh --yes
   ```

4. Restart DynoShell:

   ```sh
   qs kill -c dynoshell; hyprctl eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
   ```

### Remove DynoShell

Run `scripts/uninstall.sh` from the DynoShell folder. It asks first (add `--yes` to skip the question). It moves
DynoShell to a backup instead of deleting it, and lists what it leaves behind. If DynoShell is your Hyprland config, the
config you had before is put back first.

### If something goes wrong

- **"Quickshell (qs) was not found."** Install Quickshell (a build that matches your Qt version), then run the
  installer again.
- **Shortcuts and window settings do nothing, and you have a `hyprland.conf`.** DynoShell needs the Lua config of
  Hyprland 0.55 or newer. Open **Settings > Hyprland** and press **Use DynoShell's config**, then log out and in again.
  Your old file is kept, and you can go back to it.
- **Every notification shows twice.** Mako still draws its own banner. Run the installer again and answer yes to the
  Mako question, or use **Settings > Notifications > Hide Mako's own banners**.
- **DynoShell crashes or stops after a system update.** Quickshell is built for one exact Qt version. After Qt is
  updated, install a Quickshell package built for the new Qt.
- **"The settings file could not be read"** (shown in Settings). The file is left untouched and changes cannot be
  saved. Fix or remove `~/.config/dynoshell/settings.json`, then restart DynoShell.
- **"The settings file was written by a newer DynoShell"**. You went back to an older version. Update again, or
  reset the settings.

## The Island

The Island is the pill at the top centre of your screen. Everything in DynoShell starts from it.

![The resting Island with a music cover, the logo, the clock and the date, and the waveform](images/island-dark.png)

### The resting Island

When you do nothing, the Island shows:

- **Your system's logo** (by default the CachyOS logo; change it in **Settings > Appearance > Operating System
  Logo**). Click the logo to open the **System Dashboard**.
- **The clock.** By default it uses 24 hours and a dot between hours and minutes (for example `12.15`). Change this
  in **Settings > Date & Time**.
- **A charging sign** next to the clock, when a charger is connected:
  - a **green lightning bolt** that glows and blinks very slowly (every 4 seconds) while the battery is charging;
  - a **white dot** that glows and blinks slowly while a charger is connected but nothing is charging (for example,
    the battery is full).
  
  Turn it off in **Settings > Island & Popups > Charging sign**.
- **Privacy dots:**
  - a **red dot** before the logo that blinks slowly while an app is using a microphone;
  - an **orange dot** after the clock while DynoShell is recording the screen.
  
  Turn them off in **Settings > Island & Popups > Microphone and recording dots**.

The blinking stops (the glow stays) when animations are off, reduced motion is on, or low resource mode is on.

The Island and everything that opens from it can have smooth corners, round ones, or hang from the top edge like a
notch: **Settings > Island & Popups > Shape**.

### Hover over the Island

Move the mouse pointer over the Island. It grows into a rounded box and shows the **date** under the clock. Move the
pointer away and it shrinks back.

### Click the Island: the pill bar

Click the Island (anywhere except the logo). It grows into a wide bar of buttons, called the **pill bar**. From left
to right:

| Button | What a click does |
|---|---|
| **Cover** (only while music or a video has a track) | Opens the Control Centre. |
| **Red dot** (only while a microphone is in use) | Nothing; it is a sign. |
| **Logo** | Opens the System Dashboard. |
| **Clock and date** | Opens the Calendar. |
| **Weather icon** | Opens the Weather popup. |
| **Battery** (an icon with the percentage inside, and a bolt while charging) | Opens the Power popup. |
| **Keyboard** (an icon and the layout code, for example `EN`) | Left click opens the Input popup. Right click or middle click switches to the next keyboard layout without opening anything (only when you have two or more layouts). |
| **Control Centre icon** (sliders) | Opens the Control Centre. |
| **Orange dot** (only while recording the screen) | Nothing; it is a sign. |

The keyboard button can show the icon and code, only the code, or only the icon: see **Settings > Keyboard > Layout
on the Island**. When the layout changes, the button gives a small nudge.

The button of the popup that is open is highlighted. Click the same button again to close the popup. Click another
button to switch to that popup. Only one popup is open at a time.

The pill bar closes by itself a short moment after the pointer leaves it (450 milliseconds by default), unless a popup
is open. Change this in **Settings > Island & Popups > Close delay**.

While the pill bar is open, the small pills beside the Island fade away.

![The workspace pill (workspace 3 focused, three others as dots) beside the resting Island](images/workspaces-dark.png)

### Close a popup

There are three ways:

1. Press **Escape**.
2. Click anywhere outside DynoShell. (That first click only closes the popup; it does not reach the app under it.)
3. Click the popup's button in the pill bar again.

While a popup is open, DynoShell holds the mouse and keyboard, so apps do not get clicks or key presses until it
closes.

### The pills around the Island

![The pills around the Island: workspaces, the Island with a cover, the waveform pill and the notification pill; below, the workspace number shown on a switch](images/island-pills-dark.png)

#### The workspace pill (left of the Island)

- Shows every workspace that has at least one window.
- The workspace you are on shows as its **number** in a coloured circle (a capsule for two digits). The others
  show as **dots**. The circle and dots are evenly spaced, with the same air at the ends as above and below.
- A named workspace shows its first two letters instead of a number.
- Click a dot to go to that workspace.
- It only appears when two or more workspaces have windows.
- Turn it off in **Settings > Island & Popups > Workspace pill**.

#### The workspace number on a switch

When you switch workspace, the Island turns for a moment (under one second) into a circle showing the new workspace
number. A two-digit number shows in a capsule instead. Turn it off in **Settings > Island & Popups > Number on
workspace switch**.

#### The tray pill (left of the workspace pill)

The tray shows icons of apps that run in the background (for example a chat app or a network tool).

- Up to **3 icons** are shown. If there are more, a small arrow appears. Click the pill to show all icons; click again
  to show only 3.
- **Left click** an icon: opens the app (or its menu, if the app only has a menu).
- **Middle click** an icon: the app's second action.
- **Right click** an icon: opens the app's menu (or the second action, if it has no menu).
- The pill only appears when at least one app has a tray icon.
- Turn it off in **Settings > Island & Popups > System tray**.

**Tray menus** are drawn in DynoShell's own style:

- Click an entry to choose it. The menu closes.
- An entry with an arrow opens a **submenu** in the same place. A **Back** row at the top takes you back.
- Entries can have a check box or a round radio mark.
- A long menu scrolls and fades at its edge.
- Click outside the menu to close it. Right click the same icon again to close it too.

![A tray menu drawn in DynoShell's style](images/tray-menu-dark.png)

#### The waveform pill (right of the Island)

- Appears while a music or video player has a track (playing or paused).
- Its bars move only while something plays.
- Click it to open the Control Centre with the media controls.
- Turn it off in **Settings > Island & Popups > Waveform pill**.

#### The clock pill (right of the Island)

Appears while a **timer** counts down, a **stopwatch** runs, an **alarm** is snoozed, or an alarm or timer rings.

- It shows the time left (timer), the time so far (stopwatch) or the alarm's name.
- While something rings it shows **Snooze** and **Stop**. Snooze waits the minutes set in
  **Settings > Ringtones > Alarms > Snooze for**; for a timer it adds one minute.
- Click it anywhere else to open the Calendar on the timer or stopwatch.
- It counts only while it is shown; with nothing running it is gone and costs nothing.

![The clock pill: a timer counting down, and an alarm ringing with Snooze and Stop](images/clock-pill-dark.png)

#### The notification pill (far right)

- A small round pill with a bell. It appears while there are notifications.
- **Left click:** opens the notification centre.
- **Right click:** clears all notifications at once.

### The mini media player

While a player has a track (playing or paused):

- The Island shows the **round cover** of the track on its left end. When you hover, the cover becomes a rounded
  square.
- The cover is a little see-through while paused.
- The pill bar also shows the cover on its left end. Click it to open the Control Centre.
- The waveform pill appears on the right.
- With **Settings > Appearance > Colours from the artwork** on (the default), the accent colour of the popups follows
  the cover's colours while media plays, and goes back to your theme when it stops.

Turn the mini player off in **Settings > Island & Popups > Mini media player**. The space around the cover is
**Cover padding** in the same page.

### The volume and brightness HUD

When the volume or the screen brightness changes (with keys, the Control Centre, or another app), the resting Island
shows a level bar for about 1.6 seconds:

- an icon (speaker, crossed-out speaker, or sun),
- a bar that fills to the level,
- the value, for example `40%`, or **Muted**.

It does not appear in the first seconds after DynoShell starts, and not while a popup is open. Turn it off in
**Settings > Island & Popups > Volume and brightness HUD**.

![The Island showing the volume level bar](images/manual-island-hud-dark.png)

### A new notification on the Island

When a notification arrives, the resting Island grows into a card. See [Notification banners](#notification-banners)
below.

### Scrolling

The Island and its pills do not use the scroll wheel. Scrolling works on the volume and brightness sliders in the
Control Centre, inside lists, and on the time field of the reminder form.

### If something goes wrong

- **No workspace pill.** It needs two or more workspaces that hold a window. Check that it is on in **Settings >
  Island & Popups**.
- **No tray pill.** No app shows a tray icon, or it is turned off in Settings.
- **The red microphone dot never shows.** It uses `pactl`. If `pactl subscribe` keeps stopping, DynoShell turns the
  dot off.
- **Tray icons look wrong or empty.** Choose another icon theme in **Settings > Icons**.

## Popups

Each popup opens out of the Island. This chapter has one section per popup. On a screen that is too low for a popup,
such as 1366 x 768 or a high scale, it is drawn a little smaller, so that all of it fits.

### Control Centre

The Control Centre holds the music controls, volume and brightness, Wi-Fi, Bluetooth, quick buttons and the power
menu.

**How to open it:**

- Click the Island, then the **Control Centre** button (sliders icon) at the right of the pill bar.
- Click the **waveform pill**, or the **cover** in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle control-centre`
- With a shortcut (suggested: **SUPER+C**, after you set it in Settings > Keyboard > Shortcuts).

![The Control Centre with the media card, volume and brightness, Wi-Fi and Bluetooth, and the quick buttons](images/manual-popup-control-centre-dark.webp)

#### What you see

From top to bottom (the parts below the header can be moved or taken out, see
[Settings > Control Centre](#settings--control-centre)):

1. **Header:** the title **Control Centre**, a round button that opens **Settings > Control Centre**, and a round **power button**.
2. **Power row** (hidden until you click the power button): four round buttons:
   - **Shut down** (red),
   - **Restart** (orange),
   - **Log out** (green),
   - **Lock**.
3. **Media card:**
   - the cover (or a placeholder), with a blurred copy of the cover as the background;
   - the track title (or **Nothing playing**), the artist (or **Play music to get started**) and the album;
   - **Previous**, **Play/Pause** and **Next** buttons;
   - a progress bar at the bottom (it shows the position; you cannot drag it).
   
   A larger version of this card can be turned on in **Settings > Control Centre > Large media card**.
4. **Volume and brightness:**
   - **Volume** row: a speaker icon, a slider and the value. Click the icon to mute or unmute.
   - **Brightness** row: a sun icon, a slider and the value. Brightness never goes below 5%.
     It sets every screen: the one of a laptop and each external monitor that can be set
     ([Settings > Display](#settings--display) has a slider for each).
   - A row shows **n/a** and is dimmed when its program (`wpctl`; `brightnessctl` or `ddcutil`) did not answer.
5. **Wi-Fi card** and **Bluetooth card**, side by side. Each shows an icon (filled while the radio is on), its name
   and one status line:
   - **Unavailable** (no adapter),
   - **Off**,
   - the name of the network or device you are connected to (or **Connected**),
   - **Not connected**.
   
   Click a card to open its details below it (see the next sections). The other card dims.
6. **Quick buttons**: a row of icon tiles. These six are there at first:

   | Tile | What it does | Needs |
   |---|---|---|
   | **Do Not Disturb** (moon) | Holds notification banners. Highlighted while on. | nothing |
   | **Caffeine** (cup) | Keeps the computer from going idle (no automatic sleep or screen lock). Highlighted while on. | `systemd-inhibit` |
   | **Screenshot** | Takes a picture of the whole screen, saves it and copies it to the clipboard. | `grim`, `wl-copy` |
   | **Screen Recording** | Starts or stops a screen recording. Right click for options. | `wf-recorder` |
   | **LocalSend** | Opens the LocalSend app. | `localsend` |
   | **Dark Mode** | Switches between dark and light. Highlighted while dark. | nothing |

   Four more can be added in **Settings > Control Centre > Buttons**:

   | Tile | What it does | Needs |
   |---|---|---|
   | **Night Light** | Turns the night light on and off, with the warmth and hours of **Settings > Display**. Highlighted while on. | `hyprsunset` |
   | **Mute** | Turns the sound off and on. Highlighted while muted. | `wpctl` |
   | **Lock** | Locks the screen at once. | nothing |
   | **Settings** | Opens the Settings window. | nothing |

   With more than six there are two rows. Do Not Disturb and Caffeine show a crossed-out icon while off. A tile whose program is missing is dimmed and does
   nothing.

#### How to change the volume or brightness

1. Open the Control Centre.
2. Do one of these:
   - drag the slider;
   - click a spot on the slider;
   - scroll the mouse wheel over the slider (2% per step; scrolling sideways does nothing).
3. To mute, click the speaker icon. Click it again to unmute.

#### How to control music

1. Start playing music in any player.
2. Open the Control Centre.
3. Click **Play/Pause**, **Previous** or **Next** on the media card.

#### How to connect to a Wi-Fi network

1. Open the Control Centre.
2. Click the **Wi-Fi** card. The Wi-Fi details open. DynoShell scans for networks while the details are open.
3. If Wi-Fi is off, click the switch at the top to turn it on.
4. To look again, click the **scan** button (it spins while scanning).
5. Find your network. Each row shows the name and a status line such as `Available · WPA2 · 72%` (status, security
   type, signal strength). The list is sorted: connected first, then saved networks, then by signal.
6. Click **Connect** on the row.
7. If the network needs a password, the **Connect to Wi-Fi** box appears:
   1. Type the password in the **Password** field.
   2. Click **Show** to see what you typed (click **Hide** to hide it again).
   3. Click **Connect** (it shows **Connecting...**), or **Cancel** to stop.
8. When it works, the row shows **Connected** and is highlighted.

#### How to disconnect from or forget a Wi-Fi network

- **Disconnect:** click **Disconnect** on the connected row.
- **Forget** (remove a saved network that is not connected):
  1. Click **Forget** on the row.
  2. The box **Forget network?** asks: Remove "*name*" from saved networks?
  3. Click **Forget** to remove it, or **Cancel**.

#### How to use Bluetooth

1. Open the Control Centre and click the **Bluetooth** card.
2. Turn Bluetooth on with the switch at the top if it is off.
3. Click the **scan** button to look for devices. Put your device in pairing mode.
4. Each row shows the device name and **Connected**, **Pairing...**, **Paired device** or **New device**. The list
   shows connected devices first, then paired ones, then the rest from A to Z.
5. Click the button on the row:
   - **Pair** for a new device,
   - **Connect** for a paired device,
   - **Disconnect** for a connected device.
6. To remove a paired device that is not connected, click **Forget**. The box **Forget device?** asks: Remove
   "*name*" from paired devices? Click **Forget** or **Cancel**.

Click the Wi-Fi or Bluetooth card again to close its details. Closing the Control Centre stops the scanning.

#### How to take a screenshot

1. Open the Control Centre.
2. Click the **Screenshot** tile.
3. The picture is saved as `~/Pictures/Screenshots/screenshot-DATE-TIME.png` and copied to the clipboard, so you can
   paste it straight away.

#### How to record the screen

1. (Optional) To include your microphone: **right click** the **Screen Recording** tile. The **Screen Recording** box
   opens. Turn on **Microphone** ("Include microphone audio in your screen recordings."). Click **Done**.
2. Click the **Screen Recording** tile. A 3-second countdown runs on the tile. Click again during the countdown to
   cancel.
3. Recording starts. The tile is highlighted and an orange dot appears on the Island.
4. To stop, click the tile again (or use the "Screen recording" shortcut or `ipc call toggles recording`). The tile
   dims while the video is being finished; more clicks then do nothing.
5. The video is saved as `~/Videos/ScreenRecordings/recording-DATE-TIME.mkv`, and a notification says **Recording
   saved** with the file name. MKV plays in most video players (mpv, VLC, Celluloid) and editors; to get an MP4 file,
   run `ffmpeg -i recording.mkv -c copy recording.mp4`.

With the microphone on, wf-recorder never finishes by itself (a limit of wf-recorder), so DynoShell ends it after
about 3 seconds; the notification still says **Recording saved**. Without the microphone, if the recorder has not
finished within 5 seconds, DynoShell stops it and the notification says **Recording stopped**. Either way the video
is saved; the last second may be missing.

You cannot change the microphone setting while recording. The box then says: "Stop the current recording before
changing this setting."

#### How to keep the computer awake (Caffeine)

1. Click the **Caffeine** tile. It is highlighted while on.
2. Click it again to turn it off.

By default Caffeine stays on until you turn it off. To make it stop by itself, set **Settings > Control Centre >
Caffeine turns itself off after**.

#### How to shut down, restart, log out or lock

1. Open the Control Centre.
2. Click the round **power button** at the top right. The power row slides open.
3. Click one of the four buttons:
   - **Lock** locks the screen at once (no question).
   - **Shut down**, **Restart** and **Log out** ask first.
4. A confirmation box appears:

   | Button | Title | Message | Confirm button |
   |---|---|---|---|
   | Shut down | Shut down? | Your computer will be powered off. | Shut down |
   | Restart | Restart your computer? | Your computer will restart. | Restart |
   | Log out | Log out? | Your current desktop session will end. | Log out |

5. Click the confirm button to go ahead, or **Cancel**. While the action starts, the button says **Working...**.

Closing the Control Centre (Escape or a click outside) cancels a waiting confirmation. Click the power button again to
hide the power row.

![The Shut down? confirmation box in the Control Centre](images/manual-power-confirm-dark.png)

#### If something goes wrong

- **A quick tile is dimmed and does nothing.** Its program is missing (for example `grim` for Screenshot). Install it
  and restart DynoShell. Screen readers read the reason, for example "Needs grim and wl-copy (not installed)".
- **A slider shows n/a.** `wpctl` (volume), or both `brightnessctl` (laptop screen) and `ddcutil` (external monitor) for
  the brightness, are missing or did not answer. **Settings > Display > Brightness** says why for each monitor.
- **A Wi-Fi row says "Incorrect password. Try again."** Type the password again in the box.
- **A Wi-Fi row shows an error** in red at the start of its status line: **Authentication timed out**, **Device
  disconnected**, **Connection failed**, **Network lost** or **Unable to connect**. Click **Connect** to try again.
- **"Unable to start connection."** The connection could not be started at all. Try again.
- **"No networks found. Try scanning."** Click the scan button.
- **"No Bluetooth devices found."** Make sure your device is in pairing mode and click the scan button.
- **"Unable to forget this network." / "Unable to forget this device."** The removal failed; try again.
- **Lock does nothing and the box "The screen could not be locked" appears** with "The lock program did not start."
  Click **Try again**. See [Lock screen](#lock-screen).
- **Screenshot, recording, Caffeine or Do Not Disturb fails without a message.** These failures are written to the
  terminal. Start DynoShell from a terminal (`qs -c dynoshell --no-duplicate`) and look for lines starting with
  `[QuickToggle]`, for example "Unable to read Mako modes." or "Unable to acquire idle inhibition.".
- **Recording with microphone fails** with "The default audio source is a monitor. Select a microphone input first."
  Choose a microphone as the input in **Settings > Sound**.

### Calendar

The Calendar shows the month, your reminders and world clocks.

**How to open it:**

- Click the Island, then the **clock and date** in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle calendar`

It always opens on today.

![The Calendar with the month, reminders and analog world clocks](images/calendar-dark.png)

#### What you see

1. **Header:**
   - the time, large;
   - the full date, for example "Monday, 21 December 2026";
   - the week number, for example **Week 52**;
   - a round **+** button to add a reminder.
2. **Month line:** the month and year, with arrows to go to the previous and next month.
3. **Day names**, starting on Monday by default (change it in **Settings > Date & Time > Week starts on**).
4. **Month grid:**
   - the chosen day is filled with the accent colour;
   - today, when not chosen, has an accent ring;
   - up to three coloured **dots** under a day that has reminders;
   - week numbers on the left, if turned on in **Settings > Date & Time > Week numbers**.
5. **The chosen day:** its name as a title, a **Today** link (only when another day is chosen), and its reminders.
   Each reminder shows:
   - a **ring** to tick it off (one-off reminders) or a dot (repeating reminders);
   - the title (greyed out when done);
   - the time, or **All day**, plus how it repeats (for example "09:00 · Every week").
   
   With no reminders it says **No reminders. Press + to add one.**
6. **World clocks** (up to 4): small analog clocks with a red second hand, light by day and dark by night in that
   place. Under each: the city name and the time difference to you.

#### How to see another day or month

1. Click the arrows on the month line to change the month.
2. Click a day in the grid to choose it. Its reminders appear below.
3. Click **Today** to go back to today.

#### How to add a reminder

1. Choose the day in the grid.
2. Click the round **+** button.
3. The **New Reminder** form opens over the calendar. Fill it in:
   1. **Title** (needed).
   2. **Notes** (optional).
   3. **Date**: use the left and right arrows to move one day back or forward.
   4. **All day**: switch on for a reminder without a time (it alerts at 09:00).
   5. **Time**: type a time such as `14:30`. You can also type `7:5`, `0705` or `7.05` (all read as 07:05). Press the
      **Up** or **Down** arrow key, or scroll the mouse wheel over it, to change it by 5 minutes.
   6. **Repeat**: **Never**, **Daily**, **Weekly**, **Monthly** or **Yearly**.
   7. **Alert**: **At time**, **5 min**, **15 min** or **1 hour** before.
   8. **Colour**: click one of the coloured circles (the accent colour, red, orange, yellow, green, blue or purple).
4. Click **Add** (or press **Enter**). Click **Cancel** (or press **Escape**) to leave without saving.

#### How to edit or delete a reminder

1. Choose the day of the reminder.
2. Click the reminder. The **Edit Reminder** form opens.
3. Change what you want and click **Save**.
4. To delete it, click **Delete Reminder** at the bottom of the form.

#### How to tick off a reminder

Click the ring in front of a one-off reminder. Click again to undo.

#### What happens at the reminder's time

- A notification appears with the title (or "Reminder") and the buttons **Snooze 10 min** and **Done**.
  - **Snooze 10 min** shows it again in 10 minutes.
  - **Done** ticks off a one-off reminder.
- If you chose an early alert, a notification "In *N* min: *title*" (with "Coming up soon." if there are no notes)
  appears first, with a **Done** button.
- Reminders that fell due while the computer was off or asleep are shown once, together, as **Missed reminder** (or
  "*N* missed reminders"), at the next start or unlock.
- Nothing is checked while the screen is locked; unlocking checks at once.

Reminders are kept in `~/.config/dynoshell/reminders.json`. Profiles, imports and Reset do not touch them.

![The New Reminder form over the Calendar](images/manual-reminder-editor-dark.png)

#### How to add world clocks

World clocks are set in **Settings > Date & Time**, tab **World clocks** (**Add a world clock**). The Calendar shows up
to 4. Turn them off with **World clocks in the calendar**.

#### Timer and stopwatch

Next to the chosen day's title are two small buttons, **Timer** and **Stopwatch**. Each one shows its card where the
reminders are; press it again to go back to the reminders. A running one shows a dot (•) on its button.

- **Timer:** pick a length (1, 3, 5, 10, 15, 25 or 30 minutes, or 1 hour). The card then shows the time left, a bar,
  and **Pause** / **Resume**, **+1 min** and **Cancel**. When it ends, the Island rings with **Snooze** (+1 minute)
  and **Stop**, and the timer tone plays (see **Settings > Ringtones**).
- **Stopwatch:** **Start**, **Pause**, **Resume**, **Lap** and **Reset**. The last two laps show under the time.
- Both keep running when the popup is closed: the clock pill beside the Island shows them.
- Alarms are set in **Settings > Ringtones > Alarms**.

![The Calendar's timer card](images/calendar-timer-dark.png)

#### If something goes wrong

- **"Give the reminder a title."** Type a title.
- **"Use a real date and time."** The time is not valid. Type it like `09:30`.
- **"That time has already passed."** A one-off reminder must be in the future.
- **"There are already 200 reminders. Remove some first."** Delete old reminders.
- **"Reminders are still loading. Try again in a moment."** Wait a second and try again.
- **"reminders.json could not be read, so reminders are paused and the file is left as it is. Fix or remove
  …reminders.json and restart DynoShell."** The file is damaged. Fix it, or move it away, then restart DynoShell.
- **"Reminders could not be saved (…)."** DynoShell could not write the file. Check that your config folder is
  writable.
- **"Reminders are not available."** The reminder service is not running.
- **World clocks show "…"** The time difference is not known yet.

### Weather

The Weather popup shows the weather now, the next hours and the next 5 days. The data comes from Open-Meteo; no
account or key is needed.

**How to open it:**

- Click the Island, then the **weather icon** in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle weather`

![The Weather popup on a rainy afternoon: the sky with the weather now, the next hours as a ribbon and five days as bars](images/weather-dark.webp)

#### What you see

The popup takes its colours from the weather, not from your theme: slate blue in the rain, bright blue on a clear day,
violet in a storm, deep navy at night. The part below the sky is light or dark, as you chose in **Settings >
Appearance**.

1. **The sky:** your location (by default "Jakarta, Indonesia"), the temperature in large thin figures, the weather
   in words (for example "Partly cloudy") and a line with "Feels" temperature · humidity · wind speed. Behind it the
   sky moves for five seconds as the popup opens: sun rays or stars turn, clouds and fog drift, rain or snow falls,
   and a storm flashes twice. Then it stays still. With motion turned off it does not move at all.
2. **The next 12 hours:** one sentence, for example "Rain easing around 18:00", and a ribbon with a piece of sky for
   each change of weather. Every other hour has its temperature and time below. **Click an hour** to see that hour at
   the top: its temperature, its weather and the chance of rain. A small mark shows which hour you see.
3. **The next 5 days:** one sentence, for example "Dry again from Saturday", and a column for each day: the weather,
   the highest temperature, a bar and the lowest temperature. All bars share one scale, so a warmer day stands higher.
   Their colour is the temperature itself: blue when it freezes, yellow when it is mild, orange when it is hot. The
   dot on today's bar is the temperature now.
4. **"Weather data by Open-Meteo"** and a **refresh** button at the bottom.

#### How to set your location and units

1. Open **Settings > Weather**.
2. Type your **Location** and **Country code**.
3. Choose **Temperature** (Celsius or Fahrenheit) and **Wind speed** (km/h, m/s, mph or knots).
4. Open the Weather popup. A new location or unit loads a new forecast.

#### How to refresh

The forecast is kept for 30 minutes. To get a new one sooner, click the **refresh** button at the bottom. It
also goes back to the weather now.

If a refresh fails, the older forecast stays, and the line at the bottom says "Not updated" with the reason.

#### If something goes wrong

While loading, the popup shows **Loading the forecast** and your location. Without any forecast to show it says
**Weather unavailable**, the reason, and "Check that you are online, or set your location in Settings.", with a
**Try again** button. The reasons are:

| Message | What to do |
|---|---|
| Set a location in Settings > Weather. | Type a location in Settings > Weather. |
| Location not found. | Check the spelling of the place and the country code. |
| Unable to find the location. | The location search failed. Check your internet, then **Try again**. |
| Network connection failed. | You are offline. Connect, then **Try again**. |
| The weather service did not answer in time. | It took more than 20 seconds. **Try again** later. |
| Unable to load weather forecast. | The service gave an error. **Try again** later. |
| Invalid weather response. / Weather data is incomplete. | The service sent something unexpected. **Try again** later. |

### System Dashboard

The System Dashboard shows facts about your computer and how busy it is. It also has buttons for Spotlight and
Settings.

**How to open it:**

- Click the **logo** on the resting Island.
- Or click the Island, then the **logo** in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle dashboard`
- With a shortcut (suggested: **SUPER+D**).

![The System Dashboard](images/dashboard-dark.webp)

#### What you see

1. **Header:**
   - a **search** (magnifying glass) button on the left: opens Spotlight;
   - the title **System Information**;
   - a **gear** button on the right: opens Settings. A small dot on it means an update is ready (or the updater has a
     problem).
2. **Identity card:** your system's logo and name, your computer's name and the Linux version, and how long the
   computer has been on (for example "Up 1d 2h", or "Uptime unknown").
3. **Three round gauges:** **Memory**, **Storage** and **Battery** ("Unavailable" with no battery).
4. **Live readings** with small graphs:
   - **CPU usage** in percent, with the CPU temperature (or "No temperature sensor");
   - **Network**: download (↓) and upload (↑) speed.
5. **Hardware:**
   - **CPU** with the number of threads, and the processor name;
   - **GPU**: the graphics card;
   - **Swap**: how full it is ("None" if you have no swap);
   - **Load average** for 1, 5 and 15 minutes.

The readings update only while the dashboard is open. At first it may show "Updating system information...".

Colours warn you: a reading that needs attention turns orange (warning) or red (critical).

#### How to open Settings or Spotlight from here

1. Open the System Dashboard.
2. Click the **gear** for Settings, or the **magnifying glass** for Spotlight.

#### If something goes wrong

- **GPU is empty or wrong.** The GPU name needs `lspci`.
- **"No temperature sensor".** Your computer does not report a CPU temperature that DynoShell can read.
- **Values show "--".** The value is not available yet or cannot be read.

### Notifications

DynoShell shows notifications in two places: as a **banner** on the Island when they arrive, and in the
**notification centre**. It works together with the Mako notification program.

#### Set up Mako first

Without this step, every notification appears twice (once by Mako, once by DynoShell).

1. Open **Settings > Notifications**.
2. Under **Hide Mako's own banners**, click **Add to Mako config**. It backs up your Mako config and adds two
   sections.
3. Run `makoctl reload` in a terminal (if the page does not do it for you).

The installer can also do this (see [Install](#install)).

#### Notification banners

When a notification arrives, the resting Island grows into a card that shows:

- the app's icon and name,
- the title and the text,
- up to two **action buttons** in a row (for example "Reply"),
- a **close** (×) button.

How to use it:

- Click the card to open the notification centre.
- Click an action button to send that action to the app.
- Click × to close the banner.
- Do nothing: it goes away after 4 seconds.

No banner appears for an app you have muted, or (during Do Not Disturb) for anything except **critical**
notifications. The notification is still kept in the centre.

**Settings > Accessibility** can also make the Island's edge flash twice in the accent colour when a notification
arrives (a visual alert).

#### The notification centre

**How to open it:**

- Click the **notification pill** (the bell, right of the Island).
- Click a banner.
- From a terminal: `qs -c dynoshell ipc call island toggle notifications`

![The notification centre with notifications grouped by app](images/notifications-dark.webp)

**What you see:**

1. **Header:** a bell, **Notifications**, a line such as "3 notifications from 2 apps" (or **You are all caught
   up**), and **Clear all**.
2. **One group per app:** the app's name, how many, **Muted** if muted, and a **Mute** / **Unmute** button.
3. **One card per notification:** the app icon, app name, title and text, up to two action buttons (the first is the
   main one, in the accent colour) and a dismiss (×) button.
4. With nothing to show (for example, opened by a shortcut): **No notifications**.

Long lists scroll and fade softly at their edges.

**How to:**

- **Dismiss one notification:** click its ×.
- **Clear all:** click **Clear all** in the header, or right click the notification pill.
- **Use an action:** click its button.
- **Mute an app:** click **Mute** next to its name. Its notifications still appear in the centre, but never as a
  banner. Click **Unmute** to undo.

The centre shows only what Mako still holds. When Mako lets a notification expire, it leaves the centre too. To keep
notifications until you dismiss them, set `default-timeout=0` in your Mako config.

#### Do Not Disturb

Do Not Disturb (DND) holds banners, both Mako's and DynoShell's. **Critical** notifications still show a banner.
Everything is still kept in the notification centre.

**How to turn it on or off:**

- Click the **Do Not Disturb** tile (moon) in the Control Centre, or
- run `qs -c dynoshell ipc call toggles dnd`, or
- use the "Do Not Disturb" shortcut once you set one.

**How to turn it on automatically every night:**

1. Open **Settings > Notifications**.
2. Turn on **Do Not Disturb schedule**.
3. Set **Schedule starts at** and **Schedule ends at** (defaults: 22:00 and 07:00).

The schedule only turns off what it turned on itself. If you turned DND on by hand, the end of the schedule leaves it
on.

#### If something goes wrong

- **Every notification shows twice.** Mako's sections are missing. See "Set up Mako first" above.
- **No banners at all after a crash.** Mako kept DynoShell's mode. Run `makoctl mode -r dynoshell`. The next start of
  DynoShell sets it again correctly.
- **Notifications disappear from the centre.** Mako expired them. Set `default-timeout=0` in the Mako config.

### Spotlight

Spotlight is a search box. Use it to start apps, do quick sums and run terminal commands.

**How to open it:**

- Open the System Dashboard and click the **magnifying glass**.
- From a terminal: `qs -c dynoshell ipc call island toggle spotlight`
- With a shortcut (suggested: **SUPER+space**).

The search field is ready for typing as soon as Spotlight opens.

![Spotlight with the search field and the category chips](images/manual-popup-spotlight-dark.webp)

#### What you see

1. **Search field** with the hint "Search, run or calculate", a **Run** button (only in command mode) and a **close**
   (×) button.
2. **Category chips:** **All**, **Internet**, **Development**, **Graphics**, **Multimedia**, **Office**, **System**,
   **Utilities**. The row scrolls sideways if they do not fit.
3. One of:
   - **App results:** each with the app's name and a short description. Best match first.
   - A **Calculator** card with the answer.
   - A **command** card with the command's output.
   - A help card: **Start typing to find an app** (or **No apps match "…"**) with two hints: `> ls` (run) and `12*4`
     (calculate).

#### How to start an app

1. Open Spotlight.
2. Type part of the app's name (for example `fire` for Firefox). Spotlight also searches the app's other names,
   keywords and description, and finds close spellings.
3. Optional: click a category chip to show only that kind of app.
4. Click the app, or:
   - press **Down** / **Up** to select a result (selection starts with the first arrow press), then **Enter**;
   - or just press **Enter** to open the first result.
5. Spotlight closes and the app starts.

#### How to calculate

1. Type a sum, for example `12*4` or `(3+4)^2`.
2. The **Calculator** card shows the answer.

You can use numbers, `+`, `-`, `*`, `/`, `%`, `^` and brackets. Up to 64 characters.

#### How to run a command (commands mode)

1. Type `>` followed by a command, for example `> ls`.
2. Press **Enter** or click **Run**.
3. The card shows "Executing command...", then **Command output** with what the command printed, or **Command error**.
   A command that prints nothing shows "Command completed.".

Spotlight runs only what you type and submit. It never runs anything with administrator rights.

#### Keyboard use

| Key | What it does |
|---|---|
| Typing | Searches. |
| **Down** / **Up** | Selects the next or previous app result. |
| **Enter** | Opens the selected (or first) app, or runs the command in command mode. |
| **Escape** | Stops the command that runs. Without one it closes Spotlight. |

#### If something goes wrong

- **"No apps match …"** Try fewer letters or choose **All** in the categories.
- **"Enter a command first."** You typed `>` with nothing after it.
- **"Command is too long."** / **"Command contains an invalid character."** Shorten or fix the command.
- **"A command is already running."** Wait for the last one to end.
- **"Command failed with exit code N"** The command itself failed. Check it in a terminal.
- **No calculator card.** The text is not a sum, or has letters in it.

### Input popup

The Input popup has three pages: **Keyboard** layouts, **Clipboard** history and **Emoji**.

**How to open it:**

- Click the Island, then the **keyboard** button in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle input`
- With a shortcut (suggested: **SUPER+period**).

On the left is a sidebar titled **Input** with the three pages. Click one to switch.

![The Input popup on the Keyboard page](images/manual-popup-input-dark.png)

#### Keyboard page

**What you see:**

- **Keyboard input** with "Manage your active keyboard layout".
- **Active layout** card: the layout code on a key cap, and your keyboard's name.
- **Available layouts**: your layouts, each with a coloured code badge; the active one has a check mark.
- **Add keyboard input** button.
- A line with the result of the last change, for example "Layout added.".

**How to switch layout:**

1. Click a layout under **Available layouts**.

Or, without opening the popup: right click or middle click the keyboard button in the pill bar to go to the next
layout.

**How to add a layout:**

1. Click **Add keyboard input**.
2. A list opens with a search field ("Search language..."). Type a language, for example `German`.
3. Click the layout. The line under the list says "Layout added.".
4. Click the back button at the top to return.

To remove or reorder layouts, use **Settings > Keyboard > Layouts**.

**If something goes wrong:**

- **"Layout already added"**: it is in your list already.
- **"At least one layout is needed"**: you cannot remove the last layout.
- **"No matching layouts"**: try another search word.
- **"Unable to change the keyboard layouts."**: Hyprland did not accept the change (it needs `hyprctl`).

#### Clipboard page

The clipboard history keeps what you copy (text and pictures) so you can copy it again later.

**What you see:**

- **Clipboard** title and a **Clear** button.
- A search field ("Search clipboard").
- The list of copied items, newest first. A **delete** button appears on the right of a row when you hover it.

**How to copy an old item again:**

1. Open the Clipboard page.
2. Optional: type in the search field to find it.
3. Click the item. It is put back on the clipboard.
4. Paste it in your app as usual (for example Ctrl+V).

**How to delete items:**

- One item: hover it and click its delete button.
- Everything: click **Clear**. This happens at once, without a question.

**Privacy:** recording is on by default. The history is stored **unencrypted** in your cache folder by `cliphist`.
Copies that a password manager marks as secret (the type `x-kde-passwordManagerHint`) are never stored. To stop
recording, turn off **Settings > Control Centre > Record clipboard history**. If you already run your own
`wl-paste --watch cliphist store`, DynoShell does not start a second one.

**If something goes wrong:**

- **"No clipboard items"**: nothing copied yet, or recording is off.
- **"Unable to read clipboard history"**: `cliphist` is missing or failed.

#### Emoji page

**What you see:**

- **Emoji** title and a search field ("Search emoji").
- **Recent**: the last emoji you used (up to 12).
- A row of categories: **All**, **Smileys & Emotion**, **People & Body**, **Animals & Nature**, **Food & Drink**,
  **Travel & Places**, **Activities**, **Objects**, **Symbols**, **Flags**.
- The emoji grid.

**How to insert an emoji:**

1. Open the Emoji page.
2. Type a word in the search field (for example `heart`), or click a category.
3. Click the emoji. It is copied to the clipboard and added to **Recent**.
4. Paste it in your app (for example Ctrl+V).

If the search finds nothing it says **No emoji found**. Emoji are drawn with the "Noto Color Emoji" font; install it if
emoji look like empty boxes.

#### Special characters

Special characters (such as accented letters and symbols) are not in the Input popup. You find them in **Settings >
Keyboard**, tab **Typing**, section **Special characters**.

### Power popup

The Power popup shows your battery and lets you choose a power mode.

**How to open it:**

- Click the Island, then the **battery** in the pill bar.
- From a terminal: `qs -c dynoshell ipc call island toggle power`

![The Power popup with the battery gauge, the three power modes and battery details](images/manual-popup-power-dark.webp)

#### What you see

1. **Battery header:** a gauge, the battery level (or **No battery**), the state and the time.
   - States: **Charging**, **On battery**, **Fully charged**, **Plugged in**, **Battery empty**, **Battery
     unavailable** or **Unknown**.
   - Time: for example "Full in 1 h 10 min" or "2 h 5 min remaining".
2. **Power mode** with three cards:

   | Card | Means |
   |---|---|
   | **Lite** | Balanced |
   | **Eco** | Saver (saves battery) |
   | **Max** | Performance |

   The chosen mode is filled with the accent colour. **Max** shows **Unavailable** and is dimmed if your computer
   does not offer a performance mode.
3. **Battery details:** **Power rate**, **Battery health** and **Energy**.

#### How to change the power mode

1. Open the Power popup.
2. Click **Lite**, **Eco** or **Max**.

#### If something goes wrong

- **"No battery"**: your computer (for example a desktop PC) has no battery. The power modes still work if your
  system supports them.
- **"Estimate unavailable"**, **"Power rate unavailable"** or **"Unavailable"** under health: the battery does not
  report this value.
- **Nothing happens when you click a mode**: your system's power-profiles service did not accept it.

More battery options (automatic power saver, low and full battery notices, what happens when idle) are in **Settings
> Power**.

### Screen recording dialog

This small box sets whether screen recordings include your microphone.

**How to open it:** open the Control Centre and **right click** the **Screen Recording** tile.

#### What you see

- The title **Screen Recording**.
- A **Microphone** switch with "Include microphone audio in your screen recordings."
- A **Done** button.

#### How to record with your microphone

1. Right click the **Screen Recording** tile.
2. Turn on **Microphone**.
3. Click **Done**.
4. Click the **Screen Recording** tile to start (see the Control Centre section).

DynoShell uses your default microphone (as reported by `pactl`).

#### If something goes wrong

- **The switch cannot be changed** and the text says "Stop the current recording before changing this setting.":
  stop the recording first.
- **"Unable to find the default microphone."** or **"The default audio source is a monitor. Select a microphone input
  first."** (in the terminal log): choose a real microphone as your input in **Settings > Sound**.

## Lock screen

DynoShell has its own lock screen. It is on by default. While the screen is locked, no window is shown and no app gets
your keys or clicks, on every screen.

![The lock screen: large clock, now playing, your picture and the password field over a blurred desktop](images/lock-screen.png)

### How to lock the screen

Any of these:

1. Open the Control Centre, click the **power button**, then **Lock**.
2. Use your "Lock screen" shortcut. DynoShell does **not** bind one by itself. Choose one in **Settings > Lock Screen >
   Lock shortcut** or **Settings > Keyboard > Shortcuts** (for example SUPER+L). If your `hyprland.lua` already gives
   that key to another lock program, remove it there first; two binds on one key would start two lock programs.
3. Click **Lock now** in **Settings > Lock Screen**.
4. From a terminal: `qs -c dynoshell ipc call lock lock`
5. Automatically when idle, if you set this in **Settings > Power**.
6. Before sleep, if **Settings > Lock Screen > Lock before sleep** is on.

When you lock, the Island shrinks into a round pill with a **padlock**; the shackle snaps shut.

### What it shows

- **Top right:** Wi-Fi and battery status.
- **Date and a large clock**, for example "Saturday 19 December".
- **Now playing** (only while a track exists): the cover, title, artist and **Previous**, **Play/Pause** and **Next**
  buttons. Only playback can be controlled.
- **Your picture**: the file `~/.face` if it exists, otherwise your initials on a disc.
- **Your full name** (it needs `getent`).
- **The password field** ("Enter Password") with an arrow button.
- A line under the field for messages.
- **Sleep**, **Restart** and **Shut Down** buttons at the bottom.
- Behind everything, a blurred picture of your desktop.

### How to unlock

1. Type your normal login password.
2. Press **Enter** (or click the arrow).
3. While it is checked, a spinner replaces the arrow. The field is cleared at once.
4. If the password is right, the padlock pops open and the desktop comes back.

Press **Escape** to clear what you typed. Click on an empty part of the screen to put the cursor back in the password
field.

The password is checked by your system (PAM, the `login` setup). It is never stored, logged or shown. Copying from
the field is blocked. There is no command to unlock: only the password unlocks.

### How to sleep, restart or shut down from the lock screen

1. Click **Sleep**, **Restart** or **Shut Down**.
2. A box asks **Sleep now?**, **Restart your computer?** or **Shut down your computer?**.
3. Click **Sleep** / **Restart** / **Shut Down** to go ahead, or **Cancel** (Escape also closes the box).

### Use hyprlock instead

Turn off **Settings > Lock Screen > Use DynoShell lock screen**. Locking then runs `hyprlock`.

### If something goes wrong

**Messages under the password field:**

| Message | What it means |
|---|---|
| Incorrect password. Try again. | The password was wrong. Type it again. |
| Too many attempts. Wait a moment, then try again. | The system paused attempts after several wrong passwords (often `pam_faillock`). Wait. |
| The password check did not answer. Try again. | The check took too long. Try again. |
| The password check could not start. | The system's password check (PAM) could not start. |
| The password could not be checked. | Another problem. Your system's own message may be shown instead, which says more. |
| Sleep did not work / Restart did not work / Shut Down did not work | The power action failed. |

**The screen does not lock:**

- **"The screen could not be locked (is another lock screen running?)."** Another lock program holds the lock, or
  Hyprland refused. Close the other program.
- **"The lock screen is not ready."** Try again in a moment.
- Your Quickshell may be built without the lock screen parts (PAM, session lock, screen copy). Then turn off **Use
  DynoShell lock screen** and lock with `hyprlock`.

**DynoShell stopped while the screen was locked:**

The screen stays locked (that is on purpose) and Hyprland shows its own warning. DynoShell prepared for this before
locking, so a restarted DynoShell locks again and asks for your password. To restart it:

1. Press **Ctrl+Alt+F3**. A text login appears.
2. Log in with your user name and password.
3. Run:

   ```sh
   hyprctl --instance 0 eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
   ```

4. Press **Ctrl+Alt+F1** (or the number your desktop was on) to go back.
5. Unlock with your password.

## Using the Settings window

The Settings window is where you change almost everything in DynoShell. It is a window like that of any app: it can
float, follow the layout, fill the screen, and stay open while you try out what you changed.

![The Settings window with the sidebar, the search field and a page with tabs](images/manual-settings-window-dark.png)

### Opening and closing it

You can open Settings in three ways:

1. Open the **System dashboard** and click its round **Settings** button (the gear).
2. Give the **Settings** action a keyboard shortcut in **Settings > Keyboard > Shortcuts**, then press it.
3. In a terminal, run `qs -c dynoshell ipc call island settings`.

To close it, press **Escape** or click the red button at the top left. When Settings is already open behind other
windows, minimised or on another workspace, the same three ways bring it to you.

When you close the window, it forgets what you typed in the search field. When you open it again, it shows the
same page as before, freshly loaded. Anything a page started (for example a Wi-Fi or Bluetooth scan) stops when
the window closes.

### Moving and resizing it

The first time, Settings floats in the middle of the screen. After that it opens the way you left it: floating at the
same place and size, in the layout, maximised or fullscreen.

| What you do | What happens |
|---|---|
| Drag the top of the window | Moves it. On Hyprland 0.55 this does nothing: hold **Super** and drag instead. |
| Double-click the top of the window | Maximises it, and back. |
| Drag an edge or a corner | Resizes it, when **Resize by dragging the border** is on (**Settings > Windows**, Moving tab), or with Super and the right mouse button. |
| Red button | Closes it. |
| Yellow button | Minimises it into the [window pill](#around-the-island-tab) beside the Island. |
| Green button, or a right click on the top | Opens a menu: halves, quarters and the centre of the screen, maximised, fullscreen, floating or in the layout, always on top, another workspace. |

All shortcuts for windows work on it too. Its border, corners and shadow follow your window settings. It
needs a room of at least 640 by 420 px.

### The sidebar

The sidebar on the left lists every page, in seven groups. The group names are shown in capital letters.

| Group | Pages |
|---|---|
| Look | Appearance, Wallpaper, Icons |
| Windows | Windows, Window Look, Window Motion, Workspaces, App Rules |
| DynoShell | Island & Popups, Control Centre, Notifications, Lock Screen, Weather |
| Connections | Wi-Fi, Bluetooth, Network, VPN |
| Devices | Display, Sound, Keyboard, Mouse & Touchpad, Power |
| General | Date & Time, Ringtones, Accessibility |
| This computer | Hyprland, Updates, Backup & Reset, About |

Click a page to open it. The page name and a one-line summary appear at the top of the page. The sidebar scrolls
when there are more pages than fit.

Many pages start with a small picture. It acts out a change once when you change something. On some pages
(for example Accessibility) a round **play** button shows it again.

### Tabs

Long pages are split into **tabs**. The tabs sit in a row under the page title. Click a tab to show it. Each page
remembers the tab you last used while DynoShell runs.

### Searching

The **Search settings** field is at the top of the sidebar.

1. Click the field, or press **Ctrl+F**.
2. Type a word, for example `zoom`, `dns` or `profile`.
3. Up to eight results appear. Each shows the name of the option and, under it, the page it is on.
4. Click a result, or use **Up** and **Down** to pick one and press **Enter**.

Settings then opens the right page and the right tab. It opens any folded group that holds the option, scrolls to
it, and lights it up for a moment.

**How search finds things.** Every word you type must be the start of a word in the option's name, the page name or
a list of extra keywords. So `night` finds the night light, and `time` finds the clock and time zone options. You do not need the
exact name: for example `color`, `blind` or `greyscale` all find **Colour filter**. Results whose name starts with
what you typed come first, then names that contain it, then shorter names. Each page name is also a result.

If nothing matches, the list says `No settings match "…".` Press **Escape** once to clear the field. Press it again
(with the field empty) to close Settings.

### Using the keyboard

| Keys | What they do |
|---|---|
| Ctrl+F | Jump to the search field |
| Up, Down, Enter | Pick and open a search result |
| Ctrl+Page Down or Ctrl+Tab | Next page in the sidebar |
| Ctrl+Page Up or Ctrl+Shift+Tab | Previous page in the sidebar |
| Ctrl+1 … Ctrl+9 | Open the first … ninth tab of the page |
| Ctrl+Shift+Page Down, Ctrl+Shift+Page Up | Next, previous tab of the page |
| Tab, Shift+Tab | Move to the next, previous control. A ring shows where you are |
| Space or Enter | Press the button, flip the switch, pick the choice, open the dropdown list |
| Arrow keys | Move a slider one step; on the sidebar or the tabs, go to the next page or tab |
| Up, Down, Page Up, Page Down, Home, End | Move in an open dropdown list |
| A few letters | Jump to an entry in a long dropdown list (for example the font list) |
| Escape | Close a dropdown, clear the search, or close Settings |

### How your changes are saved

There is no **Save** or **Apply** button for most options. A change takes effect at once.

- **DynoShell's own options** (look, Island, clock, and so on) are written to `settings.json` automatically, a
  moment after you stop changing them. The file is replaced in one step, so it is never half-written.
- **Text fields** keep what you type when you press **Enter** or leave the field.
- **Hyprland options** (zoom, cursor, key repeat, shortcuts, displays and so on) are sent to the running Hyprland
  at once. They are also written to small `.lua` files in `~/.config/dynoshell/` (see
  [Files and folders](#files-and-folders)).
- **System options** (time zone, automatic time, system language) are changed by the system itself. The system
  asks for the administrator password first.

Some options moved to a new page in version 1.0. Where an option used to be, a grey row says where it went, for
example "Zoom the screen gets a shortcut in Keyboard". Click the row to go there.

### Profiles, export and import

**Settings > Backup & Reset** keeps named **profiles** (sets of look and layout options), exports your settings to a
file, imports them again and resets everything to the defaults. See
[Settings > Backup & Reset](#settings--backup--reset) for each step.

---

## Settings: Look and Shell

This chapter covers the first three groups in the sidebar of the Settings window:

- **Look**: Appearance, Wallpaper and Icons.
- **Windows**: Windows, Window Look, Window Motion, Workspaces and App Rules.
- **DynoShell**: Island & Popups, Control Centre, Notifications, Lock Screen and Weather.

To open the Settings window, click the logo on the Island to open the System dashboard, then click the gear button. You can also run this command in a terminal:

```sh
qs ipc call island settings
```

A few keys work everywhere in the Settings window:

| Keys | What they do |
|---|---|
| Ctrl+F | Jump to the search field. |
| Ctrl+Page Down or Ctrl+Tab | Go to the next page in the sidebar. |
| Ctrl+Page Up or Ctrl+Shift+Tab | Go to the previous page in the sidebar. |
| Ctrl+1 to Ctrl+9 | Open the first to ninth tab of the page. |
| Ctrl+Shift+Page Down, Ctrl+Shift+Page Up | Go to the next, the previous tab of the page. |
| Escape | Close the Settings window. |

Every change is saved by itself. There is no "Save" or "Apply" button, except where this chapter says so.

Some pages have a small picture at the top (a "preview"). It shows what the page sets. When animations are on, it has a round play button in its bottom-right corner. Click it to play the preview again.

Some rows only point somewhere else. They read like "Text contrast has moved to Accessibility". Click such a row to open that option in its new place.

---

### Settings > Appearance

This page sets the colours of DynoShell: dark or light, the accent colour, the backgrounds, the logo on the Island, the animations, the shadows and liquid glass. Open it from **Look > Appearance** in the sidebar.

![The Appearance page in dark mode, showing the accent themes](images/settings-dark.png)

The **Appearance mode** choice sits above the tabs, so you can see it on every tab.

| Option | What it does | Default |
|---|---|---|
| Appearance mode | Dark or light surfaces for the Island, popups and the Settings window. Choices: **Dark**, **Light**. | Dark |

#### Colours tab

The accent is the colour of switches, sliders, highlights and the Island's accents. Every theme is checked for readable text in dark and light mode.

| Option | What it does | Default |
|---|---|---|
| Accent theme | A grid of round colour swatches, one per theme. Click a swatch to use it. The name of the chosen theme (or the one under the pointer) is shown next to the words "Accent theme". The swatches are grouped in families: **Classic**, **Blue**, **Cyan and teal**, **Green**, **Yellow and orange**, **Red and pink**, **Purple**, **Neutral and earth**, and **Your colour** (your own custom colour, set below). There are over 60 themes. | Amber (in the Classic family) |
| Surprise me (button) | Picks another theme at random and uses it. | – |
| Custom colour | Type any colour as `#RRGGBB`, for example `#FF6F61`, then press Enter. DynoShell builds a readable theme from its hue, so very dark or very light colours work too. Typing a colour also switches the accent to **Your colour**. | #4F8CFF |
| Custom colour hue | Slider from 0° to 359°. Turns the custom colour around the colour wheel and uses it. Moving it also switches the accent to **Your colour**. | The hue of your custom colour |

#### Surfaces & media tab

**Surfaces**: how the backgrounds of the Island, popups and the Settings window look.

| Option | What it does | Default |
|---|---|---|
| Surface tint | Mixes a little of the accent into the backgrounds and outlines. Choices: **None**, **Subtle**, **Strong**. | None |
| Text contrast has moved to Accessibility (link) | Opens **Settings > Accessibility**, Vision tab, at **Text contrast**. | – |
| Dark surfaces | **Black** suits OLED screens and matches the hardware notch look. **Graphite** is a softer dark grey. Light mode is not affected. | Black |
| Outline around surfaces | A thin line around the Island and its pills. It keeps them apart from a dark wallpaper or a black screen edge. | Off |
| Outline width | Slider from 0.5 px to 2.0 px, in steps of 0.5 px. Only works while **Outline around surfaces** is on. | 1.0 px |

**Media colours**

| Option | What it does | Default |
|---|---|---|
| Colours from the artwork | While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays. | On |

#### Island identity tab

| Option | What it does | Default |
|---|---|---|
| Operating System Logo | A dropdown list of 76 logos (for example Arch Linux, Fedora, Ubuntu, Apple macOS / iOS, Microsoft Windows 11, Linux (Tux)). The chosen logo is shown on the DynoShell Island. | CachyOS |
| Interface font has moved to Accessibility (link) | Opens **Settings > Accessibility**, Vision tab, at **Interface font**. | – |

#### Motion tab

The tab starts with a preview that plays the current motion settings.

| Option | What it does | Default |
|---|---|---|
| Enable animations | Animated transitions throughout the shell. | On |
| Reduced motion has moved to Accessibility (link) | Opens **Settings > Accessibility**, Motion tab, at **Reduced motion**. | – |
| Low resource mode | Reduces visual effects and the animation workload. | Off |
| Animation speed | Slider from 0.50× to 2.00×, in steps of 0.05. Only works while animations are on and reduced motion is off. | 1.15× |
| Motion preset | How movements start and settle. Choices: **Snappy**, **Smooth**, **Gentle spring**. Only works while animations are on and reduced motion is off. | Snappy |

#### Shadows tab

The tab starts with a preview that shows the shadow.

![The Shadows tab in dark mode](images/settings-shadows-dark.png)

| Option | What it does | Default |
|---|---|---|
| Enable shadows | Turns shadows on or off on all shared surfaces (the Island, pills and popups). | On |
| Shadow colour | Click the row to open it. **Theme colour**, **Lighter**, **Darker**, the two **Neighbour hue** choices and **Opposite hue** are made from your theme and change with it. **Black** and **White** stay as they are. **Own colour** opens a colour field, a hue bar and a box for a code like `#FF6F61`. | Theme colour |
| Tint strength (inside Shadow colour) | Slider from 0 % (black) to 100 % (the full colour). | 70 % |
| Shadow style | A ready-made shape: **Soft**, **Deep**, **Crisp**, **Side light** or **Glow**. It sets the sliders below; only **Glow** also changes the colour. No button is marked when you made a shape of your own. | Soft |
| Opacity | Slider from 0.00 to 1.00. How strong the shadow is. Only works while shadows are on. | 0.28 |
| Blur | Slider from 0 px to 48 px. How soft the shadow edge is. Only works while shadows are on. | 24 px |
| Shape and position (fold-out) | Click to open. It holds the three sliders below. | Closed |
| Spread | Slider from 0 px to 16 px. | 0 px |
| Horizontal offset | Slider from −24 px to 24 px. Moves the shadow left or right. | 0 px |
| Vertical offset | Slider from −24 px to 24 px. Moves the shadow up or down. | 8 px |

#### Glass tab

**Liquid glass** makes panes of glass of the Island, its pills, the popups and the menus. What is behind them shows through, blurred by Hyprland, and light catches the rim. It is off at first. The picture at the top shows the glass before you turn it on.

![The Glass tab in dark mode, with the ready-made kinds of glass](images/settings-glass-dark.png)

The glass needs blur: turn on **Blur behind windows** on **Settings > Window Look > Blur**. Without it, and in low resource mode, everything stays solid, and this tab says so. The Settings window, the Weather popup and the lock screen are never glass.

**Ready-made glass** sets all options under it with one click. What you made yourself stays there as the tile **Yours**.

| Kind | What it is |
|---|---|
| Regular | Clear enough to see through, always easy to read. |
| Clear | Hardly any colour. Text can be hard to read over a busy desktop. |
| Frosted | Milky, with a fine grain and a soft rim. |
| Tinted | Glass in the colour of your theme. |
| Thick | A heavy pane with a wide, deep rim. |
| Prism | The rim splits the light into a rainbow. |
| Smoked | Dark and calm. Only a hint of what is behind it. |
| Edge light | The whole rim glows in the colour of your theme. |

| Option | What it does | Default |
|---|---|---|
| Liquid glass | Turns the glass on and off. | Off |
| Glass popups, Glass pills, Glass menus | Which surfaces are glass besides the Island. | On |
| How clear the glass is | Slider from 0 % to 100 %, for the Island and its pills. | 40 % |
| How clear popups are | The same for popups and menus. | 40 % |
| Keep text readable | The glass gets no clearer than its text needs over the brightest and the darkest desktop. The tab says where it is held. | On |
| Colour in the glass, How much colour | A theme colour or your own, and how strong it is. | None (0 %) |
| Grain | Fine specks, as on frosted glass. | 0 % |
| Light on the rim | How bright the lit side of the rim is. | 60 % |
| Where the light comes from | 0° is the top, 90° the right. | 330° |
| Light on the far side | What comes out again on the other side of the pane. | 55 % |
| Width of the rim | Slider from 50 % to 300 %. | 100 % |
| Thickness of the glass | How deep the shade and the glow reach into the pane. | 50 % |
| Rainbow on the rim | Splits the light into its colours. | 0 % |
| Colour of the light | White, a theme colour or your own. | White |
| Only the wallpaper shows through | Windows under the glass are left out. Calmer, and less work for the graphics card. | Off |
| Solid on battery power | Rests the glass while the computer is unplugged. | Off |
| Back to regular glass (button) | Takes every option of the glass back to its default. | – |

How strong the blur is counts for windows and glass together: **Settings > Window Look > Blur**. For app windows there is the style **Liquid glass** on the Styles tab there.

#### How to

**Make the shadow black again**

1. Open **Settings > Appearance**, **Shadows** tab.
2. Click **Shadow colour**.
3. Click **Black**.

**Switch between dark and light**

1. Open **Settings > Appearance**.
2. Under **Appearance mode**, click **Dark** or **Light**.

**Choose an accent colour**

1. Open **Settings > Appearance** and stay on the **Colours** tab.
2. Point at a swatch to see its name next to "Accent theme".
3. Click the swatch you like. A tick appears on it.
4. Not sure? Click **Surprise me** to try a random theme.

**Use your own colour**

1. On the **Colours** tab, click the **Custom colour** field.
2. Type a colour such as `#FF6F61` and press Enter.
3. Or drag the **Custom colour hue** slider until you like the colour.
4. The accent switches to **Your colour** by itself.

**Change the logo on the Island**

1. Open the **Island identity** tab.
2. Click the **Operating System Logo** dropdown.
3. Scroll the list and click your system's logo.

**Make the shell feel faster or calmer**

1. Open the **Motion** tab.
2. Drag **Animation speed**. Smaller numbers are faster, larger numbers are slower.
3. Pick a **Motion preset**: **Snappy**, **Smooth** or **Gentle spring**.
4. Click the play button on the preview to see the result.

**Turn off all animations**

1. Open the **Motion** tab.
2. Turn off **Enable animations**.

#### If something goes wrong

| What you see | What it means and what to do |
|---|---|
| Under Custom colour: "Use six hexadecimal digits, for example #FF6F61." | The text you typed is not a colour. Type `#` and six digits or letters from A to F, for example `#4F8CFF`. |
| Under Motion preset: "The current preset turns animations off. Pick a preset above to turn them back on." | An older settings file chose a preset that switches animations off. Click **Snappy**, **Smooth** or **Gentle spring**. |
| Under Motion preset: "The current preset is "…". Pick a preset above to change it." | An older settings file holds a preset that has no button. Click one of the three presets. |
| Animation speed and Motion preset are greyed out. | Animations are off, or reduced motion is on. Turn on **Enable animations**, and check **Settings > Accessibility**, Motion tab, **Reduced motion**. |
| Outline width is greyed out. | Turn on **Outline around surfaces** first. |
| The shadow sliders are greyed out. | Turn on **Enable shadows** first. |

---

### Settings > Wallpaper

DynoShell can draw the picture behind your windows itself. It can use one picture for every display or a different one for each, and change the picture on a timer. This is off at first. Open it from **Look > Wallpaper** in the sidebar.

![The Wallpaper page in dark mode, Parallax tab, with a warning about another wallpaper program](images/settings-wallpaper-dark.png)

The **Draw the wallpaper** switch sits above the tabs, so you can see it on every tab.

| Option | What it does | Default |
|---|---|---|
| Draw the wallpaper | DynoShell draws the wallpaper itself, behind every window. Off leaves it to your own wallpaper program. | Off |

If another wallpaper program is running at the same time, a warning box appears under this switch (see "If something goes wrong" below).

#### Picture tab

| Option | What it does | Default |
|---|---|---|
| Preview | A small screen that shows the chosen picture with the current position, background colour and dimming. It says "No picture chosen" when there is none. | – |
| Set the picture for | One picture for every display, or a different one for each. Choices: **Every display**, then the name of each connected display. | Every display |
| Picture folder | The folder that holds your wallpapers, for example `~/Pictures/Wallpapers`. Its pictures, and the pictures in the folders inside it, are shown below and used by the slideshow. The line under the field says how many pictures were found (at most the first 2000). | Empty. When the page opens, DynoShell looks for a wallpaper folder by itself (your Pictures folder, `~/Pictures/Wallpapers` and the like) and fills it in. |
| Pictures | Small pictures (thumbnails) from the folder. Click one to use it. 18 are shown at first; click **Show more (…)** to see more. Only shown when the folder holds pictures. | – |
| Picture file | Or type the full path of one picture, for example `~/Pictures/Wallpapers/forest.jpg`, and press Enter. Empty the field to show only the **Background colour**; with one display chosen above, that display goes back to the common picture. | Empty |
| Use the common picture here (button) | Only shown when **Set the picture for** names one display and that display has its own picture. Removes that display's own picture, so it shows the picture used for every display. | – |

#### Look tab

| Option | What it does | Default |
|---|---|---|
| Picture position | How the picture fits the screen. Choices: **Fill the screen (crop)**, **Fit inside (bars)**, **Stretch**, **Centre, actual size**, **Tile**. | Fill the screen (crop) |
| Background colour | Shown around a picture that does not fill the screen, and when there is no picture. Type it as `#RRGGBB`. | #101014 |
| Dim the wallpaper | Slider from 0 % to 60 %, in steps of 5 %. Darker makes windows and text stand out. | 0 % |
| Change the picture | A slideshow of the folder's pictures, in name order or shuffled. Choices: **Never**, **Every 5 minutes**, **Every 15 minutes**, **Every 30 minutes**, **Every hour**, **Every 3 hours**, **Every day**. | Never |
| Shuffle | Picks the next picture at random instead of in name order, never the same one twice in a row. Only works while the slideshow is on. | Off |
| Pause on battery | Keeps the current picture while running on battery. The slideshow goes on when the charger is plugged in. Only works while the slideshow is on. | Off |

A note at the bottom says: "The picture is decoded once, at the size of the screen, and then costs nothing: no timer runs unless the slideshow is on."

#### Parallax tab

With parallax, the picture is a little larger than the screen and slides when you switch workspace. Workspace 1 shows one end, the last workspace the other end. Each display follows its own workspace.

| Option | What it does | Default |
|---|---|---|
| Slide on workspace switch | Turns the sliding on. It moves only when the workspace changes; nothing runs in between. | Off |
| Slide distance | Slider from 2 % to 30 %. How much larger than the screen the picture is. More means a longer slide and a closer crop. Only works while sliding is on. | 10 % |
| Workspaces across the picture | Slider from 2 to 20. The workspace at the far end of the picture. Higher workspaces stay there. Only works while sliding is on. | 10 |
| Slide direction | Choices: **Sideways**, **Up and down**. Only works while sliding is on. | Sideways |

#### How to

**Let DynoShell draw your wallpaper**

1. Open **Settings > Wallpaper**.
2. Turn on **Draw the wallpaper**.
3. On the **Picture** tab, check that **Picture folder** shows the folder with your pictures. If not, click the field, type the folder (for example `~/Pictures/Wallpapers`) and press Enter.
4. Click a picture in the **Pictures** grid.

**Use a different picture on each display**

1. On the **Picture** tab, open **Set the picture for** and choose the name of one display.
2. Click a picture in the grid. Only that display changes.
3. Repeat for the other displays.
4. To go back to the shared picture on one display, choose it and click **Use the common picture here**.

**Change the picture every hour**

1. Open the **Look** tab.
2. Open **Change the picture** and choose **Every hour**.
3. Turn on **Shuffle** if you want a random order.
4. On a laptop, turn on **Pause on battery** to save power.

**Show bars instead of cutting off the picture**

1. Open the **Look** tab.
2. Open **Picture position** and choose **Fit inside (bars)**.
3. To change the colour of the bars, type a new colour in **Background colour**, for example `#000000`, and press Enter.

**Make the picture slide when you change workspace**

1. Open the **Parallax** tab.
2. Turn on **Slide on workspace switch**.
3. Set **Workspaces across the picture** to the number of workspaces you use.
4. Choose **Sideways** or **Up and down** under **Slide direction**.

#### If something goes wrong

| What you see | What it means and what to do |
|---|---|
| A box: "swww-daemon also draws a wallpaper" (or another program name such as hyprpaper, swaybg, mpvpaper, wpaperd or awww-daemon) | Two programs draw a wallpaper at the same time, so either one may cover the other. Click the **Stop …** button in the box. Then remove the line that starts that program from your `hyprland.lua`, so it does not come back at the next login. |
| "No folder chosen yet. Type the folder that holds your wallpapers." | Type a folder in **Picture folder** and press Enter. |
| "Use a full folder path, for example ~/Pictures/Wallpapers." | The folder must start with `/` or `~/`. |
| "The folder could not be read" (sometimes followed by the system's reason) | The folder does not exist or you may not open it. Check the spelling, or choose another folder. |
| "No pictures (JPEG, PNG, WebP, BMP, GIF) in this folder or the folders inside it." | Put pictures of these kinds in the folder, or choose another one. |
| Under Picture file: "Use a full path, for example ~/Pictures/forest.jpg." | Type the whole path, starting with `/` or `~/`. |
| Under Background colour: "Use #RRGGBB, for example #101014." | Type `#` and six digits or letters from A to F. |
| "The wallpaper is not available in this window." | The wallpaper service is not running in this Settings window. Restart DynoShell and open the page again. |
| Shuffle and Pause on battery are greyed out. | Choose a time in **Change the picture** first. |

---

### Settings > Icons

This page changes how DynoShell's icons look. You can pick one of 16 icon styles for all of them, take the app icons from an icon theme installed on your computer, and change single icons one at a time. The battery and the logo on the Island always keep their own drawings. Open it from **Look > Icons** in the sidebar.

![The Icons page in dark mode, Style tab, with Phosphor chosen](images/settings-icons-dark.png)

#### Style tab

At the top, a large row of everyday icons shows the chosen style, with its name. Under it, every style is a card with six icons drawn in that style. Click a card to use that style everywhere: the Island, the popups, the lock screen and Settings.

| Option | What it does | Default |
|---|---|---|
| Icon style | Choices: **Lucide** (built in), **Phosphor**, **Phosphor Light**, **Phosphor Bold**, **Phosphor Fill**, **Phosphor Duotone**, **Material Rounded**, **Material Rounded Fill**, **Fluent**, **Fluent Fill**, **Tabler**, **Tabler Fill**, **Solar**, **Heroicons**, **Iconoir**, **Hugeicons**. Each card says whether the style uses lines, filled shapes or two tones, and its licence. | Lucide |

All 16 styles come with DynoShell, so they work without an internet connection. Only the styles you use are read from disk. Their licences are in `assets/icon-styles/LICENSES.txt`.

#### App icons tab

| Option | What it does | Default |
|---|---|---|
| Icon theme for apps | The icon theme for app icons in Spotlight, the tray and notifications. The list shows the icon themes installed in `~/.local/share/icons`, `~/.icons` and `/usr/share/icons`, for example Papirus or Adwaita. **Same as the system** uses the theme your system already uses. An app that the chosen theme has no icon for keeps its usual icon. | Same as the system |

Under it, a row of common apps (Files, Firefox, a terminal and others) shows how the chosen theme draws them. To get more themes, install an icon theme package, for example `papirus-icon-theme` on Arch, then open this tab again.

#### Catalogue tab

Every icon DynoShell draws, with its name. Type in the search box to find one, for example `wifi`, `weather` or `lock`. A small dot in a corner marks an icon you changed.

Click an icon to open it in the box at the top (the Wi-Fi icon is open at first). Then:

| Option | What it does | Default |
|---|---|---|
| Which drawing (cards) | One card for each style, showing this icon as that style draws it. Click one to use that drawing for this icon only. **Same as the style** puts it back to the style chosen on the Style tab. | Same as the style |
| Picture of your own | Type the full path of an SVG or PNG file, starting with `/`, and press Enter. That picture is used for this icon. | Empty |
| Tint it like the other icons | A picture of your own keeps its own colours. Turn this on to colour it like the other icons (white on dark, dark on light, or the accent). Greyed out until you use a picture of your own. | Off |

#### Changed tab

A list of the icons you changed one at a time, with what each one uses now. Click **Put back** on a row to make that icon follow the chosen style again. **Put all icons back** (shown when more than one icon is changed) puts every one back.

#### If something goes wrong

| What you see | What to do |
|---|---|
| Under Picture of your own: "Use the full path of an SVG or PNG file, starting with /, …" | Type the whole path, for example `/home/you/icons/wifi.svg`. `~` is not accepted here. |
| An icon is empty after you chose a picture of your own. | The file was moved, deleted or cannot be read. Choose it again, or click **Put back** on the Changed tab. |
| "No icon themes found in ~/.local/share/icons, ~/.icons or /usr/share/icons." | No icon theme is installed. Install one (for example `papirus-icon-theme`), then open the App icons tab again. |
| An app still shows its old icon after you chose a theme. | That theme has no icon with the app's name. Try another theme. |
| "Icon styles are not available in this window." | The icon service is not running in this Settings window. Restart DynoShell and open the page again. |

---

### Settings > Windows

The group **Windows** in the sidebar has five pages about how Hyprland draws, places and handles your windows:

| Page | What is there |
|---|---|
| **Windows** | How new windows open, tiling layouts, moving and resizing, focus, groups, shortcuts, and effects that go off by themselves. |
| [Window Look](#settings--window-look) | Complete styles, title bars, gaps, corners, borders, shadow, glow and blur. |
| [Window Motion](#settings--window-motion) | Animations and their curves. |
| [Workspaces](#settings--workspaces) | Settings for one workspace or screen, switching, and the scratchpad. |
| [App Rules](#settings--app-rules) | What the windows of one app do, and rules for bars and panels. |

This is the same on all five:

- Each control shows the value Hyprland uses now. Only what you change here is kept; everything else stays as your `hyprland.lua` says. An arrow appears beside a row you changed: it gives that one option back to your own config. The tables name Hyprland's own default, which counts when your config says nothing.
- Every tab starts with a picture of the windows with the settings that count now: the whole screen scaled down, or two windows in their real size.
- Settings that few people need are folded away under **Advanced**.
- A row is dimmed while it does nothing, for example **Dimming** while **Dim windows without focus** is off. The options of a tiling layout you do not use are folded away under **Not used by your layout**.
- Changes need Hyprland 0.55 or newer with a Lua config. The sliders end at the limits of your Hyprland. A row your version does not have says which version it needs.

![The Windows page in dark mode, New windows tab](images/settings-windows-dark.png)

#### New windows tab

| Option | What it does | Default |
|---|---|---|
| How new windows open | One choice for every app on every workspace. **Follow the layout**: tiled beside the others, as Hyprland does. **Floating**: free on the screen, next to the mouse. **Maximised**: as big as the space between the gaps. **Fullscreen**: over the whole screen. | Follow the layout |
| Size of floating windows | Choices: **As the app wants**, **Half the screen**, **Two thirds**, **Large**. Only for **Floating**. | As the app wants |
| Apps that open differently | Every installed app, the open ones first. Choose **Floating**, **Follow the layout**, **Maximised** or **Fullscreen** for one of them; it then does not follow the choice above. The search field finds an app by its name. | As above |

Windows that are already open stay as they are. Dialogs float where the app wants them. A choice for one app is an ordinary window rule: it also stands on **App Rules**, where you can add a place, a size or a workspace to it. The green button of a title bar sets the same under **Always open like this**.

#### Layout tab

**Tiling**

| Option | What it does | Hyprland's default |
|---|---|---|
| Layout | **Dwindle**: each new window splits the space of the focused one. **Master**: one big window, the others stacked beside it. **Scrolling**: windows stand in columns on a long strip that scrolls sideways. **Monocle**: every window fills the screen, one behind the other. A Lua layout from your own config is shown by its name. | Dwindle |

**Dwindle layout**

| Option | What it does | Hyprland's default |
|---|---|---|
| Keep the split direction | A split stays side by side or stacked even when the window changes size. | Off |
| Split where the mouse is | A new window opens on the side of the focused window the pointer is on. | Off |
| New windows open | Choices: **Where the mouse is**, **Left or top**, **Right or bottom**. | Where the mouse is |
| Share of a new split | Slider from 0.1 to 1.9. 1 gives both windows the same room, more gives the first one more. | 1 |
| Who gets that share *(Advanced)* | Choices: **Left or top window**, **Focused window**. | Left or top window |
| Prefer side by side *(Advanced)* | Slider from 0.1 to 3. Higher splits top and bottom sooner, lower side by side sooner. For very wide screens try 0.5. | 1 |
| Split the focused window *(Advanced)* | Off: split the window under the mouse. | On |
| Keep a chosen split side *(Advanced)* | A side chosen with the shortcut "Next window opens …" stays for every new window. | Off |
| Resize from the nearest corner in Dwindle *(Advanced)* | On or off. | On |
| Drop a dragged window exactly *(Advanced)* | It lands on the side of the window the pointer is on. | Off |

**Master layout**

| Option | What it does | Hyprland's default |
|---|---|---|
| Big window side | Choices: **Left**, **Right**, **Top**, **Bottom**, **Centre**. | Left |
| Big window size | Slider from 5 % to 95 %. | 55 % |
| A new window becomes | Choices: **One of the stack**, **The big window**, **Like the focused one**. | One of the stack |
| New windows go on top of the stack | On or off. | Off |
| Next to the focused window *(Advanced)* | Choices: **At the end of the stack**, **Before it**, **After it**. Where a new window goes when the stack is in use. | At the end of the stack |
| More than one big window side by side *(Advanced)* | On or off. | Off |
| Centre it from this many others *(Advanced)* | Slider from 0 to 10. With fewer windows in the stack the big window goes to the side below. Only while **Big window side** is Centre. | 2 |
| Side while it is not centred *(Advanced)* | Choices: **Left**, **Right**, **Top**, **Bottom**. Only while **Big window side** is Centre. | Left |
| Centre on the whole screen *(Advanced)* | Also under bars and docks. Only while **Big window side** is Centre. | Off |
| Keep the big window's side when it is alone *(Advanced)* | On or off. | Off |
| Focus the big window after closing one *(Advanced)* | Needs Hyprland 0.56. | Off |
| Drop a dragged window at the pointer *(Advanced)* | On or off. | On |
| Resize from the nearest corner in Master *(Advanced)* | On or off. | On |

**Scrolling layout**

| Option | What it does | Hyprland's default |
|---|---|---|
| Column width | Slider from 10 % to 100 %. | 50 % |
| New columns go | Choices: **To the right**, **To the left**, **Down**, **Up**. | To the right |
| A focused column moves | Choices: **In the centre**, **Just into view**. | Just into view |
| One column fills the screen | On or off. | On |
| Scroll to the focused window *(Advanced)* | Choices: **Never**, **Yes, and on every click**, **Yes**. | Yes, and on every click |
| Only when this much is seen *(Advanced)* | Slider from 0 % to 100 %. A window that shows less than this does not take the focus from the mouse. | 40 % |
| Widths of the column shortcut *(Advanced)* | The shortcut "Next column width" goes through these, as parts of the screen. | `0.333, 0.5, 0.667, 1.0` |
| Focus goes round from the last column *(Advanced)* | On or off. | On |
| Moving a column goes round too *(Advanced)* | On or off. | On |

**A window on its own**

| Option | What it does | Hyprland's default |
|---|---|---|
| Shape: width | Slider from 0 to 32. A single tiled window keeps this shape, for example 16 to 9. 0 fills the screen. | 0 |
| Shape: height | Slider from 0 to 32. | 0 |
| Leave it when nearly right *(Advanced)* | Slider from 0 % to 100 %. No change when the screen's shape is this close already. | 10 % |

**Use my config for layout** takes back every change on this tab.

#### Moving tab

**Resizing with the mouse**

| Option | What it does | Hyprland's default |
|---|---|---|
| Resize by dragging the border | On or off. | Off |
| Reach around the border | Slider from 0 px to 50 px. How far beside the border a drag still catches it. Only while **Resize by dragging the border** is on. | 15 px |
| Change the pointer over a border | Only while **Resize by dragging the border** is on. | On |
| Corner that a floating window resizes from *(Advanced)* | Choices: **The nearest**, **Top left**, **Top right**, **Bottom right**, **Bottom left**. | The nearest |
| Animate resizing by hand *(Advanced)* | On or off. | Off |

**Snapping**

| Option | What it does | Hyprland's default |
|---|---|---|
| Snap floating windows | A floating window snaps to the screen edge and to other windows near it. | Off |
| Snap to windows from | Slider from 0 px to 100 px. Only while **Snap floating windows** is on. | 10 px |
| Snap to the screen edge from | Slider from 0 px to 100 px. Only while **Snap floating windows** is on. | 10 px |
| Keep the window gaps when snapping | Only while **Snap floating windows** is on. | Off |
| Snapped borders overlap *(Advanced)* | Two windows share one border's width. Only while **Snap floating windows** is on. | Off |

**Dragging and floating**

| Option | What it does | Hyprland's default |
|---|---|---|
| Start dragging after | Slider from 0 px to 60 px. A little more stops accidental moves with Super and the mouse. Needs the drag shortcuts to ask for it. | 0 px |
| A dragged tiled window jumps to the pointer | Needs Hyprland 0.57. | On |
| Animate dragged windows | They follow the pointer softly. | Off |
| New floating windows open on the screen | Choices: **No**, **Partly**, **Wholly**. Needs Hyprland 0.57. | Wholly |
| Floating windows stay on the screen | Choices: **No**, **Partly**, **Wholly**. Needs Hyprland 0.57. | No |
| Smallest and largest size for tiled windows too *(Advanced)* | On or off. | Off |
| A pinned window may go fullscreen *(Advanced)* | On or off. | Off |

**Use my config for moving** takes back every change on this tab.

#### Focus & apps tab

**Focus**

| Option | What it does | Hyprland's default |
|---|---|---|
| Focus a window that asks for it | For example a browser that opens a link from another app. | Off |
| After closing a window, focus | Choices: **The next window**, **The window under the mouse**, **The last one used**. | The next window |
| The click that focuses does nothing else | As on macOS: the first click only brings the window forward. Needs Hyprland 0.57. | Off |
| A dialog blocks its window | The window behind takes no clicks until the dialog is closed. | On |
| Follow the mouse after a layout change *(Advanced)* | Choices: **No**, **Between tiled and floating**, **Between floating ones too**. | Between tiled and floating |
| Any mouse movement can change the focus *(Advanced)* | Off: only when the pointer crosses into another window. | On |
| Quiet zone between windows *(Advanced)* | Slider from 0 px to 60 px. The pointer must be this far inside a window before it takes the focus. | 0 px |
| The mouse chooses the display in use *(Advanced)* | On or off. | On |
| Focus follows a dragged file *(Advanced)* | On or off. | On |

**Fullscreen**

| Option | What it does | Hyprland's default |
|---|---|---|
| A window that wants the focus behind it | Choices: **Stay behind it**, **Take its place**, **End fullscreen**. | End fullscreen |
| The next window stays fullscreen after closing one | Choices: **No**, **Yes**, **Only in a group**, **Only outside groups**. | No |
| Moving the focus changes the fullscreen window | On or off. | Off |
| The layout handles an app's own fullscreen *(Advanced)* | Needs Hyprland 0.57. | On |
| Allow tearing *(Advanced)* | Less delay in games. Also needs a window rule with "Show frames at once". | Off |

**Moving with the keyboard**

| Option | What it does | Hyprland's default |
|---|---|---|
| Which neighbour gets the focus | Choices: **The one used last**, **The one that touches it most**. | The one used last |
| Stop at the last window | Off: the focus jumps to another window when there is none in that direction. | Off |
| Go on to the next display | When the focus or a window is moved over the screen edge. | On |
| Go through a group's windows first | On or off. | Off |

**Apps**

| Option | What it does | Hyprland's default |
|---|---|---|
| An app opens on the workspace | Choices: **The one you are on**, **Where it was started**, **Its child windows too**. | Where it was started |
| Hide the terminal behind its app | An app started from a terminal takes the terminal's place until it is closed. | Off |
| Terminals that are hidden | Window classes with \| between them. Only while **Hide the terminal behind its app** is on. | Empty |
| Ask when an app stops answering | On or off. | On |
| How long that is remembered *(Advanced)* | Slider from 1 s to 120 s. Needs Hyprland 0.56. | 10 s |
| Not for terminals titled *(Advanced)* | Only while **Hide the terminal behind its app** is on. | Empty |
| Ask after this many tries *(Advanced)* | Slider from 1 to 20. Only while **Ask when an app stops answering** is on. | 5 |
| Frames per second in the background *(Advanced)* | Slider from 1 to 120. For windows with the rule "Keep drawing in the background". | 15 |

**Focus follows mouse** is on **Settings > Mouse & Touchpad**, Mouse tab; a link on this tab opens it.

**Use my config for focus and apps** takes back every change on this tab.

#### Groups tab

**Window groups**: a group holds several windows in one place, with a bar of tabs on top.

| Option | What it does | Hyprland's default |
|---|---|---|
| New windows join the focused group | On or off. | On |
| Put them after the current tab | Off: at the end. | On |
| Drag a window into a group | Choices: **No**, **Yes**, **Only onto the tab bar**. | Yes |
| Focus a window taken out of a group | On or off. | On |
| Drag a group into a group *(Advanced)* | On or off. | On |
| Drop a group on a tab bar *(Advanced)* | On or off. | On |
| Drop a floating window on a tiled group *(Advanced)* | On or off. | Off |
| Join the only group on the new workspace *(Advanced)* | When a window is moved there. | Off |
| Let keys change a locked group *(Advanced)* | On or off. | Off |

**Group border colours**

| Option | What it does | Hyprland's default |
|---|---|---|
| Border of the focused group | One colour or a gradient. | #FFFF00, 40 % opaque |
| Border of other groups | One colour or a gradient. | #777700, 40 % opaque |
| Border of a focused locked group *(Advanced)* | One colour or a gradient. | #FF5500, 40 % opaque |
| Border of other locked groups *(Advanced)* | One colour or a gradient. | #775500, 40 % opaque |

**Tab bar**

| Option | What it does | Hyprland's default |
|---|---|---|
| Show the tab bar | On or off. | On |
| Hide it for a single window | Only while **Show the tab bar** is on. Needs Hyprland 0.56. | Off |
| Tabs below each other | Only while **Show the tab bar** is on. | Off |
| Colour of the current tab | One colour or a gradient. Only while **Show the tab bar** is on. | #FFFF00, 40 % opaque |
| Colour of other tabs | One colour or a gradient. Only while **Show the tab bar** is on. | #777700, 40 % opaque |
| Fill the tabs with colour | Off: only a thin line shows the colour. Only while **Show the tab bar** is on. | Off |
| Tab height | Slider from 1 px to 64 px. Only while **Show the tab bar** is on. | 14 px |
| Line height | Slider from 0 px to 20 px. Only while **Show the tab bar** is on. | 3 px |
| Rounded line | Slider from 0 px to 40 px. Only while **Show the tab bar** is on. | 1 px |
| Scroll over the bar to change tab | Only while **Show the tab bar** is on. | On |
| Middle click closes a tab | Only while **Show the tab bar** is on. | On |
| Gap between line and words *(Advanced)* | Slider from 0 px to 20 px. Only while **Show the tab bar** is on. | 0 px |
| Shape of the line's corners *(Advanced)* | Slider from 1 to 10. Only while **Show the tab bar** is on. | 2 |
| Round only the ends of the line *(Advanced)* | Only while **Show the tab bar** is on. | On |
| Rounded tabs *(Advanced)* | Slider from 0 px to 40 px. Only while **Show the tab bar** is on and **Fill the tabs with colour** is on. | 2 px |
| Shape of the tabs' corners *(Advanced)* | Slider from 1 to 10. Only while **Show the tab bar** is on and **Fill the tabs with colour** is on. | 2 |
| Round only the first and last tab *(Advanced)* | Only while **Show the tab bar** is on and **Fill the tabs with colour** is on. | On |
| Gap between tabs *(Advanced)* | Slider from 0 px to 20 px. Only while **Show the tab bar** is on. | 2 px |
| Gap between the bar and the window *(Advanced)* | Slider from 0 px to 20 px. Only while **Show the tab bar** is on. | 2 px |
| Keep a gap above the bar *(Advanced)* | Only while **Show the tab bar** is on. | On |
| Blur behind the tab bar *(Advanced)* | Only while **Show the tab bar** is on. | Off |
| Order among the window's decorations *(Advanced)* | Slider from 0 to 6. Only while **Show the tab bar** is on. | 3 |
| Current tab of a locked group *(Advanced)* | One colour or a gradient. Only while **Show the tab bar** is on. | #FF5500, 40 % opaque |
| Other tabs of a locked group *(Advanced)* | One colour or a gradient. Only while **Show the tab bar** is on. | #775500, 40 % opaque |

**Words on the tab bar**

| Option | What it does | Hyprland's default |
|---|---|---|
| Show window titles | Only while **Show the tab bar** is on. | On |
| Tab font | Only while **Show the tab bar** is on and **Show window titles** is on. | Empty |
| Tab text size | Slider from 2 px to 24 px. Only while **Show the tab bar** is on and **Show window titles** is on. | 8 px |
| Text of the current tab | One colour. Only while **Show the tab bar** is on and **Show window titles** is on. | White |
| Text of other tabs | One colour. Follows the colour above until you choose one. Only while **Show the tab bar** is on and **Show window titles** is on. | As **Text of the current tab** |
| Text of a locked group's current tab *(Advanced)* | One colour. Only while **Show the tab bar** is on and **Show window titles** is on. | As **Text of the current tab** |
| Text of a locked group's other tabs *(Advanced)* | One colour. Only while **Show the tab bar** is on and **Show window titles** is on. | As **Text of the current tab** |
| Boldness of the current tab *(Advanced)* | Slider from 100 to 1000. Only while **Show the tab bar** is on and **Show window titles** is on. | 400 |
| Boldness of other tabs *(Advanced)* | Slider from 100 to 1000. Only while **Show the tab bar** is on and **Show window titles** is on. | 400 |
| Move the words up or down *(Advanced)* | Slider from -20 px to 20 px. Only while **Show the tab bar** is on and **Show window titles** is on. | 0 px |
| Room beside the words *(Advanced)* | Slider from 0 px to 22 px. Only while **Show the tab bar** is on and **Show window titles** is on. | 0 px |

**Use my config for groups** takes back every change on this tab.

#### Shortcuts tab

Keys, mouse buttons and the wheel for 130 things windows can do, in 12 groups that fold out. **Nothing is set at first**, and the shortcuts in your `hyprland.lua` keep working. For DynoShell's own shortcuts see [Settings > Keyboard](#settings--keyboard), **Shortcuts** tab.

![The Shortcuts tab in dark mode](images/settings-windows-shortcuts-dark.png)

- **Use suggested shortcuts** fills in the 58 suggestions below. Yours stay as they are, and a suggestion whose keys are in use, by DynoShell or by your `hyprland.lua`, is left out. Its row then says what uses the keys.
- **Remove all** takes every shortcut of this tab away, and none of DynoShell's own. **Try again** appears when Hyprland could not be reached.
- **A field**: click it and press the keys, or type them, for example `SUPER+SHIFT+left`, and press Enter. Super, Ctrl or Alt must be among them. Escape cancels. While a field listens, Hyprland's own shortcuts wait.
- **Mouse**: click the field, hold Super, Ctrl or Alt, and press a mouse button or turn the wheel. Typed they are `mouse-left`, `mouse-right`, `mouse-middle`, `mouse-back`, `mouse-forward`, `wheel-up` and `wheel-down`.
- **1 to 10**: one shortcut for all ten. Press it with any number; the 0 is the tenth. Typed it is `SUPER+number`. The number keys count by their place on the keyboard, so this also works where numbers need Shift (AZERTY).
- When keys are in use, the row asks before it takes them. **Use it anyway** takes them from the other shortcut, in every submap too. One in your `hyprland.lua` comes back after you remove yours and Hyprland reads its config again (log in again, or run `hyprctl reload`).
- **The bin** beside a field removes that shortcut.

**Go to a window.** Moves the keyboard to another window.

| Shortcut | What to know | Suggested |
|---|---|---|
| Window on the left |  | Super + Left |
| Window on the right |  | Super + Right |
| Window above |  | Super + Up |
| Window below |  | Super + Down |
| Next window |  | Alt + Tab |
| Previous window |  | Shift + Alt + Tab |
| Window used before this one |  | Super + Shift + Backspace |
| Window that wants attention | The window used before this one when none does. | Super + U |
| Next floating window |  |  |
| Next tiled window |  |  |
| Main window | And back to the one before. |  |

**Move windows.** Tiled windows change places. Floating ones go to the edge of the screen.

| Shortcut | What to know | Suggested |
|---|---|---|
| Move left |  | Super + Shift + Left |
| Move right |  | Super + Shift + Right |
| Move up |  | Super + Shift + Up |
| Move down |  | Super + Shift + Down |
| Swap with the window on the left |  |  |
| Swap with the window on the right |  |  |
| Swap with the window above |  |  |
| Swap with the window below |  |  |
| Swap with the next window |  |  |
| Swap with the previous window |  |  |
| Nudge a floating window left |  |  |
| Nudge a floating window right |  |  |
| Nudge a floating window up |  |  |
| Nudge a floating window down |  |  |
| Centre a floating window |  | Super + Shift + C |

**Resize windows.** For tiled and floating windows. Holding the keys goes on.

| Shortcut | What to know | Suggested |
|---|---|---|
| Wider |  | Super + Ctrl + Right |
| Narrower |  | Super + Ctrl + Left |
| Taller |  | Super + Ctrl + Down |
| Shorter |  | Super + Ctrl + Up |
| Bigger on all sides | Floating windows keep their middle. | Super + Ctrl + Page Up |
| Smaller on all sides |  | Super + Ctrl + Page Down |

**Windows with the mouse.** Click a field, hold Super, Ctrl or Alt, and press a mouse button or turn the wheel.

| Shortcut | What to know | Suggested |
|---|---|---|
| Move a window |  | Super + left button |
| Resize a window |  | Super + right button |
| Resize and keep the shape |  |  |
| Next workspace with the wheel |  | Super + wheel down |
| Previous workspace with the wheel |  | Super + wheel up |

**Float, fullscreen and close.** Changes the focused window.

| Shortcut | What to know | Suggested |
|---|---|---|
| Close |  | Super + Q |
| Force to quit | Ends an app that hangs. Unsaved work is lost. |  |
| Click a window to force it to quit | The next click ends that app. Escape cancels. |  |
| Float or tile |  | Super + V |
| Fullscreen |  | Super + F |
| Maximise | Fills the screen, and panels and gaps stay. | Super + Shift + F |
| Fullscreen inside its window | The app shows its fullscreen view, and the window keeps its size. |  |
| Keep on every workspace | For floating windows. | Super + P |
| Small and always on top | In the bottom right corner on every workspace. Again puts it back where it was, in its old size. | Super + Shift + P |
| Keep its own size in the tile |  |  |
| Bring to the front |  |  |
| Send to the back |  |  |
| Never see-through | On and off, until the window closes. |  |
| Dim everything around it | For floating windows. |  |
| Show frames at once | Less delay in a game. Needs Allow tearing in the Focus & apps tab. |  |
| Keep drawing in the background |  |  |
| Hide from screen sharing | On and off, until the window closes. |  |
| Show the terminal it hides | For apps that took the place of the terminal they started from. |  |

**Place windows on the screen.** Floats the window and gives it a part of the screen, with your gaps around it.

| Shortcut | What to know | Suggested |
|---|---|---|
| Left half |  | Super + Alt + Left |
| Right half |  | Super + Alt + Right |
| Top half |  | Super + Alt + Up |
| Bottom half |  | Super + Alt + Down |
| Top left quarter |  |  |
| Top right quarter |  |  |
| Bottom left quarter |  |  |
| Bottom right quarter |  |  |
| Left third |  |  |
| Middle third |  |  |
| Right third |  |  |
| Left two thirds |  |  |
| Right two thirds |  |  |
| Middle, comfortable to read |  | Super + Alt + Enter |
| Middle, small |  |  |
| The whole free screen |  |  |

**Change the tiling layout.** Each does what fits the layout of the workspace. Where a layout has nothing like it, the keys do nothing.

| Shortcut | What to know | Suggested |
|---|---|---|
| Turn the split | Dwindle needs "Keep the split direction" in the Layout tab. In Master, the main window goes to the next side. | Super + J |
| Make it the main window | In Scrolling, it gets a column of its own. | Super + Enter |
| More room for the main side |  |  |
| Less room for the main side |  |  |
| Swap the two sides | In Scrolling, the column goes one place to the right. |  |
| Next window opens on the left | Dwindle layout. |  |
| Next window opens on the right | Dwindle layout. |  |
| Next window opens above | Dwindle layout. |  |
| Next window opens below | Dwindle layout. |  |
| One more main window | Master layout. |  |
| One main window less | Master layout. |  |
| Every window goes one place on | Master layout. |  |
| Next column | Scrolling layout. |  |
| Previous column | Scrolling layout. |  |
| Next column width | Scrolling layout. The widths are in the Layout tab. |  |
| Fit every column on the screen | Scrolling layout. |  |
| Take the next window into the column | Scrolling layout. |  |
| Put the last window of the column beside it | Scrolling layout. |  |
| Next layout for this workspace | Dwindle, Master, Scrolling, Monocle. Until Hyprland reloads its config. | Super + Shift + J |

**Group windows.** Several windows in one place, like tabs.

| Shortcut | What to know | Suggested |
|---|---|---|
| Make or break up a group |  | Super + G |
| Next window in the group |  | Super + Tab |
| Previous window in the group |  | Super + Shift + Tab |
| Window 1 to 10 of the group |  |  |
| Join the window on the left |  |  |
| Join the window on the right |  |  |
| Join the window above |  |  |
| Join the window below |  |  |
| Take it out of the group |  |  |
| Move it one tab on |  |  |
| Move it one tab back |  |  |
| Lock the group | No window joins it by itself. |  |
| Let no window into the group | Also not when you move one there. On and off. |  |

**Go to a workspace.** On your own, or together with the window.

| Shortcut | What to know | Suggested |
|---|---|---|
| Workspace 1 to 10 |  | Super + 1 to 0 |
| Take the window to workspace 1 to 10 |  | Super + Shift + 1 to 0 |
| Send the window to workspace 1 to 10 | You stay where you are. | Super + Alt + 1 to 0 |
| Next workspace | Also an empty one. | Super + Page Down |
| Previous workspace |  | Super + Page Up |
| Next workspace with windows |  |  |
| Previous workspace with windows |  |  |
| Workspace used before this one |  | Super + Backspace |
| First empty workspace |  | Super + N |
| Take the window to the next workspace |  | Super + Shift + Page Down |
| Take the window to the previous workspace |  | Super + Shift + Page Up |
| Take the window to an empty workspace |  | Super + Shift + N |

**Use more than one screen.** Goes to another screen, or takes a window or a workspace there.

| Shortcut | What to know | Suggested |
|---|---|---|
| Next screen |  | Super + O |
| Previous screen |  |  |
| Take the window to the next screen |  | Super + Shift + O |
| Take the window to the previous screen |  |  |
| Take the workspace to the next screen |  | Super + Ctrl + O |
| Take the workspace to the previous screen |  |  |
| Swap the workspaces of two screens | This screen and the next one. |  |

**Hide windows and get them back.** The scratchpad is a workspace that slides over the others.

| Shortcut | What to know | Suggested |
|---|---|---|
| Show or hide the scratchpad |  | Super + S |
| Window to the scratchpad and back |  | Super + Shift + S |
| Hide the window | Like minimise in other desktops. | Super + H |
| Bring back the last hidden window |  | Super + Shift + H |
| Look at every hidden window |  |  |

**Effects and Hyprland itself.** The modes of the Automatic tab, and Hyprland's config.

| Shortcut | What to know | Suggested |
|---|---|---|
| Gaming mode | Turns the effects off for a game. See the Automatic tab. | Super + Shift + G |
| Power saver | See the Automatic tab. |  |
| Reload Hyprland's config | Reads hyprland.lua again. |  |

#### Automatic tab

Effects can go off by themselves while they are in the way, and come back afterwards. Your settings stay as they are; nothing of it is written into the file that Hyprland loads. While a mode is on, the other tabs say so at the top.

**Gaming**: everything for the app in front.

| Option | What it does | Default |
|---|---|---|
| Gaming now | Turns it on by hand, until you turn it off or DynoShell restarts. It also says why the mode is on. | Off |
| When an app is fullscreen | Ends as soon as it is not on a screen any more. A maximised window does not count. | Off |
| Which apps | Choices: **Every app**, **Games only**. Games are apps from Steam, Wine and gamescope, and those that call themselves a game. | Every app |
| More games | Parts of app names, with commas between them. | Empty |

**Power saver**: less work for the graphics card, so the battery lasts longer.

| Option | What it does | Default |
|---|---|---|
| Power saver now | Turns it on by hand, until you turn it off or DynoShell restarts. It also says why the mode is on. | Off |
| On battery power | On or off. | Off |
| When the battery is below | Slider from 0 % to 95 %. Only while it is not charging. 0 is never. | 0 % |
| With the Power Saver profile | Settings > Power can turn that profile on by itself. | Off |

**What Gaming does** and **What Power saver does** each have these switches:

| Option | What it does | Default |
|---|---|---|
| No blur | The most work for the graphics card. | On |
| No shadow and glow | On or off. | On |
| No animations | Living borders, wobble and motion blur too. | On |
| Nothing see-through or dimmed | On or off. | Off |
| No gaps and round corners | For windows beside a game, or a small screen. | Off |

Both can have a key: see **Effects and Hyprland itself** in the Shortcuts tab. In a script, `qs ipc call windows gaming` and `qs ipc call windows saver` turn them on and off by hand.

---

### Settings > Window Look

**Colours.** A border, shadow or glow colour is black, white, any colour of your own, or a theme colour: the accent, lighter, darker, the two neighbour hues or the opposite hue. Theme colours change with the accent. Each colour has its own opacity. Where Hyprland takes a gradient you can pick one of 15 ready-made ones (Rainbow, Sunset, Aurora, Neon, ...) or build your own from up to ten colours and an angle. A window shadow can also be **Same as DynoShell's shadow**, and has a tint slider from black to the full colour.

![The Window Look page in dark mode, Gaps & corners tab](images/settings-window-look-dark.png)

#### Styles tab

![The Styles tab in dark mode](images/settings-windows-styles-dark.png)

One click sets gaps, borders, corners, shadow, glow, blur and animations together. The layout, workspaces, rules and how windows behave stay as they are. Rest the pointer on a style to see it in the picture at the top; two arrows beside its name mean that its border colours run around the window.

| Style | What it looks like |
|---|---|
| DynoShell | Theme colours on borders and shadows. |
| Like macOS | A deep soft shadow and a hairline. |
| Like GNOME | Calm and round, without blur. |
| Like Windows 11 | Small corners, a thin accent line. |
| Like a phone | Very round squircles without a border. |
| Minimal | Edge to edge, one thin line. |
| Classic tiling | Square, plain and at once. |
| Gaming | Nothing that costs a frame. |
| Glass | See-through with strong blur and a bright edge. |
| Liquid glass | Clear glass that bends what is behind its rim. |
| Frost | Milky glass in cold colours. |
| Neon | Glowing pink and blue that run around the window. |
| Rainbow | Every colour, always turning. |
| Aurora | Green, blue and violet with northern lights in the blur. |
| Sunset | Orange to magenta, with a warm shadow. |
| Cosy | Lots of room, thick borders, soft shadows. |
| Jelly | Wobbles while it moves. |
| Comic | Thick black lines and a hard shadow. |
| Focus | Everything but the window you use steps back. |
| Black and white | No colour at all. |

| Control | What it does |
|---|---|
| Mix a new style | Puts parts of several styles together at random. |
| Back to the look before | Puts on what was there before the last style, changes of your own included. Click again for the style. |
| What you had set yourself | The looks you made by hand before you picked a style, the newest first (**Own look 2** is newer than **Own look 1**). The last five are kept by themselves, however many styles you try. Click one to put it on; the bin removes it. |
| Keep this look | Saves the look you have now under a name, up to 12 of them. They stand as pictures under **Your styles**. |
| Use my config for the whole look | Takes the whole look away again, so your `hyprland.lua` decides. |

A style is a starting point: change any option on the other tabs afterwards. A style that needs a newer Hyprland says so; everything else of it still works.

#### Gaps & corners tab

**Space around windows**

| Option | What it does | Hyprland's default |
|---|---|---|
| Gaps between windows | Slider from 0 px to 60 px. | 5 px |
| Gaps at the screen edge | Slider from 0 px to 100 px. | 20 px |
| Gap left and right of windows *(Advanced)* | Slider from 0 px to 60 px. | 5 px |
| Gap above and below windows *(Advanced)* | Slider from 0 px to 60 px. | 5 px |
| Gap at the top edge *(Advanced)* | Slider from 0 px to 200 px. | 20 px |
| Gap at the bottom edge *(Advanced)* | Slider from 0 px to 200 px. | 20 px |
| Gap at the left edge *(Advanced)* | Slider from 0 px to 200 px. | 20 px |
| Gap at the right edge *(Advanced)* | Slider from 0 px to 200 px. | 20 px |
| Floating windows keep off the edge *(Advanced)* | Slider from 0 px to 100 px. The room a floating window leaves at the screen edge when it is moved there. | 0 px |
| Gap between workspaces *(Advanced)* | Slider from 0 px to 100 px. Seen while one workspace slides away and the next comes in. | 0 px |

**Edges and corners**

| Option | What it does | Hyprland's default |
|---|---|---|
| Border width | Slider from 0 px to 20 px. | 1 px |
| Rounded corners | Slider from 0 px to 100 px. Before Hyprland 0.57 it ends at 20 px. | 0 px |
| Corner shape | Slider from 1 to 10. 1 is a cut corner, 2 a circle, 4 a squircle as on a phone, 10 nearly square. | 2 |
| The border counts as the window *(Advanced)* | Off: the rounding and see-through settings leave the border alone. | On |

**See-through windows**

| Option | What it does | Hyprland's default |
|---|---|---|
| Opacity of the focused window | Slider from 10 % to 100 %. | 100 % |
| Opacity of windows without focus | Slider from 10 % to 100 %. Lower makes windows you are not using see-through. | 100 % |
| Opacity of a fullscreen window | Slider from 10 % to 100 %. | 100 % |

**Dimmed windows**

| Option | What it does | Hyprland's default |
|---|---|---|
| Dim windows without focus | Makes windows you are not using darker. | Off |
| Dimming | Slider from 0 % to 100 %. Only while **Dim windows without focus** is on. | 50 % |
| Dim the window behind a dialog *(Advanced)* | On or off. | On |
| Dimming around chosen windows *(Advanced)* | Slider from 0 % to 100 %. How dark the rest of the screen gets for a window rule or panel with "Dim everything around it". | 40 % |

**Faded colours**

| Option | What it does | Default |
|---|---|---|
| Fade the colours of other windows | Windows you are not using lose some of their colour, their title bar too. The window you use, fullscreen apps and apps with the rule **Never dimmed** keep theirs. | Off |
| Colour they lose | Slider from 5 % to 100 %. At 100 % they are black and white. | 40 % |

Hyprland has no option for this. The first time you turn it on, DynoShell builds its own small Hyprland plugin on your computer, the same one as for the title bars (see [Title bar tab](#title-bar-tab)); the title bars can stay off. The colours rest while **Gaming** or **Power saver** is on with **Nothing see-through or dimmed**.

**Use my config for the look** takes back every change on this tab, except the faded colours.

#### Title bar tab

A bar with the title and a red, a yellow and a green button on top of every app window, like macOS. **It is off at first.**

![The Title bar tab in dark mode](images/settings-window-titlebar-dark.png)

| What | What it does |
|---|---|
| Red button | Closes the window. |
| Yellow button | Minimises the window. It goes into the [window pill](#around-the-island-tab) beside the Island; a click on its icon there brings it back. |
| Green button, or a right click on the bar | Opens the menu of the window (table below). |
| Dragging the bar | Moves the window. A tiled one changes places with another. |
| The upper edge of the bar | Resizes the window, when **Resize by dragging the border** (Moving tab) is on. |
| Double click on the bar | Maximises the window, and back. |

| In the menu of the window | What it does |
|---|---|
| The ten pictures | Floats the window and puts it on a half, a quarter, the centre or all of the free screen, with your gaps around it. |
| Maximise, Fullscreen, Floating | On or off. |
| Always on top | A small window over all others, on every workspace. |
| Move to workspace | Sends the window to another workspace. You stay where you are. |
| Always open like this | How this app opens from now on: the same choice as on **Settings > Windows**, New windows tab. |
| Minimise, Close | As the yellow and the red button. |

**The first time** you turn on **Title bars on all windows**, DynoShell builds a small Hyprland plugin of its own on your computer. It takes a minute or two and needs no password; you can go on working. After an update of Hyprland it is built again by itself. On Arch and CachyOS everything it needs comes with Hyprland and the compiler (`gcc`, `pkgconf`); if something is missing, the page says how to install it. It works with Hyprland 0.55, 0.56 and 0.57.

| Option | What it does | Default |
|---|---|---|
| Title bars on all windows | Turns the bars on and off. Fullscreen windows have none. | Off |
| Bar colours | **Theme colours**, **Glass** (needs the blur of the Blur tab) or **Black, like the Island**. A bar that is see-through, by its colour or by the opacity of the window, is blurred like the window. | Theme colours |
| Bar height | Slider from 24 px to 56 px. | 32 px |
| Line under the bar | On or off. | On |
| Only on floating windows | Windows that follow the layout have none then. | Off |
| Where the buttons are | **Left, like macOS** or **Right**. | Left |
| Button size | Slider from 10 px to 22 px. | 13 px |
| Space between buttons | Slider from 4 px to 20 px. | 8 px |
| Grey in other windows | Only the window you use has coloured buttons; the others get them while you point at them. | On |
| Show the title, Title position, Title size, Title weight | The words on the bar. | On, Middle, 13 px, Strong |
| Double click on the bar | **Maximises the window**, **Minimises the window** or **Does nothing**. | Maximises the window |
| Match apps with their own bar | See below. | On |
| Apps with another title bar | A list of all apps: no title bar, always one, or other colours for one of them. | As usual |
| Usual title bars again (button) | Takes back every choice on this tab, except whether the bars are on. Asks first: **Forget my title bars** does it, **Keep** cancels. | – |

**Apps that draw their own title bar** (GNOME apps, many GTK apps, Firefox, Chrome, VS Code) get no second one. With **Match apps with their own bar** on, the buttons of GTK apps move to the same side and get the same three colours. Firefox and Chrome move their buttons too when they show them; VS Code and others decide for themselves. The minimise button of these apps works too: the window goes into the window pill (Hyprland alone does nothing with it). DynoShell keeps a copy of your GTK settings and puts them back when you turn this off. An app that is already open changes when it is started again.

**If Hyprland crashes** while the bars are on, they are not started again by themselves, so a login cannot fail for ever. The page says so and has a **Try again** button.

#### Borders tab

**Border colours**: one colour or a gradient of up to ten. Theme colours change with your accent.

| Option | What it does | Hyprland's default |
|---|---|---|
| Border of the focused window | One colour or a gradient. | #FFFFFF |
| Border of windows without focus | One colour or a gradient. | #444444 |
| Focused window that cannot be grouped *(Advanced)* | One colour or a gradient. | #FF00FF |
| Other windows that cannot be grouped *(Advanced)* | One colour or a gradient. | #FFAAFF |

**Use my config for borders** takes back every change on this tab.

#### Shadow & glow tab

**Shadow of app windows**

| Option | What it does | Hyprland's default |
|---|---|---|
| Window shadows | On or off. | On |
| Window shadow colour | One colour or a gradient. A gradient needs Hyprland 0.56. Only while **Window shadows** is on. | #1A1A1A, 93 % opaque |
| Shadow of windows without focus | One colour or a gradient. A gradient needs Hyprland 0.56. Follows the colour above until you choose one. Only while **Window shadows** is on. | As **Window shadow colour** |
| Shadow size | Slider from 0 px to 100 px. Only while **Window shadows** is on. | 4 px |
| Shadow fall-off | Slider from 1 to 4. 1 fades slowly and looks strong, 4 fades fast and looks light. Only while **Window shadows** is on. | 3 |
| Shadow to the side | Slider from -40 px to 40 px. Below 0 is left, above 0 is right. Only while **Window shadows** is on. | 0 px |
| Shadow up or down | Slider from -40 px to 40 px. Below 0 is up, above 0 is down. Only while **Window shadows** is on. | 0 px |
| Shadow scale *(Advanced)* | Slider from 1 % to 200 %. Smaller than the window makes it look higher above the desktop. Only while **Window shadows** is on. | 100 % |
| Sharp shadow *(Advanced)* | A hard edge instead of a soft one, as in retro and brutalist styles. Only while **Window shadows** is on. | Off |

**Glow**: a light along the inside of the window's edge.

| Option | What it does | Hyprland's default |
|---|---|---|
| Window glow | On or off. | Off |
| Glow colour | One colour or a gradient. A gradient needs Hyprland 0.56. Only while **Window glow** is on. | #33CCFF, 93 % opaque |
| Glow of windows without focus | One colour or a gradient. A gradient needs Hyprland 0.56. Follows the colour above until you choose one. Only while **Window glow** is on. | As **Glow colour** |
| Glow size | Slider from 0 px to 100 px. Only while **Window glow** is on. | 10 px |
| Glow fall-off | Slider from 1 to 4. 1 fades slowly and looks strong, 4 fades fast and looks light. Only while **Window glow** is on. | 3 |

**Wobble and motion blur**: while a window is moved or resized.

| Option | What it does | Hyprland's default |
|---|---|---|
| Wobbly windows | Windows bend like jelly while you move them. Needs Hyprland 0.57. | Off |
| Wobble strength | Slider from 0 to 2. Only while **Wobbly windows** is on. Needs Hyprland 0.57. | 0.2 |
| Motion blur | Moving windows leave a soft trail. Needs Hyprland 0.56. | Off |
| Wobble stiffness *(Advanced)* | Slider from 1 to 600. Higher springs back faster. Only while **Wobbly windows** is on. Needs Hyprland 0.57. | 200 |
| Wobble damping *(Advanced)* | Slider from 0.5 to 60. Higher stops the wobble sooner. Only while **Wobbly windows** is on. Needs Hyprland 0.57. | 12 |
| Wobble weight *(Advanced)* | Slider from 0.1 to 10. Higher makes windows feel heavier. Only while **Wobbly windows** is on. Needs Hyprland 0.57. | 1 |
| Wobble detail *(Advanced)* | Slider from 2 to 32. Points along each edge that can bend. Only while **Wobbly windows** is on. Needs Hyprland 0.57. | 12 |
| Motion blur smoothness *(Advanced)* | Slider from 1 to 64. More pictures in the trail look smoother and cost more. Only while **Motion blur** is on. Needs Hyprland 0.56. | 7 |

DynoShell's own shadow is on **Settings > Appearance**, Shadows tab; a link on this tab opens it.

**Use my config for shadow and glow** takes back every change on this tab.

#### Blur tab

**Blur**

| Option | What it does | Hyprland's default |
|---|---|---|
| Blur behind windows | Only seen through windows that are see-through. Off is lighter on the graphics card. | On |
| Blur size | Slider from 0 to 30. Only while **Blur behind windows** is on. | 8 |
| Blur passes | Slider from 0 to 6. More passes are smoother and stronger, and cost more. Only while **Blur behind windows** is on. | 1 |
| Floating windows show the wallpaper | Their blur looks through the tiled windows below. Lighter on the graphics card too. Only while **Blur behind windows** is on. | Off |
| Full blur on faint windows *(Advanced)* | The blur stays strong when the window itself is made see-through. Only while **Blur behind windows** is on. | On |
| Less blur where a window is clearer *(Advanced)* | Only while **Blur behind windows** is on. Needs Hyprland 0.57. | Off |
| Save work on blur *(Advanced)* | Leave this on unless the blur looks wrong. Only while **Blur behind windows** is on. | On |

**Colour of the blur**

| Option | What it does | Hyprland's default |
|---|---|---|
| Grain | Slider from 0 % to 100 %. Only while **Blur behind windows** is on. | 1 % |
| Blur contrast | Slider from 0 % to 200 %. Only while **Blur behind windows** is on. | 89 % |
| Light of the blur | Slider from 0 % to 200 %. Only while **Blur behind windows** is on. | 100 % |
| Vivid colours | Slider from 0 % to 100 %. Makes the colours behind the glass stronger, as on macOS. Only while **Blur behind windows** is on. | 17 % |
| Vivid colours in dark places *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on. | 0 % |

**Kind of glass**: moving kinds keep the graphics card busy.

| Option | What it does | Hyprland's default |
|---|---|---|
| Glass | Choices: **Plain**, **Frosted glass**, **Ripple**, **Drops**, **Water**, **Fluid jar**, **Prism**, **Heat shimmer**, **Acrylic**, **Aurora**, **Haze**. Only while **Blur behind windows** is on. Needs Hyprland 0.57. | Plain |
| Glass bending *(Advanced)* | Slider from 0 to 20. Only while **Blur behind windows** is on and **Glass** is Frosted glass, Drops, Prism, Heat shimmer, Aurora. Needs Hyprland 0.57. | 20 |
| Glass roughness *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Frosted glass, Drops, Prism, Heat shimmer, Aurora. Needs Hyprland 0.57. | 100 % |
| Glass pattern size *(Advanced)* | Slider from 4 px to 200 px. Only while **Blur behind windows** is on and **Glass** is Frosted glass, Drops, Prism, Heat shimmer, Aurora. Needs Hyprland 0.57. | 40 px |
| Acrylic tint *(Advanced)* | One colour. Only while **Blur behind windows** is on and **Glass** is Acrylic. Needs Hyprland 0.57. | White |
| Acrylic clarity *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Acrylic. Needs Hyprland 0.57. | 82 % |
| Acrylic edge bending *(Advanced)* | Slider from 0 to 48. Only while **Blur behind windows** is on and **Glass** is Acrylic. Needs Hyprland 0.57. | 24 |
| Acrylic edge width *(Advanced)* | Slider from 4 px to 256 px. Only while **Blur behind windows** is on and **Glass** is Acrylic. Needs Hyprland 0.57. | 48 px |
| Acrylic colour fringe *(Advanced)* | Slider from 0 % to 25 %. Only while **Blur behind windows** is on and **Glass** is Acrylic. Needs Hyprland 0.57. | 3 % |
| First aurora colour *(Advanced)* | One colour. Only while **Blur behind windows** is on and **Glass** is Aurora. Needs Hyprland 0.57. | White |
| Second aurora colour *(Advanced)* | One colour. Only while **Blur behind windows** is on and **Glass** is Aurora. Needs Hyprland 0.57. | White |
| Aurora strength *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Aurora. Needs Hyprland 0.57. | 35 % |
| Aurora speed *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Aurora. Needs Hyprland 0.57. | 1 |
| Haze strength *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Haze. Needs Hyprland 0.57. | 35 % |
| Haze rainbow *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Haze. Needs Hyprland 0.57. | 70 % |
| Drops speed *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Drops. Needs Hyprland 0.57. | 3 |
| Heat shimmer speed *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Heat shimmer. Needs Hyprland 0.57. | 1 |
| Ripple strength *(Advanced)* | Slider from 0 to 32. Only while **Blur behind windows** is on and **Glass** is Ripple. Needs Hyprland 0.57. | 30 |
| Ripple reach *(Advanced)* | Slider from 1 px to 1000 px. Only while **Blur behind windows** is on and **Glass** is Ripple. Needs Hyprland 0.57. | 400 px |
| Ripple width *(Advanced)* | Slider from 1 px to 200 px. Only while **Blur behind windows** is on and **Glass** is Ripple. Needs Hyprland 0.57. | 32 px |
| Ripple time *(Advanced)* | Slider from 0.05 s to 5 s. Only while **Blur behind windows** is on and **Glass** is Ripple. Needs Hyprland 0.57. | 0.45 s |
| Water waves *(Advanced)* | Slider from 0 to 32. Only while **Blur behind windows** is on and **Glass** is Water. Needs Hyprland 0.57. | 32 |
| Water wave size *(Advanced)* | Slider from 1 px to 200 px. Only while **Blur behind windows** is on and **Glass** is Water. Needs Hyprland 0.57. | 20 px |
| Water speed *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Water. Needs Hyprland 0.57. | 0.76 |
| How long waves last *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Water. Needs Hyprland 0.57. | 95 % |
| Water time *(Advanced)* | Slider from 0.5 s to 60 s. Only while **Blur behind windows** is on and **Glass** is Water. Needs Hyprland 0.57. | 12 s |
| Fluid colour *(Advanced)* | One colour. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | White |
| Fluid level *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 50 % |
| Fluid speed *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 3.7 |
| Fluid turbulence *(Advanced)* | Slider from 0 to 5. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 1.2 |
| Fluid weight *(Advanced)* | Slider from 0.1 to 10. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 1.4 |
| Fluid bending *(Advanced)* | Slider from 0 to 10. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 8 |
| Fluid detail *(Advanced)* | Slider from 0.5 to 8. Higher is finer and costs more. Only while **Blur behind windows** is on and **Glass** is Fluid jar. Needs Hyprland 0.57. | 2 |

**Where it is used**

| Option | What it does | Hyprland's default |
|---|---|---|
| Blur menus and popups of apps | For example a right-click menu. Only while **Blur behind windows** is on. | Off |
| Blur the input method window | The list of characters of fcitx5 and similar. Only while **Blur behind windows** is on. | Off |
| Leave out faint parts of menus *(Advanced)* | Slider from 0 % to 100 %. No blur where a menu is less opaque than this, for example its shadow. Only while **Blur behind windows** is on and **Blur menus and popups of apps** is on. | 20 % |
| Leave out faint parts of the input method *(Advanced)* | Slider from 0 % to 100 %. Only while **Blur behind windows** is on and **Blur the input method window** is on. | 20 % |

**Use my config for blur** takes back every change on this tab.

---

### Settings > Window Motion

How windows, workspaces and panels move.

![The Window Motion page in dark mode](images/settings-window-motion-dark.png)

#### Quick choice tab

| Option | What it does | Default |
|---|---|---|
| Quick choice | One click sets the style, the time and the curve for windows and workspaces: **Calm**, **Snappy**, **Fluent**, **Bouncy**, **Jelly**, **Unfold**, **Slow and soft**, **None**. | None chosen |
| Windows open and close | Choices: **As in my config**, **Pop in**, **Slide**, **Unfold**, **Fade**, **No animation**. | As in my config |
| Workspace switch | Choices: **As in my config**, **Slide sideways**, **Slide up and down**, **Fade**, **No animation**. | As in my config |
| Window animation speed | Slider from 0.1 to 2 seconds. A spring takes its own time, so the slider is dimmed then. | 0.5 s |

The Island's own animations are on **Settings > Appearance**, Motion tab; a link opens them.

**Use my config for these movements** takes back every change on this tab.

#### Curves tab

| Option | What it does | Default |
|---|---|---|
| Choose a curve | A picture of each curve: **Quick**, **Smooth**, **Fast start, soft end**, **Snappy**, **Very fast start**, **Soft start and end**, **Slow start**, **Even**, **Overshoot**, **Pull back first**, **Calm spring**, **Firm spring**, **Lively spring**, **Bouncy spring**, **Jelly**, then your own. A line that goes past the upper mark overshoots. | Quick |
| Own curves | **New curve** opens an editor with two handles to drag (or the arrow keys, or four sliders), **New spring** one with **Stiffness**, **Damping** and **Weight**. A ball shows how it feels. **Start again from** copies a ready-made curve. Up to 20 curves. | None |

**Use my config for the curve** takes back every change on this tab.

#### One by one tab

Every animation of Hyprland on its own: **As in my config**, **On** or **Off**, the time, the curve and, where there is one, the style. A small picture acts it out. What is set here counts more than the quick choice.

| Group | Animations |
|---|---|
| Windows | A window opens; A window closes; A window moves or changes size |
| Workspaces and scratchpad | The next workspace comes in; The last workspace goes out; The scratchpad opens; The scratchpad closes |
| Fades | An opening window fades in; A closing window fades out; Opacity follows the focus; The shadow follows the focus; The glow follows the focus; Dimming follows the focus; The border colour follows the focus; The screen turns off and on |
| Panels and menus | A panel opens; A panel closes; An opening panel fades in; A closing panel fades out; A menu fades in; A menu fades out |
| Everything else | The screen zooms; A display is connected; All others |
| Turning colours | The border turns; The shadow turns (Hyprland 0.56); The glow turns (Hyprland 0.56) |

**The border turns** (**Window Look**, Borders tab), **The shadow turns** and **The glow turns** (**Window Look**, Shadow & glow tab) let the colours of a gradient run around the window: **Never**, **Once, when it gets the focus** or **All the time**, with the seconds one turn takes. While they turn all the time, the screen is drawn all the time, which uses more power.

**Use my config for single animations** takes back every change on this tab.

---

### Settings > Workspaces

![The Workspaces page in dark mode](images/settings-workspaces-dark.png)

#### Workspaces & screens tab

Settings of their own for one workspace, one screen, the scratchpad, or a window that is alone. What is not chosen there stays as everywhere; where several fit, the later one in this list wins: screen, scratchpad, workspace, alone. The picture shows the row that is open.

| Part of the tab | What it does |
|---|---|
| Edge to edge when alone | No gaps, border, round corners or shadow while only one window is on the workspace, or while one is maximised ("smart gaps"). |
| A window on its own, A maximised window | The same in detail: the gap of each edge and how the window looks. |
| Each workspace | One row per workspace that is open or has settings, with the windows on it. **Another workspace** takes the number or name of one that is not open. |
| Each screen | One row per connected screen, for every workspace on it. When a whole workspace goes to another screen, its gaps change at once; corners, border and opacity of windows that are already open change when Hyprland looks at them again (move them, or open them anew). |
| Scratchpads | **Every scratchpad**, and one row for each open one. Bigger gaps at the screen edge make a scratchpad smaller. |

An opened row has these groups:

**Where it lives** (workspaces only)

| Option | What it does |
|---|---|
| Screen | For example `DP-1`. Counts when the workspace is opened next. |
| The first one shown on that screen | On or off. When Hyprland starts or the screen is connected. Choose a screen first. |
| Keep it when it is empty | On or off. Other workspaces go away with their last window. |
| Name | For example `Mail`. Shown by bars instead of the number. Counts when the workspace is opened next. |

**Layout and gaps**

| Option | What it does |
|---|---|
| Layout here | Choices: **As everywhere**, **Dwindle**, **Master**, **Scrolling**, **Monocle**. |
| Big window side | Choices: **As everywhere**, **Left**, **Right**, **Top**, **Bottom**, **Centre**. For the Master layout. |
| New columns go | Choices: **As everywhere**, **To the right**, **To the left**, **Down**, **Up**. For the Scrolling layout. |
| Gaps at the screen edge | Slider from 0 to 200 px. |
| Gaps between windows | Slider from 0 to 60 px. |
| How it comes in | Choices: **As everywhere**, **Slide sideways**, **Slide up and down**, **Fade**, **Slide sideways and fade**, **Slide up and fade**. Counts when the workspace is opened next. |
| Gap at the top edge *(Advanced)* | Slider from 0 to 200 px. |
| Gap at the bottom edge *(Advanced)* | Slider from 0 to 200 px. |
| Gap at the left edge *(Advanced)* | Slider from 0 to 200 px. |
| Gap at the right edge *(Advanced)* | Slider from 0 to 200 px. |
| Floating windows keep off the edge *(Advanced)* | Slider from 0 to 200 px. |

**How windows look there**

| Option | What it does |
|---|---|
| Opacity | Slider from 10 to 100 %. |
| Opacity without focus | Slider from 10 to 100 %. |
| Opacity in fullscreen *(Advanced)* | Slider from 10 to 100 %. |
| Never see-through | On or off. |
| Rounded corners | Slider from 0 to 100 px. |
| Corner shape *(Advanced)* | Slider from 1 to 10. 1 is a cut corner, 2 a circle, 4 a squircle as on a phone, 10 nearly square. |
| Border width | Slider from 0 to 20 px. |
| Border with focus | One colour or a gradient. |
| Border without focus | One colour or a gradient. |
| No blur behind it | On or off. |
| No shadow | On or off. |
| Never dimmed | On or off. |
| No glow *(Advanced)* | On or off. Needs Hyprland 0.57. |
| No decoration at all | On or off. No border, shadow, glow or group bar. |
| Its blur shows the wallpaper *(Advanced)* | On or off. And not the windows in between. |
| Animation | Choices: **As usual**, **None**, **Pop in**, **Pop in from small**, **Slide**, **Slide from the top**, **Slide from the bottom**, **Slide from the left**, **Slide from the right**, **Unfold**. |
| No wobble *(Advanced)* | On or off. Needs Hyprland 0.57. |
| Keep pixels sharp when scaled *(Advanced)* | On or off. For pixel art and old games. |

**Use my config for workspaces and screens** takes back every change on this tab.

#### Switching & scratchpad tab

**Switching workspaces**

| Option | What it does | Hyprland's default |
|---|---|---|
| Asking for the workspace you are on | Choices: **Nothing**, **Go back to the last one**, **Go back, per display**. | Nothing |
| Remember the way back | Going to the previous workspace again and again steps through both. | Off |
| The pointer goes to | Choices: **The middle of the screen**, **The last window used**. When a shortcut moves the pointer to another workspace. | The last window used |
| Slide the short way round | From the last workspace to the first as if they were neighbours. | Off |

**Scratchpad behaviour**: a workspace that comes down over the others (Hyprland calls it special).

| Option | What it does | Hyprland's default |
|---|---|---|
| Dimming behind the scratchpad | Slider from 0 % to 100 %. | 20 % |
| Blur behind the scratchpad | Blurs the whole workspace behind it. Costs more. Only while **Blur behind windows** is on. | Off |
| Hide the scratchpad when changing workspace | On or off. | Off |
| Close an empty scratchpad | On or off. | On |
| Scratchpad size in Dwindle *(Advanced)* | Slider from 10 % to 100 %. Only while **Layout** is Dwindle. | 100 % |
| Scratchpad size in Master *(Advanced)* | Slider from 10 % to 100 %. Only while **Layout** is Master. | 100 % |
| Click through the scratchpad *(Advanced)* | When it holds only floating windows. | Off |

**Use my config for switching** takes back every change on this tab.

---

### Settings > App Rules

![The App Rules page in dark mode](images/settings-app-rules-dark.png)

#### Apps tab

A rule says what happens to the windows of one app, or to all windows with a certain title or state. One rule can do many things.

| Part of the tab | What it does |
|---|---|
| Your rules | One row per rule: its app, what it does, and a switch that turns it off without losing it. A click opens it. Rules count from top to bottom; where two say something about the same window, the lower one wins. Up to 60 rules. |
| Open apps | The apps that have a window open now, with their titles. **New rule** makes a rule for that app, **Edit rule** opens the one it has. |
| Another app | For an app that is not open: its window class, as `hyprctl clients` shows it. `*` stands for anything, so `steam_app_*` finds every Steam game. **Add rule** adds it. |
| Rule without an app (button) | A rule that looks for something else, such as a title, dialogs or X11 apps. |
| Ready-made rules | See below. **Add** puts them with your rules, where you can change them. |
| Remove all rules (button) | Deletes every rule. Asks first; **Keep** cancels. |

An opened rule has these groups. A row you change gets an arrow, which takes it out of the rule again. **Duplicate**, **Move up**, **Move down** and **Remove rule** stand below them.

**Which windows** (every line that is filled in must fit; the row says how many open windows the rule finds)

| Option | What it does |
|---|---|
| App | Type it, for example `firefox`. The window class, as in the list of open windows. * stands for anything: steam_app_* |
| Title contains | Type it, for example `Picture-in-Picture`. Capital letters do not matter. * stands for anything. |
| First title contains | Type it, for example `Save File`. The title the window had when it opened. (Advanced) |
| On workspace | Type it, for example `2`. A number, a name, or special for the scratchpad. (Advanced) |
| Is floating | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Is fullscreen | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Has the focus | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Is in a group | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Is a dialog | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Is an X11 app | Choices: **Does not matter**, **Yes**, **No**. (Advanced) |
| Shows | Choices: **Does not matter**, **A photo**, **A video**, **A game**. (Advanced) |
| Has the tag | Type it, for example `work`. (Advanced) |

**Where it opens** (counts for windows opened after the change)

| Option | What it does |
|---|---|
| Opens | Choices: **As usual**, **Floating**, **Tiled**, **Maximised**, **Fullscreen**. |
| Place | Choices: **As usual**, **Centre**, **Top left**, **Top**, **Top right**, **Left**, **Right**, **Bottom left**, **Bottom**, **Bottom right**, **At the mouse**. |
| Distance from the edge | Slider from 0 to 400 px. |
| Width | Slider from 5 to 100 %. Of the screen. Not chosen: as the app wants. |
| Height | Slider from 5 to 100 %. Of the screen. Not chosen: as the app wants. |
| Workspace | Type it, for example `2`. A number, a name, or special for the scratchpad. |
| Do not switch to that workspace | On or off. The window opens there while you stay here. |
| Screen | Type it, for example `DP-1`. The name of the display, as in Settings > Display. |
| Show it on every workspace | On or off. |
| Open without taking the focus | On or off. |
| Exact size | Type it, for example `1280 x 720`. In pixels. Counts instead of width and height. (Advanced) |
| Exact place | Type it, for example `100, 60`. Pixels from the left and the top of the screen. Counts instead of the place. (Advanced) |
| Window group | Choices: **As usual**, **Opens as a group**, **Opens as a group, every time**, **Opens as a group of its own**, **Locked group**, **Is not put in the focused group**, **Joins a locked group too**, **Never in a group**. (Advanced) |
| Keep its own size in the tile | On or off. (Advanced) |
| Width of its column | Slider from 5 to 100 %. In the Scrolling layout. (Advanced) |
| Cannot be closed at first | Slider from 0 to 10000 ms. Against closing it by mistake right after it opens. (Advanced) |

**How it looks** (open windows change at once)

| Option | What it does |
|---|---|
| Opacity | Slider from 10 to 100 %. |
| Opacity without focus | Slider from 10 to 100 %. |
| Never see-through | On or off. |
| Rounded corners | Slider from 0 to 100 px. |
| Border width | Slider from 0 to 20 px. |
| Border with focus | One colour or a gradient of up to ten, as on the Borders tab. |
| Border without focus | One colour or a gradient of up to ten, as on the Borders tab. |
| No blur behind it | On or off. |
| No shadow | On or off. |
| Never dimmed | On or off. |
| No decoration at all | On or off. No border, shadow, glow or group bar. |
| Dim everything around it | On or off. |
| Animation | Choices: **As usual**, **None**, **Pop in**, **Pop in from small**, **Slide**, **Slide from the top**, **Slide from the bottom**, **Slide from the left**, **Slide from the right**, **Unfold**. |
| Opacity in fullscreen | Slider from 10 to 100 %. (Advanced) |
| Use exactly this opacity | On or off. Off: it is multiplied with the opacity for all windows. (Advanced) |
| Corner shape | Slider from 1 to 10. 1 is a cut corner, 2 a circle, 4 a squircle as on a phone, 10 nearly square. (Advanced) |
| No glow | On or off. Needs Hyprland 0.57. (Advanced) |
| Its blur shows the wallpaper | On or off. And not the windows in between. (Advanced) |
| No wobble | On or off. Needs Hyprland 0.57. (Advanced) |
| Keep pixels sharp when scaled | On or off. For pixel art and old games. (Advanced) |

**How it behaves**

| Option | What it does |
|---|---|
| Keep the screen awake | Choices: **As usual**, **While it has the focus**, **While it is fullscreen**, **While it is open**. |
| Smallest size | Type it, for example `400 x 300`. |
| Largest size | Type it, for example `1600 x 900`. |
| Keep its shape when resized | On or off. |
| Remember its size | On or off. For a floating window, until you log out. |
| When it asks for the focus | Choices: **As usual**, **It gets it**, **It does not**. |
| Pointing at it does not focus it | On or off. |
| The app cannot maximise itself | On or off. |
| The app cannot go fullscreen itself | On or off. |
| My shortcuts work in it | On or off. Even if the app wants every key, as remote desktops do. |
| Mouse wheel speed in it | Slider from 0.1 to 10x. |
| Touchpad scroll speed in it | Slider from 0.1 to 10x. |
| Never gets the focus | On or off. (Advanced) |
| Keeps the focus until it closes | On or off. (Advanced) |
| The app cannot bring itself forward | On or off. (Advanced) |
| Keep the pointer inside | On or off. (Advanced) |
| The app cannot be dragged by its title bar | On or off. Needs Hyprland 0.57. (Advanced) |
| Ignore the app's own size limit | On or off. (Advanced) |
| Tell the app that it is fullscreen | Choices: **As usual**, **Always**, **No**. (Advanced) |
| Always give it the keyboard | On or off. For X11 apps that say they do not want it. (Advanced) |
| Give it the tag | Type it, for example `work`. Other rules can look for it. (Advanced) |

**Games, video and privacy**

| Option | What it does |
|---|---|
| Hide it when the screen is shared | On or off. Others see a black area, in recordings too. |
| Treat it as | Choices: **What the app says**, **A photo**, **A video**, **A game**. |
| Show frames at once | On or off. Less delay in games; the picture may tear. Needs "Allow tearing" and a fullscreen window. |
| No variable refresh rate | On or off. |
| Keep drawing in the background | On or off. For games that stop when you leave their workspace. |
| No automatic HDR | On or off. Needs Hyprland 0.56. (Advanced) |
| HDR tone mapping | Choices: **As usual**, **On**, **Off**, **Cut off**, **Limited**. Needs Hyprland 0.56. (Advanced) |
| Ignore the see-through parts it draws | On or off. (Advanced) |

| Ready-made rule | What it does |
|---|---|
| Picture-in-Picture | Floats in the bottom right corner of every workspace and never takes the focus. |
| Open and save windows | Dialogs of every app float in the centre. |
| Volume control | pavucontrol floats, a third of the screen wide. |
| Calculator | Floats in the centre at its own size. |
| Video players | Never see-through or dimmed, and the screen stays on. |
| Steam games | Fullscreen, without delay, animation or blur, and the screen stays on. |
| Password manager | KeePassXC, Bitwarden and 1Password stay hidden when the screen is shared. |
| Remote desktops | Your own shortcuts keep working inside Remmina and virt-manager. |
| X11 apps | A red border shows which windows are X11 apps. |

#### Panels tab

Bars, launchers, notifications and menus are not windows but "layers", with rules of their own. The tab works like the Apps tab: **Open panels** lists what is open now (DynoShell itself is `quickshell`), **Another panel** takes a namespace as `hyprctl layers` shows it.

| Option | What it does |
|---|---|
| Blur behind it | On or off. Only seen where the panel is see-through. |
| No blur where it is clearer than | Slider from 0 to 100 %. Keeps shadows and round corners from showing a blurred box. 30 to 60 % suits most. |
| Blur behind its menus | On or off. |
| Its blur shows the wallpaper | On or off. And not the windows in between. |
| Dim everything around it | On or off. |
| Animation | Choices: **As usual**, **None**, **Fade**, **Slide**, **Slide from the top**, **Slide from the bottom**, **Slide from the left**, **Slide from the right**, **Pop in**. |
| Hide it when the screen is shared | On or off. |
| Place among other panels | Slider from -10 to 10. Higher is nearer to the edge of the screen. (Advanced) |
| Over the lock screen | Choices: **Never**, **Shown**, **Shown, and takes clicks and keys**. Everyone in front of the locked screen sees it. (Advanced) |

| Ready-made rule | What it does |
|---|---|
| DynoShell | Blur behind DynoShell's popups and bars where they are see-through. |
| App launchers | Rofi, Wofi and Fuzzel: blur behind them and the rest dimmed. |
| Other bars | Waybar: blur behind it and its menus. |
| Notifications | Dunst, Mako and SwayNC stay hidden when the screen is shared. |
| Screenshot tools | No animation, so the selection never ends up in the picture. |

#### How to

**Make the gaps between windows smaller**

1. Open **Settings > Window Look**, **Gaps & corners** tab.
2. Drag **Gaps between windows** to the left.
3. Drag **Gaps at the screen edge** to the left too, if you like.
4. Watch the preview at the top; the real windows change as well.

**Give windows round corners and a border in the theme colour**

1. On **Window Look**, **Gaps & corners** tab, drag **Rounded corners** to the right, for example to 10 px, and **Border width** to 2 px.
2. On the **Borders** tab, click **Border of the focused window** and choose **Theme colour**, or one of the gradients.

**Give app windows a tinted shadow**

1. On **Window Look**, **Shadow & glow** tab, turn on **Window shadows**.
2. Click **Window shadow colour** and choose **Theme colour**, **Black**, **Own colour** or **Same as DynoShell's shadow**.
3. Drag **Tint strength** towards black or towards the full colour.
4. Drag **Shadow size** to about 20 px and **Shadow up or down** to 4 px.

**Switch to the Master layout**

1. Open **Settings > Windows**, **Layout** tab.
2. Under **Layout**, choose **Master**.
3. Choose where the big window goes with **Big window side**.
4. Drag **Big window size** to set how much room it takes.

**Always open an app as a floating window**

1. Open **Settings > Windows**, **New windows** tab.
2. Under **Apps that open differently**, find the app and choose **Floating**.
3. For its place and size, open **App Rules**: the app is there under **Your rules**. Click **Where it opens**.
4. Close the app and open it again.

**Let every window float**

1. Open **Settings > Windows**, **New windows** tab.
2. Set **How new windows open** to **Floating**. New windows then open next to the mouse.

**Get title bars like macOS**

1. Open **Settings > Window Look**, **Title bar** tab.
2. Turn on **Title bars on all windows** and wait until it says **On**.
3. For one app without a bar, find it under **Apps with another title bar** and choose **No title bar**.

**Open an app on a set workspace**

1. Open the app, then **Settings > App Rules**. Under **Open apps**, click **New rule** beside it.
2. In **Where it opens**, type the number (or a name, or `special` for the scratchpad) under **Workspace**.
3. Turn on **Do not switch to that workspace** to stay where you are.

**Hide a password manager when you share your screen**

1. On **App Rules**, scroll to **Ready-made rules** and click **Add** beside **Password manager**.
2. For another app: make a rule for it and turn on **Hide it when the screen is shared** under **Games, video and privacy**.

**Draw your own animation curve**

1. On **Window Motion**, **Curves** tab, click **New curve**.
2. Drag the two round handles. The ball below runs along the curve each time you let go.
3. Click the picture of your curve under **Choose a curve** to use it for windows and workspaces, or pick it for a single animation on the **One by one** tab.

**Let the border colours run around the focused window**

1. On **Window Look**, **Borders** tab, open **Border of the focused window** and choose a gradient.
2. Under **Living border**, set **The border turns** to **All the time** and choose how long one turn takes.

**Give one workspace its own layout**

1. On the **Workspaces** page, click the workspace, or type its number under **Another workspace**.
2. Under **Layout and gaps**, choose **Layout here**, for example **Master**.
3. **As everywhere again** at the end of the row takes it all back.

**Undo everything on a tab**

1. Open the tab you want to undo.
2. Click the red **Use my config for …** button at the bottom.
3. Hyprland reloads and uses your `hyprland.lua` again.

#### If something goes wrong

A line under each tab tells you how the last change went: "Saved." or "Applied." when it worked, and a red message when it did not.

| What you see | What it means and what to do |
|---|---|
| "Window settings need DynoShell's Hyprland options service, which is not running in this window." | The page cannot talk to Hyprland. Restart DynoShell and open the page again. |
| "Hyprland did not accept the change (…). The choice is saved. It needs Hyprland 0.55+ with a Lua config. Press the button again once Hyprland answers." | Your Hyprland is too old or does not use a Lua config. Update Hyprland, then change the option again. |
| "Hyprland did not answer in time. …" | Hyprland was busy or not running. Wait a moment and change the option again. |
| Under Another app: "No quotes or backslashes." | Copy the window class exactly from `hyprctl clients`. |
| A rule says "Finds nothing that is open now." | The app is not open, or the name differs (capital letters count). Pick it under **Open apps** instead. |
| A rule for where an app opens does nothing. | It counts when a window opens. Close the app and open it again. |
| "The compiler is missing. …" or "Files that Hyprland's own package needs are missing. …" (under **Title bars on all windows** or **Fade the colours of other windows**) | Run the command the message shows in a terminal, then press **Try again**. |
| "Hyprland was updated. Log out and in again; …" | The running Hyprland is still the old one. The title bars and faded colours come back after the next login. |
| "DynoShell's plugin was updated. The new one starts when you log in again." | Only on Hyprland 0.55 and 0.56, once, after an update from DynoShell 1.4 or older: taking the old plugin out could stop Hyprland. |
| "This DynoShell has no plugin for Hyprland … yet. …" | Your Hyprland is newer than this DynoShell. Update DynoShell. |
| A minimised window is not to be seen. | Turn on **Window pill** on **Settings > Island & Popups**, Around the Island tab, or press the shortcut **Bring back the last hidden window**. |
| **Add rule** stays grey. | The app name is empty or not valid, or you already have 60 rules. Remove a rule first. |
| "Too many settings to keep. Remove a rule or a style first." | The settings file has a size limit, so nothing is lost by accident. Remove something and try again. |
| The Dwindle options are greyed out. | They only work with the **Dwindle** layout. The Master options only work with **Master**. |

---

### Settings > Island & Popups

This page sets where the Island sits, what it shows while resting, the small pills beside it, and how far and how wide its popups open. Open it from **DynoShell > Island & Popups** in the sidebar.

![The Island & Popups page in dark mode, Around the Island tab](images/settings-island-dark.png)

#### Position tab

**Position and spacing**

| Option | What it does | Default |
|---|---|---|
| Island top offset | Slider from 8 px to 48 px. Distance between the Island and the top edge of the screen. | 15 px |
| Window spacing | Slider from 0 px to 32 px. Distance between the Island and tiled application windows. | 6 px |

**Island top offset** is not used while the shape is **Notch**: a notch hangs from the top edge.

#### Shape tab

The corners of the Island, the pills beside it, the popups, the notifications and the cards inside them. The picture at the top of the tab changes while you choose. Buttons, switches, Settings and the lock screen keep their corners.

![The Shape tab in dark mode with Notch chosen](images/settings-island-shape-dark.png)

| Option | What it does | Default |
|---|---|---|
| Shape of the Island | **Round**, **Squircle** or **Notch** (table below). | Squircle |
| Corner smoothness | Slider from 0 % to 100 %, in steps of 5 %. 0 % is a circle. Higher values start the curve earlier and flatten the sides. Not used with **Round**, which keeps the value for later. | 60 % |
| Popup corner size | Slider from 40 % to 130 %, in steps of 5 %. For all popups and notifications. The cards inside follow; nothing else moves. | 100 % |

![The same Island and calendar as Round, Squircle and Notch](images/island-shapes.png)

| Shape | What it looks like |
|---|---|
| Round | Every corner is a part of a circle. This is how DynoShell looked before 1.3.0. |
| Squircle | The corner curves in slowly, like the icons of a phone. It looks as large as a round one. |
| Notch | The Island touches the top edge of the screen, with a small curve at each side. Popups come down from there. The pills keep floating beside it. When you lock the screen, the notch turns into the floating lock pill. |

#### Idle display tab

What the Island shows while nothing is open.

| Option | What it does | Default |
|---|---|---|
| Hover magnification | Slider from 1.00× to 1.40×. How much the content grows when the pointer is over the resting Island. | 1.20× |
| Vertical content inset | Slider from 0 px to 12 px. | 8 px |
| Volume and brightness HUD | Shows a level bar in the resting Island when the volume or brightness changes. | On |
| Mini media player | While a player has a track (playing or paused), the resting Island shows its round cover left of the clock. The pill module shows the cover on its left end. | On |
| Waveform pill | A small pill right of the Island with a waveform that moves while music plays. Click it to open the Control Centre. Only works while **Mini media player** is on. | On |

#### Around the Island tab

The small pills beside the resting Island and the signs inside it. Turn off what you do not use; the preview at the top of the tab follows.

| Option | What it does | Default |
|---|---|---|
| Only the Island at rest | The pills beside the Island come when you point at it and go a moment after you leave. A ringing alarm always shows. | Off (on Windows: On) |
| System tray | Icons of background apps in a pill left of the Island. | On |
| Workspace pill | The workspaces as dots and the current number, left of the Island. Click a dot to switch. | On |
| Window pill | How the active window stands, the layout and the minimised windows, left of the Island. | On |
| What the window pill shows (fold-out) | Its four parts, each with a switch (table below). | All on |
| Number on workspace switch | For a moment after a switch, the Island turns into the number of the new workspace. | On |
| Microphone and recording dots | A red dot while an app uses the microphone, an orange one while the screen is recorded. | On |
| Charging sign | A bolt next to the clock while charging, a dot while plugged in and full. | On |
| Fine-tuning (fold-out) | Click to open. It holds the two sliders below. | Closed |
| Cover padding | Slider from 0 px to 8 px. Gap between the round cover and the edge of the surface. Smaller values give a bigger cover. | 3 px |
| Date spacing | Slider from 0 px to 12 px. | 0 px |

| Part of the window pill | What it shows | A click |
|---|---|---|
| State of the window | Whether the active window floats, follows the layout, is maximised or fullscreen. | Opens the menu of the window: halves and quarters of the screen, maximised, fullscreen, floating, always on top, another workspace, always open like this. |
| Layout of the workspace | Dwindle, Master, Scrolling or Monocle. | Opens the list of layouts. |
| Gaming and Power saver | A mark while one of the two modes counts. | Opens both modes. |
| Minimised windows | The first three as app icons, the rest as dots. All of them become icons while the pointer is on the pill. | On an icon: brings that window back to the workspace you are on. |

#### Popups tab

How the popups sit around the Island. The tab starts with a preview.

![The Popups settings in dark mode](images/settings-popups-dark.png)

**Distance from the Island**

| Option | What it does | Default |
|---|---|---|
| Dashboard gap | Slider from 0 px to 40 px. Space between the Island and the System dashboard. | 12 px |
| Spotlight gap | Slider from 0 px to 40 px. Space between the Island and Spotlight. | 12 px |
| Other popups gap | Slider from 0 px to 40 px. For the calendar, weather, notifications, Control Centre, power and keyboard popups. | 12 px |

**Width**

| Option | What it does | Default |
|---|---|---|
| Dashboard width | Slider from 360 px to 640 px, in steps of 10 px. | 460 px |
| Match Pill Module width | Spotlight uses the same width as the active Pill Module. | On |
| Spotlight width | Slider from 420 px to 800 px, in steps of 10 px. Only works while **Match Pill Module width** is off. | 560 px |
| Spotlight height | Slider from 360 px to 900 px, in steps of 10 px. A lower screen shows it a little smaller. | 500 px |
| Notification centre width | Slider from 340 px to 520 px, in steps of 10 px. | 400 px |
| Calendar width | Slider from 340 px to 460 px, in steps of 10 px. | 360 px |
| Weather width | Slider from 340 px to 460 px, in steps of 10 px. | 360 px |

**Closing**

| Option | What it does | Default |
|---|---|---|
| Close delay | Slider from 150 ms to 2000 ms, in steps of 50 ms. How long the open Island waits after the pointer leaves before it closes. Longer is more forgiving, shorter feels snappier. | 450 ms |

#### How to

**Move the Island down from the top edge**

1. Open **Settings > Island & Popups**, **Position** tab.
2. Drag **Island top offset** to the right. (It is grey while the shape is **Notch**.)

**Hide the pills you do not need**

1. Open the **Around the Island** tab.
2. Turn off **System tray**, **Workspace pill** or any other part you do not use.
3. Watch the preview at the top change.

**Stop the cover and waveform from showing while music plays**

1. Open the **Idle display** tab.
2. Turn off **Waveform pill** to hide only the small pill.
3. Or turn off **Mini media player** to hide the cover as well.

**Give the Island more time before it closes**

1. Open the **Popups** tab.
2. Drag **Close delay** to the right, for example to 800 ms.

**Make Spotlight a fixed width**

1. Open the **Popups** tab.
2. Turn off **Match Pill Module width**.
3. Drag **Spotlight width** to the size you want.

#### If something goes wrong

This page shows no error messages. If an option seems to do nothing:

| What you see | What it means and what to do |
|---|---|
| **Waveform pill** is greyed out. | Turn on **Mini media player** first. |
| **Spotlight width** is greyed out. | Turn off **Match Pill Module width** first. |
| The cover, waveform or HUD never appears. | They only show while a media player has a track, or right after the volume or brightness changes. Check that the matching switch is on. |

---

### Settings > Control Centre

This page sets what the Control Centre shows and in which order, its buttons, the media card, how long Caffeine stays on, and the clipboard history. Open it from **DynoShell > Control Centre** in the sidebar. This page has no tabs. It starts with a preview of the Control Centre as you set it.
The button beside the power button in the Control Centre opens it too.

![The Control Centre page in dark mode](images/manual-settings-controlcentre-dark.webp)

#### Options

| Option | What it does | Default |
|---|---|---|
| **What it shows** | | |
| The list of parts | **Music**, **Volume and brightness**, **Wi-Fi and Bluetooth** and **Buttons**, from top to bottom. Drag a row by its grip, or use the arrows. The bin takes it out; **Add ...** below the list brings it back at the end. The last part stays. | All four |
| **Buttons** | | |
| The list of buttons | The round buttons, from left to right, changed in the same way. **Night Light**, **Mute**, **Lock** and **Settings** can be added. | The six described [here](#control-centre) |
| Names under the buttons | Writes what each button does below its icon. | Off |
| Back to the usual parts and buttons (button) | Puts both lists back. Only there when something was changed. | |
| **Media** | | |
| Large media card | Shows the track artwork as a blurred, darkened background on the media card. | Off |
| **Stay awake** | | |
| Caffeine turns itself off after | How long Caffeine (which keeps the computer awake) stays on before it turns itself off. Choices: **Never**, **30 min**, **1 hour**, **2 hours**. | Never |
| **Privacy** | | |
| Record clipboard history | Keeps what you copy (text and images) in the Input popup. Password-manager copies are skipped. Turn off to stop recording; existing history stays until you clear it. | On |

#### How to

**Change what the Control Centre shows**

1. Open the Control Centre and click the round button beside the power button.
2. Under **What it shows**, drag the parts into your order. Take out what you do not use with the bin.
3. Under **Buttons**, do the same for the round buttons, and add others with **Add ...**.

**Use the large media card**

1. Open **Settings > Control Centre**.
2. Turn on **Large media card**.
3. Play some music and open the Control Centre to see it.

**Make Caffeine turn off by itself**

1. Under **Caffeine turns itself off after**, click **30 min**, **1 hour** or **2 hours**.
2. The next time you turn Caffeine on, it turns off after that time.

**Stop recording what you copy**

1. Turn off **Record clipboard history**.
2. Your old history is kept. To delete it, open the Input popup and use its **Clear** button.

#### If something goes wrong

This page shows no error messages.

| What you see | What it means and what to do |
|---|---|
| A password you copied is in the clipboard history. | Only copies that a password manager marks as secret are skipped. Turn off **Record clipboard history** while you copy secrets, and clear the history in the Input popup. |

---

### Settings > Notifications

This page sets how notifications appear: the banners from the Island, a Do Not Disturb schedule and apps you want to silence. DynoShell works with the notification program Mako. Open it from **DynoShell > Notifications** in the sidebar. Every tab starts with a preview.

![The Notifications page in dark mode](images/manual-settings-notifications-dark.png)

#### Banners tab

Notifications appear as banners from the Island.

| Option | What it does | Default |
|---|---|---|
| Hide Mako's own banners | Stops each notification appearing twice (once from DynoShell, once from Mako). Needs the `dynoshell` mode in your Mako config (see `docs/MAKO.md`). | On |
| Mako config (status line) | Says whether your Mako config is ready. It is checked each time the page opens. See "If something goes wrong" for each message. | – |
| Add to Mako config (button) | Only shown when the Mako config is not ready. Makes a backup of your Mako config, adds the DynoShell part to it and reloads Mako. | – |

#### Quiet hours tab

Do Not Disturb holds banners back, except urgent ones. Notifications that arrive meanwhile are still kept in the list.

| Option | What it does | Default |
|---|---|---|
| Do Not Disturb schedule | Turns Do Not Disturb on and off automatically. Do Not Disturb that you switched on yourself is left alone when the window ends. | Off |
| Schedule starts at | A 24-hour time, for example `22:00`. Press Enter to save it. | 22:00 |
| Schedule ends at | A 24-hour time. If it is earlier than the start, the quiet time crosses midnight. | 07:00 |

#### Muted apps tab

A muted app raises no banner. Its notifications are still kept in the list.

| Option | What it does | Default |
|---|---|---|
| One switch per app | Every app that is muted, or that has sent a notification, gets a switch with its name. Turn a switch on to mute that app; turn it off to let its banners through again. | Off (no app is muted) |

#### How to

**Stop every notification showing up twice**

1. Open **Settings > Notifications**, **Banners** tab.
2. Make sure **Hide Mako's own banners** is on.
3. Read the line that starts with "Mako config:". If it is red, click **Add to Mako config**.
4. Wait for "Mako config: ready (dynoshell and do-not-disturb modes found)."

**Have quiet nights**

1. Open the **Quiet hours** tab.
2. Turn on **Do Not Disturb schedule**.
3. Click **Schedule starts at**, type for example `22:00` and press Enter.
4. Click **Schedule ends at**, type for example `07:00` and press Enter.

**Silence one noisy app**

1. Open the **Muted apps** tab.
2. Find the app's name in the list.
3. Turn its switch on. Its notifications still go to the notification centre, but no banner pops up.

#### If something goes wrong

| What you see | What it means and what to do |
|---|---|
| "Mako config: checking..." | The page is still reading your Mako config. Wait a moment. |
| "Mako config: the dynoshell mode is missing, so Mako still draws a second banner." | Click **Add to Mako config**. |
| "Mako config: the do-not-disturb mode is missing, so Do Not Disturb hides nothing." | Click **Add to Mako config**. |
| "Mako config: no file found, so Mako still draws a second banner." | You have no Mako config file yet. Click **Add to Mako config**. |
| "Added to … (a backup was kept next to it) and Mako was reloaded." | It worked. The `…` is the path of your Mako config. |
| "Could not update the Mako config: …" | The file could not be changed. The message ends with the reason. You can do it by hand: add the contents of `config/mako-dynoshell.conf` (in the DynoShell folder) to the end of `~/.config/mako/config`, then run `makoctl reload`. |
| ""…" is not a time. Use 24-hour HH:MM, for example 22:00." | Type the time with hours and minutes, for example `07:00`. |
| "No apps have sent a notification yet. They appear here after the first one." | The Muted apps list fills up once apps send notifications. |
| No banners appear at all, from DynoShell or from Mako. | If DynoShell crashed, Mako may still hide its banners. Run `makoctl mode -r dynoshell` in a terminal. |
| The quiet time never starts. | A start and end at the same time never match. Choose two different times. |

---

### Settings > Lock Screen

DynoShell has its own lock screen in the style of macOS: a large clock, your picture and a password field over a blurred copy of the desktop. While the screen is locked, the Island becomes a round pill with a padlock that opens when you unlock. This page turns it on or off, sets a shortcut, and explains what to do if it fails. Open it from **DynoShell > Lock Screen** in the sidebar. This page has no tabs. It starts with a preview; when the DynoShell lock screen is off, the preview reads "Your own screen locker is used".

![The Lock Screen page in dark mode](images/manual-settings-lockscreen-dark.png)

This is what the lock screen itself looks like:

![The DynoShell lock screen](images/lock-screen.png)

#### Options

| Option | What it does | Default |
|---|---|---|
| **What it looks like** | | |
| Use DynoShell lock screen | On: DynoShell locks the screen itself and checks your login password. Off: locking runs `hyprlock`, as before. | On |
| Lock before sleep | Locks the screen whenever DynoShell puts the computer to sleep: when idle, or from the Control Centre. Needs the DynoShell lock screen (above). | Off |
| Locking after a few idle minutes is set in Power (link) | Opens **Settings > Power**, Idle tab, at **Lock the screen**. | – |
| Lock shortcut | Keys that lock the screen, for example `SUPER+L`. Leave it empty for none. Press Enter to save. The same shortcut is also listed under **Settings > Keyboard**. | Empty (no shortcut) |
| Use it anyway / Cancel (buttons) | Only shown when the keys you typed are already in use. **Use it anyway** takes the keys; **Cancel** keeps things as they were. | – |
| Lock now (button) | Locks the screen at once. Only works while **Use DynoShell lock screen** is on. | – |
| **If something goes wrong** | | |
| Password check | Shows how your password is checked: "The system's login check (PAM "login")". This is information only. | – |
| Your picture | Shows the path of the picture on the lock screen. | `~/.face` |

#### How to

**Lock the screen right now**

1. Open **Settings > Lock Screen**.
2. Click **Lock now**.
3. To unlock, type your normal login password and press Enter.

**Lock the screen with SUPER+L**

1. If your `hyprland.lua` already gives SUPER+L to another locker, remove that line first. Two binds on one key would start two lock programs.
2. Click the **Lock shortcut** field.
3. Type `SUPER+L` and press Enter.
4. If a question appears under the field, read it and click **Use it anyway** or **Cancel**.

**Lock the screen before the computer sleeps**

1. Make sure **Use DynoShell lock screen** is on.
2. Turn on **Lock before sleep**.

**Use your own picture on the lock screen**

1. Save a square picture of yourself as `.face` in your home folder (the full name is `~/.face`).
2. The **Your picture** row shows the path that is used. Without a picture, the lock screen shows your initials.

**Go back to hyprlock**

1. Turn off **Use DynoShell lock screen**.
2. Locking now runs `hyprlock`, as before.

#### If something goes wrong

| What you see | What it means and what to do |
|---|---|
| "The lock screen is not ready." | DynoShell could not lock yet. Wait a moment and click **Lock now** again. |
| "The screen could not be locked (is another lock screen running?)." | Another lock program may be running. Close it, or turn off **Use DynoShell lock screen** to use `hyprlock`. |
| "Use modifiers and a key, e.g. SUPER+SHIFT+space." | The shortcut is not valid. Type modifier keys and a key, joined by `+`. |
| "Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters." | Add SUPER, CTRL or ALT to the shortcut. |
| "… is already used by …. Move it to Lock screen? … will then have no shortcut." | Another DynoShell action uses these keys. Click **Use it anyway** to move them, or **Cancel**. |
| "… is used by your Hyprland config. Use it for Lock screen anyway? Your Hyprland shortcut stops working while DynoShell uses these keys." | Your `hyprland.lua` uses these keys. Click **Use it anyway**, or **Cancel** and pick other keys. |
| **Lock before sleep** and **Lock now** are greyed out. | Turn on **Use DynoShell lock screen** first. |
| DynoShell stopped while the screen was locked, and Hyprland shows a warning instead of your desktop. | The screen stays locked on purpose. Press **Ctrl+Alt+F3** and log in. Run the command below. Then go back with **Ctrl+Alt+F1** (or the number your desktop was on). DynoShell starts, locks at once and asks for your password. |

The command to start DynoShell again:

```sh
hyprctl --instance 0 eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

---

### Settings > Weather

This page sets the place for the weather and the units it uses. The weather data comes from Open-Meteo. Open it from **DynoShell > Weather** in the sidebar. This page has no tabs. It starts with a preview that shows a temperature in your chosen unit.

![The Weather page in dark mode](images/manual-settings-weather-dark.png)

#### Options

| Option | What it does | Default |
|---|---|---|
| **Place** | | |
| Location | The city to show. Only the part before the first comma is searched. Press Enter to save. | Jakarta, Indonesia |
| Country code | A two-letter code (ID, US, DE…) to narrow the search. Leave it empty to search worldwide. | ID |
| **Units** | | |
| Temperature | Choices: **Celsius**, **Fahrenheit**. | Celsius |
| Wind speed | Choices: **km/h**, **m/s**, **mph**, **knots**. | km/h |

#### How to

**Show the weather for your town**

1. Open **Settings > Weather**.
2. Click **Location**, type your town, for example `Berlin`, and press Enter.
3. Click **Country code**, type the two letters of your country, for example `DE`, and press Enter.
4. Open the Weather popup from the Island to check it.

**Find a town that shares its name with another**

1. Type the town in **Location**.
2. Type the country in **Country code**, for example `US` or `GB`. The search then looks only in that country.

**Use Fahrenheit and miles per hour**

1. Under **Temperature**, click **Fahrenheit**.
2. Under **Wind speed**, click **mph**.

#### If something goes wrong

The page itself only checks the country code. Problems with the location show up in the Weather popup.

| What you see | Where | What it means and what to do |
|---|---|---|
| ""…" is not a two-letter country code, for example DE or US. Leave it empty to search worldwide." | Under Country code | Type exactly two letters, or clear the field. |
| "Set a location in Settings > Weather." | Weather popup | The Location field is empty. Type a town. |
| "Location not found." or "Unable to find the location." | Under Country code, and the Weather popup | Check the spelling of the town. Try another country code, or clear it to search worldwide. |
| "The weather is for …." | Under Country code | The place that was found. If it is another one with the same name, type its country code. |
| "Network connection failed." | Weather popup | The computer is offline. Check your Wi-Fi or cable. |
| "The weather service did not answer in time." | Weather popup | The service is slow or down. Try again later. |
| "Unable to load weather forecast.", "Weather data is incomplete." or "Invalid weather response." | Weather popup | The service sent back an error or bad data. Try again later. |

## Settings: Connections and Devices

These pages sit in two groups in the Settings sidebar. **Connections** holds Wi-Fi, Bluetooth, Network and VPN. **Devices** holds Display, Sound, Keyboard, Mouse & Touchpad and Power.

A few things work the same way on every page here:

- **Tabs.** Most pages have tabs along the top. Click a tab name to switch.
- **The status card.** Wi-Fi, Bluetooth, Network and VPN show a large card at the top on every tab. It tells you the state at a glance (for example the network you are on and its signal).
- **Lists with buttons.** A row in a list (a network, a device, a connection) has its buttons on the right. Buttons that remove something always ask first, in the same row: you then see a red button to confirm and a **Keep** button to change your mind.
- **"Not available in this window."** If a page shows this, the part of DynoShell that runs it was not started with the Settings window. Close Settings and open it again from the Island or the Control Centre.
- **Hyprland changes.** Display, Keyboard and Mouse & Touchpad send changes straight to the running Hyprland. This needs Hyprland 0.55 or newer with a Lua config (`hyprland.lua`). Each page tells you which line to add to `hyprland.lua` if you want the change to stay even when DynoShell is not running.

---

### Settings > Wi-Fi

Use this page to turn Wi-Fi on or off, join, leave and forget networks, and change how a saved network connects. The second tab lets you join a hidden network and share this computer's connection as a hotspot.

![Settings, Wi-Fi page](images/settings-wifi-dark.png)

**About scanning.** When you open this page with Wi-Fi on, DynoShell starts looking for networks by itself. The search stops on its own after 25 seconds, when you leave the page, or when Wi-Fi goes off. While it runs you see "Looking for networks...". Only one search runs at a time: starting a Wi-Fi search stops a Bluetooth search.

**The status card** shows one of: "Wi-Fi is switched off" (a hardware switch is off), "Wi-Fi is off", the name of the network you are on, or "Not connected". Under it you see the signal (for example "Excellent signal · 82%"). The small facts show the security of your network, how many networks are saved, how many are nearby, and the name of your Wi-Fi adapter.

#### Networks tab

| Option | What it does | Default |
|---|---|---|
| **Wi-Fi** (toggle) | Turns the wireless radio on or off. It is greyed out when a hardware switch or a key on the computer has turned Wi-Fi off; switch it on there first. | From the system |
| **Connect automatically** (toggle) | Joins a saved network by itself when it is in range. Only shown when your system supports it. | From the system |
| **Scan for networks** (button) | Looks for networks again. Greyed out while a search is running. Shown only when Wi-Fi is on. | — |
| **Connected network** (list) | The network you are on now. Row buttons: **Disconnect** leaves the network. **Details** opens its settings (see "Network details" below). | — |
| **Saved networks** (list) | Networks you have joined before. Row buttons: **Connect** joins it. **Forget** asks "Forget this network? Its saved password is removed." – press **Forget network** to confirm or **Keep** to stop. **Details** opens its settings. | — |
| **Available networks** (list) | New networks nearby. Row button: **Connect**. For a network with a password, a password box opens under the row, with **Show**/**Hide**, **Join network** and **Cancel**. While a network is connecting its row shows **Cancel**. | — |
| **Sort networks** (choice) | **Strongest first** or **A to Z**. | Strongest first |
| **Hide weak networks** (toggle) | Leaves out new networks with a weak signal (under 25%). Saved and connected networks always show. A line tells you how many were hidden. | Off |

Each network row shows its name, signal bars and one line such as "Connected · WPA/WPA2 · Excellent (82 %)". The security word can be Open, Enhanced Open, WEP, WPA/WPA2, WPA3, Enterprise or Unknown security. The signal word is Excellent (75% and up), Good (50% and up), Fair (25% and up) or Weak.

**Network details.** Press **Details** on a saved or connected network (this needs NetworkManager's `nmcli` program). The row opens and shows:

| Option | What it does | Default |
|---|---|---|
| IP address, Subnet mask, Router, DNS servers in use, Hardware address, Channel, Speed, Security | Facts about the connection now. Shown only while connected. If not connected you see "Not connected. Connect to see the address and the router." | — |
| **Connect automatically** (toggle) | Joins this network by itself when it is available. | From the saved network |
| **Priority** (choice) | **Preferred**, **Normal** or **Last**: which network wins when several saved ones are in range. | Normal (from the saved network) |
| **Low data mode** (toggle) | Tells apps this connection has a data limit, so they download less. | From the saved network |
| **Private Wi-Fi address** (choice) | **System default**, **Random** (a new address each time), **Fixed** (one per network) or **Off** (the real hardware address). The connection restarts when you change it. | System default |
| **Configure IPv4** (choice) | **Automatic** or **Manual**. Manual shows three fields: **Manual address** (e.g. 192.168.1.50), **Manual subnet mask** (e.g. 255.255.255.0) and **Manual router** (e.g. 192.168.1.1). | From the saved network |
| **Apply address** (button) | Saves the address choice above. | — |
| **Back to automatic** (button) | Puts the address back to automatic. Use it if a change broke your internet. | — |
| **DNS servers** (choice) | **Automatic**, **Cloudflare** (1.1.1.1, 1.0.0.1), **Google** (8.8.8.8, 8.8.4.4), **Quad9** (9.9.9.9, 149.112.112.112) or **Custom**. All except Custom apply at once. | From the saved network |
| **DNS addresses** (text) + **Apply DNS** (button) | Only for Custom. Type up to 6 addresses separated by commas (IPv4 and IPv6 both work), then press Apply DNS. | — |
| **Search domains** (text) | Names tried after a short host name, for example `home.lan`. Up to 6. Used the next time the connection starts. | From the saved network |
| **MTU** (text) | The biggest packet the connection sends, 576 to 9000. Leave empty for automatic. | Automatic |
| **Show password** / **Copy password** / **Hide** (buttons) | Shows the saved Wi-Fi password, copies it to the clipboard, or hides it again. | — |

After a change to the address or DNS, DynoShell checks the internet. If the internet stopped working because of the change, it puts the old settings back by itself.

**Enterprise networks** (work or university networks that need a user name or certificate) show the note: "This is an enterprise network (it needs a user name or a certificate). Save it once with nmtui or nm-connection-editor. After that it appears here as saved and connects like the others."

#### Adapter & hotspot tab

| Option | What it does | Default |
|---|---|---|
| **Adapter name** (info) | The name of your Wi-Fi card, for example `wlan0`. | From the system |
| **Hardware address** (info) | The card's hardware (MAC) address. | From the system |
| **Join a hidden network**: **Network name** (text) | The exact name of a network that does not show in the list. At most 32 characters. | Empty |
| **Security** (choice) | **Password** or **Open**. | Password |
| Password box | "Wi-Fi password". Only shown for Password. Has **Show**/**Hide**. | Empty |
| **Join hidden network** (button) | Joins the network. Greyed out until a valid name is typed. The password is forgotten as soon as it worked. | — |
| **Personal hotspot**: **Hotspot name** (text) | The name other devices will see. At most 32 characters. | DynoShell |
| **Start hotspot** (button) | Starts the hotspot. | — |
| **Stop hotspot** (button) | Stops it. Shown while the hotspot is on. | — |
| **Show password** / **Copy password** / **Hide** (buttons) | NetworkManager makes the hotspot password. Show it, copy it, or hide it. Shown while the hotspot is on. | — |

The hidden network form and the hotspot need NetworkManager's `nmcli` program.

#### How to

**Join a network with a password**
1. Open Settings and click **Wi-Fi** under Connections.
2. Make sure the **Wi-Fi** toggle is on. Wait a few seconds for the list to fill.
3. Find your network under **Available networks** and press **Connect**.
4. Type the password in the box that opens. Press **Show** to check what you typed.
5. Press **Join network** (or Enter). The button says "Connecting..." for a moment.
6. When it works, the network moves to **Connected network** and the password box closes.

**Join an open network** (no password)
1. Find it under **Available networks**. Its line says "Open".
2. Press **Connect**. No password is asked.

**Join a hidden network**
1. Click the **Adapter & hotspot** tab.
2. Under **Join a hidden network**, type the exact **Network name**. Capital letters matter.
3. Pick **Password** or **Open** under **Security**.
4. For Password, type the password.
5. Press **Join hidden network**. You see "Connected to *name*." when it works.

**Start a hotspot** (share this computer's internet)
1. Plug in a network cable if you can. The hotspot uses the Wi-Fi card, so this computer leaves its own Wi-Fi network (unless it has a second Wi-Fi card).
2. Click the **Adapter & hotspot** tab.
3. Under **Personal hotspot**, change **Hotspot name** if you like.
4. Press **Start hotspot**. You see "Hotspot started."
5. Press **Show password** and type that password on your phone or other device.
6. Press **Stop hotspot** when you are done.

**See or copy a saved Wi-Fi password**
1. Press **Details** on the network.
2. Scroll to the bottom of the details and press **Show password**.
3. Press **Copy password** to put it on the clipboard, then **Hide**.

**Use a different DNS server** (for example Cloudflare)
1. Press **Details** on your connected network.
2. Under **DNS servers**, click **Cloudflare**. It applies at once.

**Set a fixed (static) address**
1. Press **Details** on your network.
2. Set **Configure IPv4** to **Manual**.
3. Fill in **Manual address**, **Manual subnet mask** and **Manual router**.
4. Press **Apply address**.

**Forget a network**
1. Under **Saved networks**, press **Forget** on the row.
2. Press **Forget network** to confirm.

#### If something goes wrong

| Message | What to do |
|---|---|
| "No Wi-Fi adapter was found. This is normal on a desktop computer without a Wi-Fi card. Wi-Fi also needs NetworkManager to be running." | Check that your computer has Wi-Fi, and that the NetworkManager service is running. |
| "Wi-Fi is switched off" / "Switched off by a hardware switch or a key on this computer. Switch it on there first." | Look for a Wi-Fi switch or a key with an aerial symbol (often with Fn). Also check **Airplane mode** on the Network page. |
| "No other networks found. Press Scan for networks to look again." | Press **Scan for networks**. Move closer to the router. |
| "Enter the password." / "A WPA password has at least 8 characters." / "A WPA password has at most 63 characters." / "A WEP key has 5 or 13 characters, or 10 or 26 hex digits." | The password is too short, too long or empty. Type it again. |
| "The password was not accepted. Check it and try again." | The password is wrong. Press **Show** and check capital letters. For a saved network the box opens by itself: type the new password. |
| "Authentication timed out." / "The connection failed." / "Could not connect." | Try again. Move closer to the router. |
| "The Wi-Fi adapter disconnected." / "The network is no longer in range." | The network went away. Wait, then press **Scan for networks**. |
| "Network details, hidden networks and the hotspot need NetworkManager's nmcli program. Install NetworkManager and make sure it is running." | Install the NetworkManager package and start its service. |
| "The details of this connection could not be read." | Close and open **Details** again. |
| "The network name has characters that cannot be used." / "A network name can be at most 32 bytes long." | Use a shorter name, without unusual characters. |
| "Could not connect. Check the name and the password." | For a hidden network, check the exact name and password. |
| "The hotspot could not be started. The adapter may not support it." | Some Wi-Fi cards cannot make a hotspot. |
| "No password is saved here. The network may be open, or the system keeps the password in a keyring." | Nothing is wrong; the password is kept elsewhere or there is none. |
| "Copying needs the wl-clipboard package (wl-copy)." | Install the `wl-clipboard` package. |
| "The internet stopped working with the new settings, so the old ones were restored." | Your change did not work and was undone. Check the values. |
| "Saved and applied. The internet does not seem to work. If the change caused it, press Back to automatic." | Press **Back to automatic**. |
| "This system did not allow the change. A password prompt for administrators may be needed." | You need administrator rights. A password window (polkit agent) must be running. |
| "NetworkManager is not running." / "NetworkManager did not answer in time. Try again in a moment." | Start NetworkManager, or wait and try again. |

---

### Settings > Bluetooth

Use this page to turn Bluetooth on or off, and to pair, connect, disconnect and forget devices such as headphones, mice and keyboards. The second tab sets how other devices see this computer.

![Settings, Bluetooth page](images/settings-bluetooth-dark.png)

**About scanning.** When you open this page with Bluetooth on, DynoShell starts looking for devices by itself. The search stops on its own after 25 seconds, when you leave the page, or when Bluetooth goes off. While it runs you see "Looking for devices...". Starting a Bluetooth search stops a Wi-Fi search.

**The status card** shows "Bluetooth is off", "On", or how many devices are connected (for example "1 device connected"). Under it you see which devices are connected. The facts show the battery of the first connected device that reports one, how many devices are paired and nearby, and "Visible" when this computer can be found.

**The Bluetooth toggle** sits above the tabs, so it is on both tabs.

| Option | What it does | Default |
|---|---|---|
| **Bluetooth** (toggle) | Turns the Bluetooth adapter on or off. | From the system |

#### Devices tab

| Option | What it does | Default |
|---|---|---|
| **Scan for devices** (button) | Looks for devices again. Greyed out while a search is running. | — |
| **Connected devices** (list) | Devices in use now. Row buttons: **Disconnect**, **Details**. | — |
| **Paired devices** (list) | Devices you have set up before. Row buttons: **Connect**, **Forget** (asks "Forget this device? You will have to pair it again." – press **Forget device** or **Keep**), **Details**. | — |
| **Nearby devices** (list) | New devices in range. Row button: **Pair**. While pairing the row shows **Cancel**. Pairing works for devices that need no PIN code. | — |
| **Hide devices without a name** (toggle) | Leaves out nearby devices that only show an address, such as other people's phones, watches and beacons. A line tells you how many were hidden. | Off |

Each device row shows its name and a line such as "Connected · Battery 80 %". The state word is Connected, Connecting..., Disconnecting..., Pairing..., Paired or Available.

**Device details.** Press **Details** on a paired or connected device:

| Option | What it does | Default |
|---|---|---|
| Type, Address, Model name, Battery, Pairing, Adapter | Facts about the device. | — |
| **Name** (text) | A new name for the device, shown in DynoShell and other apps. At most 64 characters. | The device's name |
| **Connect automatically** (toggle) | Trusts the device so it can connect by itself when it is near. | From the system |
| **Allow waking the computer** (toggle) | Lets the device wake the computer from sleep. Useful for keyboards and mice. | From the system |
| **Block this device** (toggle) | A blocked device cannot connect until it is unblocked. | From the system |

#### Adapter tab

| Option | What it does | Default |
|---|---|---|
| **Name** (info) | The name other devices see for this computer. | From the system |
| **Adapter** (info) | The adapter's id, for example `hci0`. | From the system |
| **Visible to other devices** (toggle) | Lets nearby devices find this computer while you pair them. | From the system |
| **Visible for** (dropdown) | How long the computer stays visible: **1 minute**, **3 minutes**, **5 minutes**, **10 minutes** or **Until I switch it off**. | From the adapter |
| **Allow pairing requests** (toggle) | Lets other devices ask to pair with this computer. Pairing you start from this page always works. | From the system |

These three options only show while Bluetooth is on. Otherwise you see "Turn Bluetooth on to change how this computer is seen."

#### How to

**Pair headphones (or a mouse, keyboard or speaker)**
1. Open Settings and click **Bluetooth** under Connections.
2. Turn on the **Bluetooth** toggle.
3. Put the headphones in pairing mode. (Usually you hold the power button until a light flashes. See the headphones' manual.)
4. Wait for them to appear under **Nearby devices**. If they do not, press **Scan for devices**.
5. Press **Pair** on their row. The line says "Pairing...".
6. When done, they move to **Connected devices** (or **Paired devices**; then press **Connect**).
7. To make sound play through them, check **Output device** on the Sound page.

**Make a device reconnect by itself**
1. Press **Details** on the device.
2. Turn on **Connect automatically**.

**Rename a device**
1. Press **Details** on the device.
2. Type a new name in **Name** and press Enter.

**Let a phone find this computer**
1. Click the **Adapter** tab.
2. Turn on **Visible to other devices**.
3. Choose how long under **Visible for**.
4. Start pairing from the phone.

#### If something goes wrong

| Message | What to do |
|---|---|
| "No Bluetooth adapter was found. Bluetooth also needs the bluetooth service (BlueZ) to be running." | Check that your computer has Bluetooth, and that the `bluetooth` service is running. |
| "Bluetooth is off. Turn it on to see devices." | Turn on the **Bluetooth** toggle. |
| "No new devices found. Put the device in pairing mode and press Scan for devices." | Put the device in pairing mode again, then press **Scan for devices**. |
| A device asks for a PIN code | This page pairs only devices that need no PIN code. |
| "Type a name." / "Use at most 64 characters." | The new name is empty or too long. |
| "The name could not be changed." | Try again while the device is connected. |
| A device is not in the list | Turn off **Hide devices without a name**: it may only show its address. |

---

### Settings > Network

This page shows whether the internet works, lets you turn on airplane mode, manages the network cable (Ethernet), and lists every connection NetworkManager has saved. Wi-Fi and Bluetooth have their own pages.

![Settings, Network page](images/settings-network-dark.png)

**The status card** shows the internet state: "Connected to the internet", "Connected, but the internet may not be reachable", "Sign-in needed (captive portal)", "Not connected" or "Not checked". The facts show your Wi-Fi network, the cable and its speed, your VPN, and "Airplane mode" when it is on.

#### Overview tab

| Option | What it does | Default |
|---|---|---|
| **Internet status** (info) | The same state as the card, in words. | — |
| **Check again** (button) | Asks NetworkManager to test the internet now. | — |
| **Check the internet connection** (toggle) | NetworkManager asks a web address now and then, to notice a sign-in page (as in hotels) or a lost connection. Turning it off stops those requests. | From the system |
| **Airplane mode** (toggle) | Turns Wi-Fi and Bluetooth off. Turning it off switches them both back on. | Off (from the system) |
| **Cable** (list) | One row per Ethernet port. The line says "Connected", "Cable unplugged", "Connecting...", "Disconnecting..." or "Not connected", with the speed. Row buttons: **Connect** (when a cable is in but not connected), **Disconnect** (when connected), **Details** (the same details as for Wi-Fi, without the Wi-Fi parts). | — |

"Check again" and the "Check the internet connection" toggle only show when your system can check the internet.

#### Saved connections tab

| Option | What it does | Default |
|---|---|---|
| **Saved connections** (dropdown) | Shows only one kind: **All connections**, **Wi-Fi**, **Ethernet**, **VPN** or **Other**. Each shows how many there are, for example "Wi-Fi (4)". | All connections |
| Connection list | One row per saved connection. The line shows its kind and "In use on *device*", "In use" or "Not in use". Row buttons: **Details** opens its settings (see "Network details" on the Wi-Fi page). **Remove** asks first – press **Remove connection** or **Keep**. Removing a connection in use disconnects it now. | — |

#### How to

**Turn on airplane mode**
1. Open Settings and click **Network** under Connections.
2. Turn on **Airplane mode**. Wi-Fi and Bluetooth turn off.
3. Turn it off again to switch them both back on.

**Sign in to a hotel or café network**
1. If the card says "Sign-in needed (captive portal)", open your web browser and visit any web page. The sign-in page should appear.
2. After signing in, press **Check again**.

**Set a fixed address on a cable connection**
1. Under **Cable**, press **Details** on your port.
2. Set **Configure IPv4** to **Manual** and fill in the three fields.
3. Press **Apply address**.

**Clean up old connections**
1. Click the **Saved connections** tab.
2. Choose a kind in the **Saved connections** dropdown, or leave **All connections**.
3. Press **Remove** on a row, then **Remove connection**.

#### If something goes wrong

| Message | What to do |
|---|---|
| "Connected, but the internet may not be reachable" | Your router may have lost its internet. Restart the router, then press **Check again**. |
| "No Ethernet adapter was found." | This computer has no cable port (or it is not recognised). |
| "Cable unplugged" | Plug the cable in firmly at both ends. |
| "Saved connections need NetworkManager's nmcli program. Install NetworkManager and make sure it is running." | Install the NetworkManager package and start its service. |
| "No connection is saved yet." / "No saved connection of this kind." | Nothing is saved, or nothing of the kind you chose. Choose **All connections**. |
| "Could not remove it." / "That saved connection no longer exists." | Press **Check again** or reopen the page; the list may be out of date. |
| "Could not read the saved connections." | Make sure NetworkManager is running, then reopen the page. |

---

### Settings > VPN

A VPN sends your internet traffic through a private tunnel. Use this page to connect and disconnect VPNs, and to add a new one from the file your VPN provider gave you. It works with WireGuard (`.conf`) and OpenVPN (`.ovpn`) files.

![Settings, VPN page](images/settings-vpn-dark.png)

**The status card** shows the name of the VPN in use, or "No VPN connected". The facts show how many VPNs are saved, how many are WireGuard, and how many are "OpenVPN or other".

#### Connections tab

| Option | What it does | Default |
|---|---|---|
| **VPN connections** (list) | Your saved VPNs. The line shows "WireGuard" or "VPN" and "Connected" or "Not connected". Row buttons: **Connect** or **Disconnect**; **Details** (shows **Connect automatically**, a toggle that starts this VPN by itself when it is available); **Remove** (asks "Remove this VPN? Its saved settings are deleted." – press **Remove VPN** or **Keep**). | — |

#### Add a VPN tab

| Option | What it does | Default |
|---|---|---|
| **Found in Downloads** (list) | `.conf` and `.ovpn` files in your Downloads folder, marked "WireGuard file" or "OpenVPN file". Press **Use this file** to fill in the form below; the button then says **Chosen**. Only shown when such files exist. | — |
| **Configuration file** (text) | The full path of the file, for example `/home/you/office.conf`. | Empty |
| **VPN type** (choice) | **WireGuard** or **OpenVPN**. Set by itself from the file name ending (`.ovpn` means OpenVPN); change it if it is wrong. | WireGuard |
| **Import VPN** (button) | Adds the VPN. Greyed out until the path is valid. | — |

WireGuard works with NetworkManager as it is. OpenVPN needs the NetworkManager OpenVPN plugin (often called `networkmanager-openvpn`). A VPN that needs a password asks for it in `nm-connection-editor`.

#### How to

**Import a WireGuard file**
1. Save the `.conf` file from your provider into your **Downloads** folder.
2. Open Settings and click **VPN** under Connections.
3. Click the **Add a VPN** tab.
4. Under **Found in Downloads**, press **Use this file** next to your file. (Or type the full path in **Configuration file**.)
5. Check that **VPN type** says **WireGuard**.
6. Press **Import VPN**. You see "VPN added."
7. Click the **Connections** tab and press **Connect** on the new VPN.

**Import an OpenVPN file**
1. Install the NetworkManager OpenVPN plugin with your package manager.
2. Follow the WireGuard steps above with your `.ovpn` file. **VPN type** should say **OpenVPN**.

**Start a VPN by itself**
1. Press **Details** on the VPN.
2. Turn on **Connect automatically**.

#### If something goes wrong

| Message | What to do |
|---|---|
| "VPN needs NetworkManager's nmcli program. Install NetworkManager and make sure it is running." | Install the NetworkManager package and start its service. |
| "No VPN is saved yet. Import a file below to add one." | Use the **Add a VPN** tab. |
| "Enter the full path of the file." / "Enter the full path, starting with /." / "This path cannot be used." | Type the whole path, starting with `/`, or pick a file under **Found in Downloads**. |
| "The program for this kind of VPN is not installed." | Install the plugin (for OpenVPN: `networkmanager-openvpn`). |
| "The file could not be imported. Check that it is a valid VPN file and that its NetworkManager plugin is installed." | Check the file came from your provider, and the plugin is installed. |
| "A password is needed. Set it once in nm-connection-editor." | Open `nm-connection-editor`, save the password there, then connect again. |
| "The connection could not be started." | Check your internet works without the VPN, then try again. |

---

### Settings > Display

Use this page to set up your monitors: which one is on, resolution, refresh rate, scale (size of text and windows), rotation, mirroring and how screens sit next to each other. The second tab sets screen brightness.

![Settings, Display page](images/settings-display-dark.png)

**Keep these settings?** After a change that could leave a screen unreadable (resolution, refresh rate, scale, rotation, 10-bit colour, mirror, turning a display on or off), a banner asks "Keep these settings?". It counts down 15 seconds. Press **Keep** to keep the change, or **Revert** to go back. If you do nothing, the old settings come back by themselves.

#### Displays tab

All options below apply to the display you picked.

| Option | What it does | Default |
|---|---|---|
| **Arrangement** (picture) | A picture of your monitors. Click one to pick it. Drag it to place it next to another. | From Hyprland |
| **Display to set up** (dropdown) | Picks a display by name. Only with more than one display. The line under it shows its size in inches, "built-in", resolution, refresh rate and scale. With one display you see this line as an info row instead. | The focused display |
| **Use this display** (toggle) | Off leaves the display dark; windows move to the others. You cannot turn off the last display that is on. Only with more than one display. | On |
| **Resolution** (dropdown) | Every size the display offers, largest first, for example "2560 × 1440 (16:9)". | From Hyprland |
| **Refresh rate** (dropdown) | The rates for that resolution, fastest first, for example "144 Hz". Higher is smoother; it uses a little more power. | From Hyprland |
| **Scale** (dropdown) | Makes text and windows bigger on a sharp screen. Shown as percent, for example 100 %, 125 %, 150 %, 160 %, 175 %, 200 %, 250 %, 300 % (or the scales the display offers). | From Hyprland |
| **Rotation** (dropdown) | **Normal**, **90° (portrait)**, **180° (upside down)**, **270° (portrait)**, **Flipped**, **Flipped, 90°**, **Flipped, 180°**, **Flipped, 270°**. | Normal (from Hyprland) |
| **Variable refresh rate** (toggle) | Adaptive sync (FreeSync / G-Sync compatible): smoother games and video, no tearing. Only shown on displays that support it. | From Hyprland |
| **10-bit colour** (toggle) | Smoother gradients on displays that support it. Some screen recorders do not. | From Hyprland |
| **Mirror** (dropdown) | **Do not mirror**, or another display to copy. Only with more than one display. | Do not mirror |
| **Reset this display** (button) | Forgets every change made here for this display and goes back to your Hyprland settings. Only shown after you changed something. | — |

#### Brightness tab

| Option | What it does | Default |
|---|---|---|
| **Brightness** (slider) | One level for the built-in screen and every external monitor that supports DDC/CI. 5 % to 100 %, in steps of 1. It never goes below 5 %, so the screen cannot go fully dark. With one screen, a line names your external monitor. | From the system |
| **Each screen** (sliders) | A slider for every screen. Only with more than one. The brightness keys keep the difference between them; the slider above makes them the same again. | From the system |
| Night light link | "Night light has moved to Accessibility". Click it to go there. | — |

At the bottom you see the line to add to `hyprland.lua` to keep display changes when DynoShell is not running: `pcall(dofile, "<config folder>/monitors.lua")`, after your own monitor lines.

#### How to

**Make text and windows bigger (set display scale)**
1. Open Settings and click **Display** under Devices.
2. If you have more than one display, click the one you want in **Arrangement**.
3. Open **Scale** and pick a bigger value, for example **125 %** or **150 %**.
4. Check the screen. Press **Keep** in the banner within 15 seconds. If the screen is hard to read, wait: it goes back by itself.

**Change the resolution or refresh rate**
1. Pick the display.
2. Choose a **Resolution**, then a **Refresh rate**.
3. Press **Keep** in the banner.

**Place a second monitor on the left or right**
1. Drag the monitor in **Arrangement** to the side where it stands on your desk.
2. Move your mouse across to check.

**Copy one screen to a projector**
1. Pick the projector.
2. In **Mirror**, pick your main display.
3. Press **Keep**.

**Change brightness**
1. Click the **Brightness** tab.
2. Drag the **Brightness** slider, or the one of a single screen under **Each screen**.

The brightness keys of your keyboard do the same when they are set in **Settings > Keyboard > Shortcuts** (**Use
suggested** or the rows **Brighter** and **Darker**). If your own Hyprland config binds them to `brightnessctl`, they
only change the screen of a laptop: use `qs -c dynoshell ipc call brightness up` and `down` there instead.

**Set the brightness of an external monitor for the first time**
1. Install `ddcutil` and restart the computer once, so that Linux loads what it needs (`i2c-dev`).
2. Open the menu of the monitor with its own buttons and turn on **DDC/CI**, if it has such an entry.
3. Open **Settings > Display > Brightness**. If the monitor cannot be set, the reason stands there.

#### If something goes wrong

| Message | What to do |
|---|---|
| "Reading the displays…" | Wait a moment. |
| "Display settings are not available. hyprctl was not found. Display settings need Hyprland." | You are not running Hyprland, or `hyprctl` is missing. |
| "Display settings are not available. Hyprland did not answer." / "Hyprland reported no display." | Restart Hyprland, then reopen Settings. |
| "Hyprland did not accept the change. It needs Hyprland 0.55+ with a Lua config." | Update Hyprland, and use a Lua config (`hyprland.lua`). |
| "Hyprland did not answer in time. It needs Hyprland 0.55+ with a Lua config." | Try again. |
| "The last display that is on cannot be switched off." | Turn another display on first. |
| A screen went black after a change | Do nothing. After 15 seconds "The previous settings are back." |
| "Brightness control is not available. It needs brightnessctl for a laptop screen, or ddcutil for an external monitor." | Install `brightnessctl` (laptop) or `ddcutil` (external monitor). |
| "…: Install ddcutil to set its brightness here." | Install `ddcutil` and restart the computer once. |
| "…: The part of Linux that talks to monitors (i2c-dev) is not loaded. …" | Restart the computer once after installing `ddcutil`, or run `sudo modprobe i2c-dev`. |
| "…: Your account may not talk to monitors. …" | Restart once. If that does not help: `sudo usermod -aG i2c $USER`, then log out and in. |
| "…: It does not answer. …" | Turn on DDC/CI in the monitor's own menu. If it is on, try another cable or adapter: some do not pass it on. |
| "…: It answers, but its brightness cannot be set over the cable. …" | Use the buttons on the monitor. |

---

### Settings > Sound

Use this page to choose speakers and microphone, set volumes, test them, set the volume of each app, choose sound card profiles, and fix "no sound".

![Settings, Sound page](images/settings-sound-dark.png)

**The "no sound" banner.** When only PipeWire's "Dummy Output" exists, or the sound system is not running, a banner at the top tells you what is wrong. Many banners have a button that fixes it: **Turn it on** (for a sound card that is switched off) or **Restart the sound system**.

#### Output tab

| Option | What it does | Default |
|---|---|---|
| Volume picture | Shows "Volume *n* %". | — |
| **Output device** (dropdown) | Where sound plays: speakers, headphones or a monitor. | From the system |
| **Output port** (dropdown) | Which connector of this device plays: speakers, headphones, line out. Unplugged ports say "(unplugged)". Only shown when the device has more than one. | From the system |
| **Volume** (slider) | Output volume of the default speakers or headphones. 0 % to 100 %, in steps of 1. | From the system |
| Balance link | "Balance has moved to Accessibility". Click it to go there. Only for stereo devices. | — |
| **Mute** (toggle) | Silences the output without changing the volume. | From the system |
| **Play a test sound** (button) | Plays a tone on the left, then on the right. | — |

#### Input tab

| Option | What it does | Default |
|---|---|---|
| Microphone picture | Shows "Microphone *n* %". | — |
| **Input device** (dropdown) | The microphone apps record from. | From the system |
| **Input port** (dropdown) | Which connector records: the built-in microphone, a headset or line in. Only shown when there is more than one. | From the system |
| **Microphone volume** (slider) | How loud the microphone records. 0 % to 100 %, steps of 1. Greyed out while muted. | From the system |
| **Mute microphone** (toggle) | No app hears the microphone while this is on. | From the system |
| **Test the microphone** (button) | Records 3 seconds, plays them back, then deletes them. You see "Recording… say something." then "Playing it back…". | — |

#### Apps tab

The volume of each app that is playing sound now. One row per app:

| Option | What it does | Default |
|---|---|---|
| App volume (slider, named after the app) | The app's own volume, 0 % to 100 %. | From the system |
| Mute button (speaker icon) | Mutes or unmutes that app. | — |
| **Play *app* on** (dropdown) | Sends that app's sound to another output. Only shown with more than one real output. | From the system |

If nothing plays you see "No app is playing sound right now."

#### Advanced tab

| Option | What it does | Default |
|---|---|---|
| **Sound cards** (one dropdown per card) | The card's profile decides which outputs and inputs it offers (analog, HDMI, headset…). **Off** gives none. Profiles that cannot be used now say "(unavailable)". | From the system |
| **Restart the sound system** (button) | Restarts PipeWire, its PulseAudio part and WirePlumber for your user (no password). Apps playing sound may need to start playing again. | — |

#### How to

**Fix "no sound"**
1. Open Settings and click **Sound** under Devices.
2. If a banner shows at the top, read it and press its button (**Turn it on** or **Restart the sound system**).
3. On the **Output** tab, check **Output device** is the speakers or headphones you want.
4. Check **Mute** is off and **Volume** is above 0.
5. If the device has an **Output port**, pick the right connector (for example headphones).
6. Press **Play a test sound**. You should hear a tone on the left, then on the right.
7. Still nothing? Click the **Advanced** tab. Try another profile for your sound card, or press **Restart the sound system**.

**Use Bluetooth headphones for sound**
1. Pair and connect them on the Bluetooth page.
2. On the **Output** tab, pick them in **Output device**.

**Make one app quieter**
1. Click the **Apps** tab while the app plays sound.
2. Drag its slider, or press its speaker button to mute it.

**Test your microphone**
1. Click the **Input** tab.
2. Pick your microphone in **Input device**. Make sure **Mute microphone** is off.
3. Press **Test the microphone** and speak. You hear yourself after 3 seconds.

#### If something goes wrong

| Message | What to do |
|---|---|
| "Only a Dummy Output is available" – "No card offers an output right now. Try another profile below, or restart the sound system." | Press **Restart the sound system**, or try another profile on the **Advanced** tab. |
| "*Card* is switched off" – "Its profile is Off, so it has no output…" | Press **Turn it on**. |
| "The sound system is not running" | Press **Restart the sound system**. |
| "The sound system does not answer" | Press **Restart the sound system**. |
| "WirePlumber is not running" | Press **Restart the sound system**. |
| "The sound card is not used" | Press **Restart the sound system**. If not fixed, another program may hold the card. |
| "No sound card was found" – "…Many laptops need the sof-firmware package (and alsa-ucm-conf); install them and restart the computer." | Install `sof-firmware` and `alsa-ucm-conf`, then restart the computer. |
| "pactl is missing" | Install `pipewire-pulse` (or `pulseaudio`). |
| "This pactl is too old to list devices (PulseAudio 16 or newer is needed)." | Update your sound packages. |
| "Volume control is not available. It needs PipeWire with the wpctl command; check the About page." | Install PipeWire (with WirePlumber, which gives `wpctl`). |
| "No microphone was found." | Plug in a microphone, or check the card profile on the **Advanced** tab. |
| "The test sound could not be played: …" / "The microphone could not be recorded: …" / "The recording could not be played: …" | Check the device is chosen and not muted, then try again. |
| "Restarting the sound system failed: …" | Log out and back in, or restart the computer. |

---

### Settings > Keyboard

This page is the language centre of your computer. Here you add input languages (keyboard layouts), set up input methods for languages like Chinese or Japanese, choose the system language and formats, change typing options, test your keyboard and set DynoShell's keyboard shortcuts.

![Settings, Keyboard page](images/settings-keyboard-dark.png)

#### Layouts tab

| Option | What it does | Default |
|---|---|---|
| **Input languages** (list) | The keyboard layouts you type with. The first one is the one the keyboard starts with. Notes show "Starts with the keyboard", "In use now" and the languages. Drag a layout by its grip, or use **Move up** / **Move down**, to change the order. **Remove** takes a layout out (at least one must stay). | From your Hyprland config |
| Keyboard picture | Shows what every key types. Click a layout chip above it to show that layout. Buttons: **Plain**, **⇧**, **AltGr**, **⇧ AltGr** show each level; **ISO**/**ANSI** switches the keyboard shape. Click a key to copy its character. Accent keys are marked. | The layout in use |
| **Layout variant** (dropdown) | The variants of the layout in the picture (for example QWERTY or AZERTY, phonetic, without accent keys). Picking one replaces the layout in the list. Only shown when there is more than one variant. | — |
| **Add an input language** (search) | Search all layouts by language, country or name. Click a result to try it in the picture (a "Trying: …" chip appears; click it to stop). Press **Add** to add it; it then says **Added**. **Show more** shows more results. | — |

If the system's full list of layouts cannot be read, **Add an input language** is a short dropdown instead. Picking a layout adds it at the end of the list.

#### Input methods tab

For languages typed through a converter, such as Chinese (Pinyin), Japanese (Mozc), Korean (Hangul) or Vietnamese (Unikey). The program fcitx5 does the converting.

| Option | What it does | Default |
|---|---|---|
| **fcitx5** (info) | "Checking…", "Not running", "On" or "Off (typing with the keyboard layout)", and the input method in use. | — |
| **Start fcitx5** (button) | Starts fcitx5. Only shown when it is not running. | — |
| Input method list | The input methods fcitx5 uses. The first is "Used when typing starts". Drag, **Move up**, **Move down** and **Remove** work as for layouts. | From fcitx5 |
| **Add an input method** (dropdown) | The input methods fcitx5 has installed. Type to jump to one. | — |
| **Turn input method on** / **Turn input method off** (button) | Switches between the converter and plain typing. | — |
| **fcitx5 settings** (button) | Opens fcitx5's own settings window. | — |
| **Check again** (button) | Reads fcitx5's state again. | — |

#### Language & region tab

The language apps use and how they write dates, numbers and money, for every user of this computer. Changing them asks for an administrator password; apps show the change after you log out and back in.

| Option | What it does | Default |
|---|---|---|
| **System language** (dropdown) | The language of menus and messages in apps. Only the languages installed on this computer are listed. | From the system |
| **Formats** (dropdown) | How dates, times, numbers, money, measurements and paper sizes are written. They can follow another region than the language. | From the system |
| Date, Time, Numbers, Money, Measurements, First day of the week (info) | Examples of what the formats look like. | — |

#### Typing tab

| Option | What it does | Default |
|---|---|---|
| **Switch layout with** (choice) | The keys that switch between layouts: **No shortcut**, **Alt + Shift**, **Ctrl + Shift**, **Super + Space**, **Caps Lock**. | Your Hyprland setting (normally No shortcut) |
| **Remember the layout for each window** (toggle) | Each window keeps the layout you last typed in it: chat in one language, code in another. | Off |
| **Layout on the Island** (choice) | How the Island shows the layout: **Icon and code**, **Code** or **Icon**. | Icon and code |
| **Layout in use** (info) | The layout you are typing with now. | — |
| Key repeat link | "Key repeat rate and delay have moved to Accessibility". Click it to go there. | — |
| **Try your keyboard** (text) | Type here to test the layout, the repeat speed and accent keys. Nothing is saved. | Empty |
| **Num Lock at start** (toggle) | Turns Num Lock on when the keyboard starts. | Your Hyprland setting (normally off) |
| **Caps Lock key** (choice) | What Caps Lock does: **Caps Lock**, **Escape**, **Swap with Escape**, **Ctrl**, **Backspace** or **Nothing**. | Your Hyprland setting (normally Caps Lock) |
| **Alt and Super keys** (choice) | **As printed**, **Swap Alt and Super** (for a Mac keyboard) or **Super acts as Ctrl**. | Your Hyprland setting (normally As printed) |
| **Ctrl keys** (choice) | **As printed**, **Swap Ctrl and Caps Lock** or **Swap left Alt and left Ctrl**. | Your Hyprland setting (normally As printed) |
| **Compose key** (choice) | A key that builds special characters: **Off**, **Right Alt**, **Menu key** or **Right Ctrl**. Examples are shown below it. | Your Hyprland setting (normally Off) |
| **Special characters** (picker) | Every hard-to-type character. Search (for example "euro", "e acute", "arrow", "degree") and click one to copy it, then paste it with Ctrl + V. | — |
| **Spell checking** (info) | The spelling dictionaries installed, or "No dictionaries installed". A note names languages of your layouts that have no dictionary. | — |
| **Reset typing options** (button) | Puts Switch layout with, Num Lock, Caps Lock, Alt and Super, Ctrl keys and Compose key back to your Hyprland settings. | — |

The **Remap keys** options (Caps Lock, Alt and Super, Ctrl) work in every app and with every layout. At the bottom you see the two lines to add to `hyprland.lua` to keep layouts and typing options when DynoShell is not running.

#### Test & practice tab

![Settings, Keyboard page, Test & practice tab](images/settings-keyboard-practice-dark.png)

| Option | What it does | Default |
|---|---|---|
| **Press any key** (key tester) | Click the picture ("Click here, then press keys") and press keys. Each key lights while held and keeps an outline once it works. A counter shows how many keys you have tested. | — |
| **How fast do you type?** (typing test) | Pick **30 seconds** or **60 seconds**. Click the box and type the English words; the clock starts with the first letter. At the end you see words per minute, accuracy and words right. **Restart** starts again. | 30 seconds |
| Results chart | Your last 20 results. Point at a bar to see that test. **Clear** removes them. | — |

#### Shortcuts tab

| Option | What it does | Default |
|---|---|---|
| **All shortcuts at a glance** (cheat sheet) | Every shortcut in one place, DynoShell's own and the ones in your Hyprland config. Click the sheet and hold a modifier key, or tap a modifier chip, to see only the shortcuts that use it. | — |
| **Use suggested** (button) | Sets the suggested shortcuts: Spotlight SUPER+space, Control Centre SUPER+C, System dashboard SUPER+D, Emoji and clipboard SUPER+period. It skips keys your Hyprland config already uses. | — |
| **Clear all** (button) | Removes every shortcut in this list. Those for windows stay. Asks first: **Clear all shortcuts** does it, **Keep** cancels. | — |
| Which terminal | What the **Open a terminal** shortcut starts. **Automatic** takes the first one you have. | Automatic |
| Open an app with a shortcut | Press **Add an app**, pick it, then press the keys. | None |
| Media and brightness keys | The volume, microphone, brightness, play, next and previous keys do what is printed on them. They also work on the lock screen. The brightness keys move every screen by 5 %, external monitors too. | Off; on when DynoShell is your Hyprland config |
| **Try again** (button) | Sends all shortcuts to Hyprland again. Only shown when Hyprland did not take a change. | — |
| Shortcut rows | One row per action: Spotlight, Control Centre, System dashboard, Calendar, Weather, Power menu, Emoji and clipboard, Notification centre, Close popups, Settings, Do Not Disturb, Caffeine, Screenshot, Screen recording, Dark mode, Find my cursor, Zoom the screen, Lock screen, Open a terminal. Click the field and press the keys, or type a shortcut (for example `SUPER+SHIFT+space`) and press Enter. **Clear** removes that one shortcut. | Not set |
| **Use it anyway** / **Cancel** (buttons) | Shown in the row of the shortcut when the keys are already used by another action or your Hyprland config. | — |

A shortcut needs SUPER, CTRL or ALT. While a field listens, Hyprland's own shortcuts are paused, so keys like SUPER+Q reach the field. Escape cancels.

#### How to

**Add an input language**
1. Open Settings and click **Keyboard** under Devices.
2. On the **Layouts** tab, type a language or country in the search box under **Add an input language** (for example "german").
3. Click a result to see it in the keyboard picture.
4. Press **Add**. You see "Layout added."
5. To switch between layouts while typing, go to the **Typing** tab and pick a **Switch layout with** shortcut, for example **Alt + Shift**.

**Change which layout starts first**
1. In **Input languages**, drag your layout to the top, or press **Move up** until it is first.

**Type Chinese, Japanese, Korean or Vietnamese**
1. Install fcitx5 and an engine (for example `fcitx5-chinese-addons`, `fcitx5-mozc`, `fcitx5-hangul` or `fcitx5-unikey`) with your package manager.
2. Click the **Input methods** tab and press **Start fcitx5**.
3. Pick your input method in **Add an input method**.
4. Use **Turn input method on** to start converting.
5. To start fcitx5 with Hyprland every time, add `fcitx5 -d` to your autostart.

**Change the system language**
1. Click the **Language & region** tab.
2. Pick a language in **System language**.
3. Type your administrator password when asked.
4. Log out and back in.

**Make Caps Lock act as Escape**
1. Click the **Typing** tab.
2. Under **Caps Lock key**, pick **Escape**.

**Type é, ñ, € and other characters**
1. On the **Typing** tab, set **Compose key** to **Right Alt**.
2. Press Right Alt, let go, then type the two keys shown in the examples.
3. Or search in **Special characters**, click a character, and paste it with Ctrl + V.

**Set a shortcut for Control Centre**
1. Click the **Shortcuts** tab.
2. Click the field in the **Control Centre** row.
3. Press the keys you want, for example SUPER+C.
4. If the keys are already used, read the question and press **Use it anyway** or **Cancel**.

#### If something goes wrong

| Message | What to do |
|---|---|
| "Layout already added" | That layout is in the list already. |
| "At least one layout is needed" | You cannot remove the last layout. Add another first. |
| "Unable to change the keyboard layouts." | Check you run Hyprland 0.55+ with a Lua config. |
| "No layout matches "…". Try the language in English (for example "Japanese") or a country." | Search in English, or by country. |
| "To use input methods, install fcitx5 and the engines you need…" | Install fcitx5 and an engine, then press **Start fcitx5**. |
| "fcitx5 is not running." / "fcitx5 did not answer." | Press **Start fcitx5**, then **Check again**. |
| "Waiting for the administrator password…" | Type your password in the window that opens. |
| "Changing the system language needs an administrator password, and no password window could be shown. Start a polkit agent (for example hyprpolkitagent) and try again." | Start a polkit agent, then try again. |
| "That language is not installed on this computer." | Install (generate) the language first with your system's tools. |
| "The system language service (systemd-localed) is not available." | Your system lacks `systemd-localed`; use your system's own tools. |
| "Saved. Log out and back in to see apps in the new language." | Log out and back in. |
| "Hyprland did not accept the change" / "Hyprland did not answer in time." | Check Hyprland 0.55+ with a Lua config. |
| "Use modifiers and a key, e.g. SUPER+SHIFT+space." | Type the shortcut with `+` between keys. |
| "Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters." | Add SUPER, CTRL or ALT. |
| "*keys* is already used by *action*. Move it to …?" / "*keys* is used by your Hyprland config… Use it for … anyway?" | Press **Use it anyway** to take the keys, or **Cancel**. |
| "Hyprland's own shortcuts could not be paused…" | Type the shortcut in the field and press Enter. |
| "Suggested shortcuts applied, except …" | Those keys are used elsewhere. Set them by hand. |
| Spell checking note: "…None is installed for *language*…" | Install the hunspell dictionary (for example `hunspell-de` for German). |

---

### Settings > Mouse & Touchpad

Use this page to set the pointer speed, scrolling, buttons, touchpad tapping, touchpad gestures and the cursor theme. The last tab is a test area. Only what you change here is sent to Hyprland; everything else stays as your `hyprland.lua` says.

![Settings, Mouse & Touchpad page, Mouse tab](images/settings-pointer-mouse-dark.png)

Most tabs have a moving picture at the top. Press its round **Play** button to see a setting in action. A status line under each tab says "Saved." or "Applied." after a change.

#### Mouse tab

| Option | What it does | Default |
|---|---|---|
| **Mouse speed** (slider) | Left is slower, right is faster. −1.0 to 1.0, steps of 0.1. Zero is Hyprland's normal speed. | Your Hyprland setting (normally 0) |
| **Mouse acceleration** (choice) | **Adaptive** goes further when you move fast. **Flat (none)** moves the same for every speed (good for games). | Your Hyprland setting (normally Adaptive) |
| **Focus follows mouse** (choice) | **Click to focus**, **Follow the mouse** (the window under the pointer gets the keys) or **Scroll only** (it scrolls; a click gives it the keys). | Your Hyprland setting (normally Follow the mouse) |
| **Mouse scroll speed** (slider) | How far one turn of the wheel scrolls. 0.1x to 5.0x, steps of 0.1. | Your Hyprland setting (normally 1.0x) |
| **Natural scrolling (mouse)** (toggle) | Content follows the wheel, like on a phone. | Your Hyprland setting (normally off) |
| **Left-handed mouse** (toggle) | Swaps the left and right buttons. | Your Hyprland setting (normally off) |
| **Each mouse** (list) | One row per connected mouse. **Own settings for this device** (toggle) gives it its own **Speed** (−1.0 to 1.0), **Acceleration** (Adaptive / Flat (none)), **Scroll speed** (0.1x to 5.0x), **Natural scrolling** and **Left-handed**. Off: it uses the settings above. | Off |
| **Reset mouse options** (button) | Puts every option on this tab back to your Hyprland settings. | — |

#### Touchpad tab

| Option | What it does | Default |
|---|---|---|
| **Tap to click** (toggle) | Tap the touchpad instead of pressing it. | Your Hyprland setting (normally on) |
| **Tap and drag** (toggle) | Tap, then touch again and slide to drag. | Your Hyprland setting (normally on) |
| **Drag lock** (choice) | Keeps dragging after the finger is lifted: **Off**, **For a moment**, **Until the next tap**. | Your Hyprland setting (normally Off) |
| **Two- and three-finger taps** (choice) | **Two = right, three = middle** or **Two = middle, three = right**. | Your Hyprland setting (normally Two = right) |
| **Natural scrolling (touchpad)** (toggle) | Content follows your fingers, like on a phone. | Your Hyprland setting (normally off) |
| **Ignore touchpad while typing** (toggle) | Stops the cursor from jumping when a palm brushes the touchpad. | Your Hyprland setting (normally on) |
| **More touchpad options** (fold-out) | Click to open. Holds the next four options. | Closed |
| **Touchpad scroll speed** (slider) | 0.1x to 5.0x, steps of 0.1. | Your Hyprland setting (normally 1.0x) |
| **Click by number of fingers** (toggle) | Two fingers right-click and three fingers middle-click, instead of pressing in the corners. | Your Hyprland setting (normally off) |
| **Three-finger drag** (choice) | Drag windows and text by sliding fingers, without pressing: **Off**, **Three fingers**, **Four fingers**. | Your Hyprland setting (normally Off) |
| **Middle button emulation** (toggle) | Press the left and right buttons together to middle-click. | Your Hyprland setting (normally off) |
| **Each touchpad** (list) | Same as **Each mouse**, for touchpads. | Off |
| **Reset touchpad options** (button) | Puts every option on this tab back to your Hyprland settings. | — |

#### Gestures tab

![Settings, Mouse & Touchpad page, Gestures tab](images/settings-pointer-gestures-dark.png)

Every gesture is off until you choose one. If your `hyprland.lua` already has gestures (`hl.gesture`), turn those off first: two gestures on the same fingers and direction cannot both work.

| Option | What it does | Default |
|---|---|---|
| **Fingers for gestures** (choice) | **Three fingers** or **Four fingers**. Two fingers stay free for scrolling. | Three fingers |
| **Swipe left or right** (choice) | **Nothing** or **Switch workspace**. | Nothing |
| **Swipe up** (choice) | **Nothing**, **Open Control Centre**, **Open Spotlight**, **Open the dashboard**, **Open notifications**, **Show the scratchpad**, **Fullscreen window**, **Float window**. | Nothing |
| **Swipe down** (choice) | The same choices as Swipe up. | Nothing |
| **Pinch** (choice) | **Nothing**, **Zoom the screen** (magnifies around the cursor; pinch back to return), **Fullscreen window**, **Float window**. | Nothing |
| **Swipe distance** (slider) | How far the fingers travel for a whole workspace. 100 to 1000 px, steps of 25. Shorter is quicker. | Your Hyprland setting (normally 300 px) |
| **Swipe needed to switch** (slider) | Let go before this part of the way and the workspace snaps back. 10% to 90%, steps of 5. | Your Hyprland setting (normally 50%) |
| **Flick speed** (slider) | A flick faster than this always switches, however short. 0 to 200, steps of 5. Lower switches more easily. | Your Hyprland setting (normally 30) |
| **Invert swipe direction** (toggle) | On (Hyprland's normal): the workspaces follow your fingers. | Your Hyprland setting (normally on) |
| **New workspace at the end** (toggle) | Swiping past the last workspace makes a new one. | Your Hyprland setting (normally on) |
| **Swipe past several workspaces** (toggle) | A long swipe keeps going instead of stopping at the next one. | Your Hyprland setting (normally off) |
| **Turn off all gestures** (button) | Turns every gesture off and puts the fine-tuning back to your Hyprland settings. | — |

#### Cursor tab

![Settings, Mouse & Touchpad page, Cursor tab](images/settings-pointer-cursor-dark.png)

| Option | What it does | Default |
|---|---|---|
| **Theme** (grid) | The cursor themes installed on this computer. A click uses one at once. The **Session default** card goes back to the theme from your login. Each card says if it is Hyprcursor, XCursor or both. | Session default |
| Cursor link | "Cursor size, hiding and Find my cursor have moved to Accessibility". Click it to go there. | — |
| **Reset cursor theme** (button) | Goes back to the session default theme. | — |

#### Test tab

![Settings, Mouse & Touchpad page, Test tab](images/settings-pointer-test-dark.png)

| Option | What it does | Default |
|---|---|---|
| Test box ("Move, click and scroll here") | Buttons light up on the mouse picture with a count for **Left**, **Middle**, **Right**, **Back** and **Forward**. Click twice to see if it counts as a **Double-click** (the limit in ms is shown). Turn the wheel or slide two fingers to fill the scroll meter. | — |
| **Clear the test** (button) | Empties the counts. | — |

#### How to

**Change touchpad gestures**
1. Open Settings and click **Mouse & Touchpad** under Devices.
2. Click the **Gestures** tab.
3. Choose **Three fingers** or **Four fingers** under **Fingers for gestures**.
4. Set **Swipe left or right** to **Switch workspace**.
5. Set **Swipe up** to, for example, **Open Control Centre**.
6. Try it on the touchpad. Press **Play** on the picture to see the gesture.

**Turn on tap to click**
1. Click the **Touchpad** tab.
2. Turn on **Tap to click**.

**Make the mouse slower or faster**
1. On the **Mouse** tab, drag **Mouse speed** left (slower) or right (faster).

**Give a gaming mouse no acceleration**
1. On the **Mouse** tab, under **Each mouse**, find your mouse.
2. Turn on **Own settings for this device**.
3. Set **Acceleration** to **Flat (none)**.

**Use the mouse with your left hand**
1. On the **Mouse** tab, turn on **Left-handed mouse**.

**Change the cursor look**
1. Click the **Cursor** tab.
2. Click a theme card.

**Check that a mouse button works**
1. Click the **Test** tab.
2. Click each button in the box and watch its count.

#### If something goes wrong

| Message | What to do |
|---|---|
| "Mouse and touchpad options are not available in this window." | Close Settings and open it again. |
| "No separate mouse is connected. Plug one in, then open this tab again." | Plug in the mouse, click another tab, then come back. |
| "No touchpad was recognised. Hyprland lists it under its own name; a mouse with an unusual name may appear under Mouse instead." | Look for it under **Each mouse** on the Mouse tab. |
| "Hyprland did not accept the change" / "Hyprland did not answer in time." | Check you run Hyprland 0.55+ with a Lua config. |
| A gesture does not work | Turn off any gestures in your own `hyprland.lua` (`hl.gesture`) that use the same fingers and direction. |
| "No cursor themes were found in your icon folders." | Install a cursor theme with your package manager. |
| "Two single clicks (too slow for a double-click)" in the test | Click faster. The limit is shown in the box. |

To keep these options when DynoShell is not running, add `pcall(dofile, "<config folder>/input-options.lua")` to `hyprland.lua`. The Touchpad tab shows the exact line.

---

### Settings > Power

Use this page to see your battery, choose the power mode, get battery notices, and decide what happens when you leave the computer alone.

![Settings, Power page](images/settings-power-dark.png)

#### Battery tab

| Option | What it does | Default |
|---|---|---|
| **Battery status** (card) | The charge in percent, large, with a battery picture, whether it is charging, and the time left. | — |
| **Status** (info) | Charging, On battery, Fully charged, Plugged in or Battery empty. | From the system |
| **Time** (info) | Time until full or empty. | From the system |
| **Battery health** (info) | The battery's health in percent, or "Unavailable". | From the system |
| **Energy** (info) | The energy stored now and the most it can hold, in Wh (for example "41.2 / 52.0 Wh"). | From the system |
| **Power flow** (info) | How fast power goes in or out, or "Power rate unavailable". | From the system |
| **Other devices** (list) | Mice, keyboards, headphones and other things whose battery the system can read, with percent and ", charging". | — |

#### Power mode tab

| Option | What it does | Default |
|---|---|---|
| **Power mode** (choice) | **Power saver**, **Balanced** and, when your computer offers it, **Performance**. | From the system |
| **Power saver on battery** (toggle) | Turns on Power saver when the charger is unplugged, and the previous mode back when it is plugged in. | Off |
| **Power saver below** (dropdown) | On battery, turns on Power saver when the charge falls this low: **Never**, **10%**, **15%**, **20%**, **25%**, **30%**, **40%**, **50%**. | Never |

Picking another mode by hand always wins until the charger is plugged in again. The automatic rules need a battery.

#### Notices tab

| Option | What it does | Default |
|---|---|---|
| **Low battery notice** (toggle) | A notification when the battery runs low, and another one at 5%. | Off |
| **Notify at** (slider) | The level for the low battery notice. 5% to 50%, steps of 5. Greyed out while the notice is off. | 15% |
| **Fully charged notice** (toggle) | A notification when the battery is full, so the charger can be unplugged. | Off |
| **Send a test notice** (button) | Shows a test notification now. | — |

#### When idle tab

A line at the top sums up what will happen, for example "When you leave the computer alone: lock after 5 minutes, then screens off after 10 minutes." or "Nothing happens when you leave the computer alone."

| Option | What it does | Default |
|---|---|---|
| **Lock the screen** (dropdown) | **Never**, or **After** 1, 2, 3, 5, 10, 15, 20, 30 or 45 minutes, 1 hour, 1 h 30 min or 2 hours. | Never |
| **Turn the screens off** (dropdown) | The same choices. Any key or mouse movement turns them on again. | Never |
| **Go to sleep** (dropdown) | The same choices. | Never |
| **Sleep only on battery** (toggle) | While the charger is plugged in (or on a desktop computer), the computer stays awake. Greyed out while Go to sleep is Never. | On |
| Lock before sleep link | "Lock before sleep has moved to Lock Screen". Click it to go there. | — |

Video players and games that keep the screen awake are respected. While Keep awake is on in the Control Centre, nothing here happens.

#### How to

**Save battery automatically**
1. Open Settings and click **Power** under Devices.
2. Click the **Power mode** tab.
3. Turn on **Power saver on battery**, or pick a level in **Power saver below** (for example **20%**).

**Get a warning before the battery runs out**
1. Click the **Notices** tab.
2. Turn on **Low battery notice**.
3. Drag **Notify at** to the level you want.
4. Press **Send a test notice** to check notifications work.

**Lock the screen when you walk away**
1. Click the **When idle** tab.
2. In **Lock the screen**, pick for example **After 5 minutes**.
3. In **Turn the screens off**, pick a longer time, for example **After 10 minutes**.

#### If something goes wrong

| Message | What to do |
|---|---|
| "No battery found. This is normal on a desktop computer." | Nothing to do on a desktop. On a laptop, check that UPower is running. |
| "No other device reports a battery right now." | Connect the device; not every device reports its battery. |
| "The power mode is not available. It needs the power-profiles-daemon service." | Install and start `power-profiles-daemon`. |
| "These rules need a battery." | The automatic power saver works only on laptops. |
| "Power saver is on because of these rules." | This is information, not an error. |
| "No battery found, so no notice will come." | Battery notices work only with a battery. |
| "notify-send is not installed, so battery notices cannot be shown. It comes with libnotify." | Install the `libnotify` package. |
| "The battery notice could not be shown: …" | Check that a notification service is running. |
| "hypridle is also running" – "It has its own idle actions. Use either these or hypridle's, or the screen may lock or sleep twice." | Set these options to **Never**, or stop hypridle. |
| "Hyprland did not turn the screens off: …" | Check that Hyprland is running and answering. |

## Settings: General and Computer

This part covers the **General** group (Date & Time, Ringtones, Accessibility), the **This computer** group (Hyprland,
Updates, Backup & Reset, About), and the shortcut editor on **Settings > Keyboard > Shortcuts**.

### Settings > Date & Time

How the clocks look, the calendar, the computer's time zone and time, and clocks for other places.

![Settings > Date & Time, World clocks tab](images/settings-datetime-dark.png)

#### Clock tab

At the top, **Clock preview** shows the Island's clock and date exactly as they will look.

| Option | What it does | Default |
|---|---|---|
| Time format | 24-hour or 12-hour. 12-hour adds AM or PM. Every clock follows: the Island, the lock screen and the calendar. | 24-hour |
| Clock separator | The mark between hours and minutes: a dot (`12.15`) or a colon (`12:15`). | Dot (`.`) |
| Show seconds | Shows seconds on the Island's clock only. The clock then changes every second, which costs a little more work. | Off |

#### Date & calendar tab

| Option | What it does | Default |
|---|---|---|
| Date on the Island | The date shown next to the clock when the Island is at rest. Nine styles: `Sun, 20 Dec`, `Sun 20`, `20 Dec`, `Dec 20`, `Sunday`, `Sunday, 20 December`, `20/12/2026`, `12/20/2026`, `2026-12-20`. | `Sun, 20 Dec` |
| Week starts on | Monday or Sunday, for the calendar. | Monday |
| Week numbers | A column of week numbers in the calendar. | Off |
| World clocks in the calendar | Shows the first four world clocks under the calendar. Add world clocks in the World clocks tab first. | On |

#### System time tab

This tab changes the computer's own clock, through the system tool `timedatectl`.

| Option | What it does | Default |
|---|---|---|
| Time zone | Shows the time zone in use, as a city and its full name (for example `Jakarta · Asia/Jakarta`). Read only. | Your system's zone |
| Time sync | Shows whether the clock is kept right by a time server: `Off`, `Waiting for a time server` or `In step with a time server`. Read only. | — |
| Set the time automatically | Asks a time server on the internet for the time. Changing it asks for the administrator password. | Your system's setting |
| Change the time zone | A search field: type a city, then click **Use** next to it. The zone in use says **In use**. | — |
| Date to set | Only while automatic time is off. Type the date as year, month, day: `2026-12-20`. | Today |
| Time to set | Only while automatic time is off. Type the time in 24-hour form: `14:05`. | Now |
| Set the date and time | Button. Sets the date and time typed above. | — |
| Hardware clock | Only shown when the computer's hardware clock keeps local time. It warns: "Keeps local time; clocks can be an hour off after summer time changes". | — |

#### World clocks tab

The time in other places. They show here and, the first four, under the calendar. You can have up to 6.

| Option | What it does | Default |
|---|---|---|
| (one row per world clock) | The city and its time. Under it: the difference from your time (for example `+9 h`), the day (for example `Today`) and the UTC offset. **Move up** moves it one place up. **Remove** deletes it. | No world clocks |
| Add a world clock | A search field: type a city, then click **Add**. A city you already have says **Added**. | — |

#### How to

**Switch to a 12-hour clock**
1. Open **Settings > Date & Time**.
2. On the **Clock** tab, under **Time format**, click the 12-hour choice.

**Show the full date on the Island**
1. Open the **Date & calendar** tab.
2. Open **Date on the Island** and pick `Sunday, 20 December`.

**Change your time zone**
1. Open the **System time** tab.
2. Click the **Change the time zone** field and type a big city near you, in English.
3. Click **Use** next to the right city.
4. Type your administrator password when the system asks.

**Set the time by hand**
1. Open the **System time** tab.
2. Turn **Set the time automatically** off. Type your password when asked.
3. Type the date in **Date to set** (`YYYY-MM-DD`) and the time in **Time to set** (`HH:MM`).
4. Click **Set the date and time**.

**Add a world clock**
1. Open the **World clocks** tab.
2. Type a city in **Add a world clock**, for example `Tokyo`.
3. Click **Add**. Use **Move up** to put it among the first four, which show in the calendar.

#### If something goes wrong

| Message | What it means and what to do |
|---|---|
| The system time is not available in this window. | The time service is not running in this window. Restart DynoShell. |
| The system time cannot be read | `timedatectl` gave an error. The detail under it says why. |
| timedatectl is not available (systemd-timedated is needed). | Your system has no `timedatectl`. Time zone and time cannot be changed here. |
| No time sync service is installed (systemd-timesyncd, chrony or ntpd). | **Set the time automatically** is greyed out. Install one of these programs. |
| Waiting for the administrator password… | The system is asking for your password in its own window. |
| The change was not allowed: the administrator password was not given. | You cancelled the password window, or your account may not make this change. Try again. |
| No answer from the password window or the time service. | Nothing answered in time. Try again. |
| Turn off Set the time automatically first. | You cannot set the time by hand while automatic time is on. |
| That time zone is not installed. | Pick another city in the same zone. |
| Use a real date as YYYY-MM-DD. / Use a time as HH:MM. | The date or time you typed is not valid. |
| Time zone set to … If the clock still shows the old time, restart DynoShell. | The zone changed. A running program can keep the old offset; restart DynoShell. |
| Reading the list of time zones… | Wait a moment; the list of cities is loading. |
| No time zone matches "…". Try a big city nearby, in English. | Type a larger city, in English. |

### Settings > Ringtones

DynoShell's own sounds: 30 sound packs, 24 long ringtones and 60 single alert sounds, all made for it, plus which
events make a sound, tones for single apps, alarms, and when it keeps quiet. Every sound is DynoShell's own,
synthesised in stereo with a little room echo. The sounds play with `pw-play` (PipeWire) or else `paplay`; if neither
is installed the page says which package to install. Every time you choose a tone it plays once so you can hear it.

The lists on the Sounds, Ringtones and Alerts tabs work the same way, as on a phone: a click on a row chooses it (a
tick shows the choice) and plays it; the round button on the left only plays it, and turns into a square you can
click to stop. Leaving the tab stops a long preview.

![Settings > Ringtones, Sounds tab](images/settings-ringtones-dark.png)

#### Sounds tab

| Option | What it does | Default |
|---|---|---|
| Sounds | DynoShell's own sounds on or off. Off: nothing plays, alarms included (an alarm still shows on the Island). | On |
| Ringtone volume | The loudness of these sounds, on top of the system volume. Alarms start at a fifth of it and grow. | 70% |
| Sound pack | 30 packs in seven families: **Classic** (Glass, Wood, Bubbles, Bells, Kalimba, Aurora), **Mallets**, **Keys**, **Chimes**, **Strings**, **Airy** and **Digital**. Each has all 17 sounds. | Glass |
| Hear a sound | Plays any of the pack's 17 sounds. | — |

#### Ringtones tab

![Settings > Ringtones, Ringtones tab](images/settings-ringtones-list-dark.png)

24 long ringtones, about 25 seconds each, that start softly. Alarms and the timer repeat them until you answer; a
reminder plays its ringtone once, and it stops as soon as you answer or close the reminder. They are grouped by mood:
**Gentle**, **Bright**, **Playful**, **Dreamy**, **Groove** and **Bold**. Type in the search field to find one by
name, mood or sound (for example "harp" or "bells").

| Option | What it does | Default |
|---|---|---|
| Ringtone for | Which event the list chooses for: **Alarms**, **Timer** or **Reminders**. Only these may use a long ringtone; everything else uses short sounds. | Alarms |

Alarms and the timer ring **First Light** until you choose another. Reminders play the pack's short reminder sound
until you choose a ringtone for them. An alarm can still have a tone of its own (Alarms tab).

#### Alerts tab

![Settings > Ringtones, Alerts tab](images/settings-ringtones-alerts-dark.png)

60 single alert sounds in six groups: **Chimes**, **Mallets**, **Keys**, **Plucks**, **Soft** and **Digital**.

| Option | What it does | Default |
|---|---|---|
| Alert sound for | The event the list chooses for, such as **New notification**, **Screen locked** or **Charger plugged in**. Pick a sound below to give it to that event. | New notification |

#### Events tab

Each event has a list: **Off**, the default (**Pack sound**, or for alarms and the timer **Default (First Light)**),
the 24 ringtones (alarms, timer and reminders only), the same sound from another pack, another sound of the chosen
pack, the alert sound chosen on the Alerts tab, or **A file of your own** (OGG, Opus, WAV, FLAC or MP3; type its full
path in **Your sound file** at the bottom of the tab and press Enter).

| Group | Events |
|---|---|
| Alarms, timers and reminders | Reminder, Alarm, Timer done. These ring through Do Not Disturb, quiet hours and full screen. |
| Notifications | New notification (only for apps that are not muted in **Settings > Notifications**). |
| System | Charger plugged in, Charger unplugged, Battery low, Volume changed (off by default), Screenshot taken, Screen locked, Screen unlocked, Wrong password, Device connected, Device removed (USB), Update ready. |

| Option | What it does | Default |
|---|---|---|
| Taps in the interface | A soft tap when a popup opens or closes, at half the volume. | Off |
| Tones for apps | Give one app its own notification tone: type its name in **App name** as it shows on its notifications, then pick **App tone**. Each app's row has **Play** and **Remove**. | None |

#### Alarms tab

Each alarm shows its time, name, days, when it rings next, and **Turn on/off** and **Remove**.

To add one: type **Alarm time** (24-hour, for example `07:00`), click the days it repeats (none: once, then it turns
itself off), give it an **Alarm label** and an **Alarm tone** if you like, and press **Add alarm**.

| Option | What it does | Default |
|---|---|---|
| Grow louder over | The alarm starts soft and grows to the full ringtone volume in this time. 0: full at once. | 30 s |
| Snooze for | How long **Snooze** waits. | 9 min |
| Stop ringing after | An alarm or timer that nobody answers stops ringing after this. | 10 min |

**Snooze** on a ringing alarm shows on its row here, with **End snooze**. Changing, turning off or removing an alarm
ends its snooze too.

Alarms also ring on the lock screen. An alarm whose time passed while the computer slept or was off rings when it is
back, but only if it is at most ten minutes late; an older one is skipped, so you are not woken hours late. A one-off
alarm that was skipped turns itself off; it does not ring a day later.

#### Quiet tab

Alarms, timers and reminders always ring.

| Option | What it does | Default |
|---|---|---|
| Quiet in Do Not Disturb | While Do Not Disturb is on, other sounds stay quiet. | On |
| Quiet while an app is full screen | Games and films stay undisturbed. | On |
| Quiet hours | Every day between **Quiet from** and **Quiet until** (it may cross midnight). | Off, 22:00 to 07:00 |

### Settings > Accessibility

Everything that makes DynoShell easier to see, hear and use, in one place: zoom, text, colour filters, night light,
visual alerts, key repeat and reduced motion.

![Settings > Accessibility, Vision tab](images/settings-accessibility-dark.png)

Each tab starts with a picture that acts out your change. Click its round play button to see it again.

#### Vision tab

| Option | What it does | Default |
|---|---|---|
| **Zoom** | The screen is magnified around the cursor. | |
| Screen zoom | How much the screen is magnified, from 1× to 5× in steps of 0.25. 1 is no zoom. Changes at once. | 1× (no zoom) |
| Shortcut zoom level | How far the **Zoom the screen** shortcut zooms in, from 1.5× to 5×. Pressed again, the shortcut zooms back out. | 2× |
| Keep the cursor centred | The zoomed picture moves with the cursor, instead of only when the cursor reaches the edges. | Off |
| "Zoom the screen gets a shortcut in Keyboard" | Link to **Settings > Keyboard > Shortcuts**, where you choose the zoom key. | — |
| **Text** | Larger and bold text apply to the Settings window and the Island's clock. | |
| Larger text | Text size in the Settings window, from 100 % to 130 % in steps of 5. | 100 % |
| Bold text | Thin text becomes a little heavier. | Off |
| Text contrast | **Standard** or **High**. High makes text, secondary text and outlines stronger. | Standard |
| Interface font | The font of the Island, its popups and the Settings window. Lists every installed font. Type a few letters to jump in the list. A sample line shows the font. | System default |
| **Cursor** | | |
| Cursor size | From 12 px to 96 px. 24 is the usual size; larger is easier to see. Changes at once. | 24 px (or your session's size) |
| Hide the cursor while typing | The cursor hides when you type and comes back as soon as the mouse moves. | Off |
| Hide when not moved | Seconds without movement (0 to 20) before the cursor hides. 0 never hides it. | 0 s |
| Find my cursor now | Button. Makes the cursor big for a moment so you can find it. | — |
| "The cursor theme is chosen in Mouse & Touchpad" | Link to **Settings > Mouse & Touchpad > Cursor**. | — |

#### Colour & light tab

| Option | What it does | Default |
|---|---|---|
| **Colour filters** | Changes the colours of the whole screen. The picture shows the same colours before and after. | |
| Colour filter | **Off**, **Greyscale**, **Inverted colours**, **Red-green (protanopia)**, **Green-red (deuteranopia)** or **Blue-yellow (tritanopia)**. | Off |
| **Night light** | A warmer screen in the evening is easier on the eyes. Uses the program `hyprsunset`. | |
| Turn on night light | Turns the night light on or off. | Off |
| Night light schedule | **Always on**, or **From – to** (only between two times). Greyed out while the night light is off. | Always on |
| Night light turns on at | Start time, in 24-hour form, for example `20:00`. Only for **From – to**. | 20:00 |
| Night light turns off at | End time, for example `07:00`. If this is earlier than the start, the night light stays on past midnight. | 07:00 |
| Warmth | From 1500 K to 6500 K. Lower is warmer (more orange). 6500 K is no change. | 4000 K |

#### Hearing tab

| Option | What it does | Default |
|---|---|---|
| **See sounds** | | |
| Flash the Island for notifications | The Island's edge blinks twice when a notification arrives, so you do not miss it without sound. | Off |
| **Speakers** | Shown only when there is a sound output. | |
| Balance | Left or right, from −100 to 100. 0 plays both sides equally. Shown only for a real stereo output. | 0 |
| "Volume and the output device are set in Sound" | Link to **Settings > Sound**. | — |

#### Typing tab

| Option | What it does | Default |
|---|---|---|
| **Key repeat** | A longer delay keeps a slow press from typing a letter twice. | |
| Repeat rate | How many characters per second appear while a key is held, from 1 to 100. | 25 /s |
| Repeat delay | How long a key is held before it starts repeating, from 100 ms to 1000 ms. | 600 ms |
| "How long popups wait before closing is set in Island & Popups" | Link to the **Close delay** option on **Settings > Island & Popups > Popups**. | — |
| "Mouse speed and tap to click are set in Mouse & Touchpad" | Link to **Settings > Mouse & Touchpad**. | — |

#### Motion tab

| Option | What it does | Default |
|---|---|---|
| Reduced motion | Less animated movement: things fade instead of sliding. | Off |
| "Animation speed and style are set in Appearance" | Link to **Settings > Appearance > Motion**. | — |

#### How to

**Zoom in on the screen**
1. Open **Settings > Accessibility**, **Vision** tab.
2. Drag **Screen zoom** to the right, for example to 2×.
3. Drag it back to 1 to stop zooming.

**Zoom with a key**
1. On the **Vision** tab, set **Shortcut zoom level** (for example 2×).
2. Click "Zoom the screen gets a shortcut in Keyboard".
3. Click the field next to **Zoom the screen** and press the keys you want, for example Super+Z.
4. Press the shortcut to zoom in. Press it again to zoom out.

**Make text bigger and easier to read**
1. On the **Vision** tab, drag **Larger text** to 115 % or 130 %.
2. Turn on **Bold text**.
3. Set **Text contrast** to **High**.

**Use a colour filter for colour blindness**
1. Open the **Colour & light** tab.
2. Open **Colour filter** and pick the filter for your kind of colour blindness.
3. Pick **Off** to go back to normal colours.

**Use the night light only in the evening**
1. Open the **Colour & light** tab and turn on **Turn on night light**.
2. Under **Night light schedule**, choose **From – to**.
3. Type the start time (for example `20:00`) and end time (for example `07:00`). Press Enter after each.
4. Drag **Warmth** until the colour feels comfortable.

**Stop a key from typing twice**
1. Open the **Typing** tab.
2. Drag **Repeat delay** to the right (a longer wait).

#### If something goes wrong

The line at the bottom of the Vision, Colour & light and Typing tabs shows the result of your last change: `Saved.` or
`Applied.` in the accent colour, or an error in red.

| Message | What it means and what to do |
|---|---|
| … The choice is saved. It needs Hyprland 0.55+ with a Lua config. Press the button again once Hyprland answers. | Hyprland did not take the change. Check that you use Hyprland 0.55 or newer with `hyprland.lua`. |
| … The cursor theme may not be installed for Hyprland. The choice is saved. | The cursor change failed. Pick an installed cursor theme in **Mouse & Touchpad > Cursor**. |
| hyprsunset is not installed. Install it to use the night light. | Install the `hyprsunset` program, then turn the night light on again. |
| hyprsunset stopped … | The night light program ended. The rest of the line gives its last error. |
| hyprsunset did not accept the change … | `hyprsunset` refused the new warmth. |
| Use HH:MM, e.g. 20:00. / Use HH:MM, e.g. 07:00. | The time you typed is not valid. Use hours and minutes, like `20:00`. |
| A section is missing (Zoom, Cursor, Colour filters, Key repeat) | These need DynoShell's connection to Hyprland. They are hidden when it is not available. |

Zoom, cursor, colour filter and key repeat are Hyprland options. DynoShell sends them to the running Hyprland and
writes them to `~/.config/dynoshell/input-options.lua`. To keep them when DynoShell is not running, add this line to
`hyprland.lua` (`pcall` keeps a missing file from breaking your config):

```lua
pcall(dofile, "/home/yourname/.config/dynoshell/input-options.lua")
```

(Settings > Mouse & Touchpad shows the line with your own folder.)

### Settings > Hyprland

DynoShell can be the config that Hyprland loads. Screens, keyboard, shortcuts, windows, login apps and environment
variables are then all set here in Settings, and you write no config file. DynoShell does not do this by itself: the
installer asks on a first install, and after an update nothing changes until you press the button on this page.

![The Hyprland page in dark mode, Config tab, before DynoShell is the config](images/settings-hyprland-dark.png)

#### Config tab

| On this page | What it does |
|---|---|
| **Use DynoShell's config** | Puts DynoShell's `hyprland.lua` in place of yours. Yours is kept, but not loaded. |
| **Hyprland loads** | Shown when DynoShell is the config. |
| **Copied** | What came over from the config you had. |
| **From before** | Where the config you had is kept. |
| "Not copied, because it is worked out by code or not connected" | Lines DynoShell could not read as a plain value. Set them here, or write them into `custom.lua`. |
| **Go back to the config from before** | Puts your old config back, at any time. |
| **custom.lua** > **Open** | A file for your own lines. It is loaded last, so it wins, and DynoShell never writes to it. A key you bind there does only that: DynoShell's shortcut on the same key is left out. |
| **Use DynoShell's again** / **Leave it** | Shown when another program (for example a set of dotfiles) has replaced `hyprland.lua`. Nothing is changed until you choose. |

What is copied, and what starts fresh:

| Copied from your config | Starts fresh |
|---|---|
| Your screens: resolution, place, scale, rotation | Shortcuts: the suggested ones and those below |
| Keyboard layouts and typing options | The look of windows: gaps, borders, blur, animations |
| Environment variables | Window rules and layer rules |
| The list of login apps, all **switched off** | Everything else |

The shortcuts you have right after the switch:

| Keys | What they do |
|---|---|
| SUPER+Return | A terminal |
| SUPER+space, SUPER+C, SUPER+D, SUPER+period | Spotlight, Control Centre, dashboard, emoji and clipboard |
| SUPER+L, Print | Lock the screen, take a screenshot |
| Volume, brightness and media keys | What is printed on them |
| SUPER+Q, SUPER+arrows, SUPER+1 … 9 and others | Windows and workspaces: the suggested list on **Settings > Windows > Shortcuts** |

A shortcut you had already set in DynoShell stays as it is.

#### Startup apps tab

| Option | What it does | Default |
|---|---|---|
| Administrator password window | Starts the program that shows the password window when an app needs it. The page says when none is installed. | On |
| Apps | What starts once when you log in. Those from your old config are in the list, switched off, so an old bar or wallpaper does not get in DynoShell's way. | Empty |
| **Add an app** | Pick an installed app, or type a command. | — |

DynoShell itself always starts. A change counts from your next login.

#### Environment tab

Variables that apps and drivers read when they start. **Add a variable** asks for a name and a value; `$NAME` in a
value stands for another variable, for example `$HOME/bin:$PATH`. With an NVIDIA card a card offers the variables that
Hyprland asks for. A change counts from your next login.

#### How to

**Make DynoShell your Hyprland config**
1. Open **Settings > Hyprland** and press **Use DynoShell's config**.
2. The screen changes, and DynoShell asks **Keep this?** Try SUPER+Return for a terminal and click around.
3. Press **Keep it**. If you do nothing, your old config is back after 20 seconds. If the question does not appear at
   all, wait: it is back within a minute.

If you still use the old `hyprland.conf`, Hyprland cannot change over while it runs: log out and in again.

**Go back to your own config**
1. Open **Settings > Hyprland**, press **Go back to the config from before**, then **Yes, go back**.

**Go back when you see no screen at all**
1. Press Ctrl+Alt+F3 and sign in with your name and password.
2. Run:
   ```sh
   sh ~/.config/quickshell/dynoshell/scripts/hyprland-config.sh back
   ```
3. Press Ctrl+Alt+F1 (or F2) to return, or restart the computer.

**Use a line from your old config**
1. Copy the line from the file shown at **From before**.
2. Press **Open** next to `custom.lua`, paste it there and save. Hyprland reads it at once.

#### If something goes wrong

| Message | What to do |
|---|---|
| "This computer took too long, so your config from before is already back. Try it again." | The computer was too busy to show the question in time. Close a few apps and try again. |
| "Nobody answered, so your config from before is back." | The question was not answered within 20 seconds. Nothing is lost; try again. |
| "Hyprland did not load DynoShell's config, so yours is back." | Try again, or look for a mistake in `custom.lua`. |
| "Hyprland does not answer right now. Try it again in a moment." | The computer is very busy. Wait a little and press the button again. |
| "Hyprland was started with its own config file" | You start Hyprland with `--config` or `HYPRLAND_CONFIG`. Remove that first. |
| "It starts after your next login" | Hyprland runs a `hyprland.conf` now. Log out and in again. |
| A red bar from Hyprland that names a DynoShell file | That part is skipped and the rest is loaded. The usual cause is a line in `custom.lua`. |

---

### Settings > Updates

The version you have, the newest version on offer, what is new in it, one button to install it, and a way back.
Nothing is installed until you click.

![Settings > Updates](images/manual-settings-updates-dark.png)

This page has no tabs.

**On Windows** there is no update channel, the update is fetched before you are told, and **At next login** is called **At next start**. DynoShell
closes for about half a minute and comes back as the new version. One earlier version is kept to go back to.

#### On this page

| Option | What it does | Default |
|---|---|---|
| Picture | Shows the installed version making way for the new one. | — |
| Status line | One line that says where things stand, for example "DynoShell is up to date." or "DynoShell 1.0.1 is ready to install." | — |
| Update now | Installs the ready update and restarts DynoShell. Shown only when an update is ready. | — |
| At next login | Installs the ready update the next time you log in. | — |
| Not at next login | Shown after **At next login**: the update stays ready and waits for you. | — |
| Check now | Looks for a new version now. Shows "Checking…" while it works. | — |
| **This computer** | | |
| Installed version | The version you run, with its build code in brackets when known. | — |
| Last checked | When DynoShell last looked for updates, for example "5 minutes ago" or "never". | — |
| Self-test of the new version | The result of the new version's self-test. Shown only when an update is on offer. | — |
| **What's new in …** | A list of the changes in the version on offer. | — |
| **How to update** | | |
| Update channel | **Stable releases**: finished releases only, each checked against its published SHA-256. **Follow main**: every change as soon as it is on GitHub; newer, and sometimes rough. | Stable releases |
| Check once a day | Checks a few seconds after you log in, and not on a metered connection. Nothing is installed without you. | On |
| **Earlier versions** | Up to three versions you used before, each with "Used until …". **Go back** returns to that version. Shown only when there are earlier versions. | — |
| Reminders | When an update is ready: a card on the lock screen (its button installs the update after you unlock) and a dot on the Settings button. | — |
| Note at the bottom | Updates come only from the project's GitHub repository. Your settings are backed up before each one. If the new version does not start within 30 seconds, the one before comes back by itself. | — |

#### How to

**Install an update**
1. Open **Settings > Updates**.
2. Click **Check now**. Wait until the status line says an update "is ready to install".
3. Read the **What's new** list.
4. Click **Update now** to install and restart DynoShell now, or **At next login** to wait.

**Go back to the version you had before**
1. Open **Settings > Updates**.
2. Under **Earlier versions**, find the version you want.
3. Click **Go back**. Your settings are not changed.

**Follow the newest changes**
1. Under **Update channel**, choose **Follow main**. This needs the program `git`.
2. Click **Check now**.

**Update from a terminal**
```sh
dynoshell-update              # check, download and self-test; installs nothing
dynoshell-update --apply      # install what is ready and restart DynoShell
dynoshell-update --status     # what is installed and what is ready
dynoshell-update --rollback   # go back to the version before
```

#### If something goes wrong

| Message | What it means and what to do |
|---|---|
| The updater is not running. | The update service is not available in this window. |
| Update status is not known yet. | Wait a moment, or click **Check now**. |
| The daily check waits while your connection is metered. | The daily check skips metered connections. Click **Check now** to check anyway. |
| Waiting to restart: The screen is locked; DynoShell restarts after you unlock. | The update is installed. DynoShell restarts after you unlock. Click **Cancel** to stop waiting. |
| Waiting to restart: A full-screen app is open; DynoShell restarts when it leaves full screen. | Leave full screen, or click **Cancel**. |
| The last update step did not work | A red box. The text under it gives the reason, for example one of the messages below. |
| The updater did not answer: … | `dynoshell-update` did not run. Check that `python3` is installed. |
| Could not reach GitHub (…). Check your connection. | No internet, or GitHub cannot be reached. |
| Another update is running; try again in a moment. | Wait and try again. |
| Following the main branch needs git; install git or use stable releases. | Install `git`, or choose **Stable releases**. |
| The installed version is not part of the main branch; install from your own clone, or switch to stable releases. | Your copy was installed from somewhere else. |
| Release … has no checked archive yet (the archive and its SHA-256 file); it will be offered once it has. | The release is not ready yet. Try again later. |
| The download does not match its published SHA-256; refused. Nothing was changed. | The download was damaged or changed. Nothing was installed. |
| The new version failed its self-test (…) | The new version did not pass its checks, so it was not installed. |
| The self-test took too long; nothing was installed. | Try again later. |
| Version … did not start last time, so it is not offered again. A newer one will be. | That version failed before. Wait for a newer one. |
| DynoShell … did not start within 30 seconds, so the previous version was put back. | The update did not start, so your old version came back by itself. Your settings are untouched. |
| There is no earlier version to go back to. | You have no earlier version saved yet. |

### Settings > Backup & Reset

Profiles, export and import, and reset to defaults. The page id is `config`.

![Settings > Backup & Reset](images/manual-settings-config-dark.png)

This page has no tabs. The line at the top says where your settings are stored:
`~/.config/dynoshell/settings.json`, saved automatically. Under it, a line shows the result of your last action.

#### On this page

| Option | What it does | Default |
|---|---|---|
| Picture | Shows a settings file going from this computer to a backup. | — |
| **Profiles** | A profile stores how DynoShell looks and moves: appearance, wallpaper, layout, motion, sounds and popup sizes. | |
| (one row per profile) | The profile's name. **Apply** loads it. **Delete** asks once more: **Delete profile** removes it, **Keep** cancels. | No profiles yet. |
| Save current settings as | Type a name for a new profile, 1 to 32 characters, for example `Work`. | Empty |
| Save profile | Button. Saves the current settings under that name. Enter does the same. It says **Replace profile** when there is one with this name. | — |
| **Backup** | | |
| Export | Writes your settings to `~/.config/dynoshell/export.json`. Saved profiles are not included. | — |
| Import | Reads `~/.config/dynoshell/import.json` and uses the settings in it. Your saved profiles are kept. | — |
| Reset to defaults | Asks once more: "Reset every setting to its default? Your shortcuts, screens, startup apps, environment, app rules, window styles, curves, world clocks and wallpaper choice go too. Saved profiles and alarms are kept. Export first if you may want the current settings back." **Reset everything** does it; **Cancel** stops. | — |

**What a profile leaves out.** The weather location, muted apps and the OS logo are not in a profile. Shortcuts,
Hyprland input options, display settings, per-display wallpapers, the lock screen switches and the idle and power
options are not in a profile either, nor are the clipboard, the update channel, clocks and alarms, quiet hours, the
night light and the battery notices. So applying a "look" profile never turns your lock screen off.

#### How to

**Save your look as a profile**
1. Set up the look you like.
2. Open **Settings > Backup & Reset**.
3. Type a name in **Save current settings as**, for example `Evening`.
4. Click **Save profile**.

**Switch to a profile**
1. Find the profile under **Profiles**.
2. Click **Apply**.

**Copy your settings to another computer**
1. Click **Export**. The message says `Exported to …/export.json.`
2. Copy `export.json` to the other computer.
3. On the other computer, put it in `~/.config/dynoshell/` and rename it `import.json`.
4. Open **Settings > Backup & Reset** there and click **Import**.

**Start again from the defaults**
1. Click **Export** first, if you may want your settings back.
2. Click **Reset to defaults**, then **Reset everything**.

#### If something goes wrong

| Message | What it means and what to do |
|---|---|
| No import.json found in … | Put a file named `import.json` in the folder named in the message. |
| The file is not valid JSON. | `import.json` is damaged or not a settings file. |
| Unexpected file content. / This is not a DynoShell settings file. | The file is not a DynoShell export. |
| The file was written by a newer DynoShell (schema …). | Update DynoShell first, then import. |
| Imported … changed setting(s); … that this version does not know or take were left out or corrected. | The import worked. Settings of another version were left out, and values out of range were set to safe ones. |
| Could not write …/export.json: … | The export file could not be written. Check that the folder is writable. |
| Use 1 to 32 characters for the profile name. | Pick a shorter name. |
| There is no room for another profile. Delete one first. | Delete a profile you do not need. |
| No such profile. / This profile was saved by a newer DynoShell. | The profile is missing or too new for this version. |
| Not done: the settings file is left untouched, so changes cannot be saved. Fix or remove the file first. | Your `settings.json` could not be read (see [Troubleshooting](#troubleshooting-and-faq)). |
| Corrected … invalid setting(s) in the settings file. | Some values in `settings.json` were wrong and were fixed at start. |
| Settings reset to defaults (… changed). | The reset worked. |

### Settings > About

This computer's details, the DynoShell version, the optional programs found, and where settings are stored.

![Settings > About](images/manual-settings-about-dark.png)

#### This computer tab

These rows are read once when you open the tab. They are for reading only.

| Option | What it does | Default |
|---|---|---|
| Picture | A computer with the Island and its meters. | — |
| Device name | The computer's name on the network. | — |
| Operating system | Your Linux distribution. | — |
| Kernel | The Linux kernel version. | — |
| Session | The desktop session and its type. | — |
| Processor | The processor and its number of threads. | — |
| Graphics | The graphics card. | — |
| Memory | Memory in use and in total. | — |
| Storage | Disk space in use and in total. | — |
| Uptime | How long the computer has been on. | — |
| Refresh | Button. Reads the details again. Shows "Reading..." while it works. | — |

#### DynoShell tab

| Option | What it does | Default |
|---|---|---|
| Picture | The Island growing and settling back, with "Version …". | — |
| Version | "DynoShell" and the version number. | — |
| Description | "A modular Quickshell desktop shell for Hyprland …" | — |
| Who makes DynoShell | The developer, **falaaaaaaafel**, with an **Open profile** button (their GitHub page), and **DynoShell on GitHub** with an **Open project** button. Only the project's own GitHub pages open; nothing else is linked. | — |
| Badges | The project's seven badges, as on its front page: CI (GitHub Actions), License (GPL v3+), Version, Status (stable), Hyprland 0.55+ (Lua config), Quickshell 0.3.x and Qt 6.12. They are drawn by DynoShell, so they show without internet. Click CI, License or Version to open that page on GitHub. | — |
| What's new | The headlines of this version, one line each, and **All releases** with an **Open releases** button for every version's notes. | — |
| Settings file | "Preferences are stored in ~/.config/dynoshell/settings.json." | — |
| Optional tools | "All optional tools were found.", or "Optional tools not found:" and a list. Each line names a program and the feature that needs it. | — |

The optional programs and what each one is for:

| Program | Feature |
|---|---|
| hyprctl | Keyboard layouts |
| hyprlock | Lock (while DynoShell's lock screen is off) |
| hyprshutdown | Log out |
| systemctl | Shut down, restart and sleep |
| getent | Full name on the lock screen |
| systemd-inhibit | Caffeine |
| dbus-monitor | Live notification updates |
| wl-paste | Clipboard history |
| wl-copy | Clipboard and screenshot copy |
| cliphist | Clipboard history |
| grim | Screenshot |
| wf-recorder | Screen recording |
| pactl | Recording microphone |
| wpctl | Volume slider |
| brightnessctl | Brightness slider and keys (built-in panel) |
| ddcutil | Brightness slider and keys (external monitors) |
| lspci | GPU name in Dashboard |
| localsend | LocalSend |
| python3 | Updates |
| git | Updates from the main branch |

#### How to

**Find out which programs are missing**
1. Open **Settings > About**, **DynoShell** tab.
2. Read the list under "Optional tools not found:".
3. Install the programs for the features you want, using your distribution's package manager.
4. Restart DynoShell. (The list is made once, when DynoShell starts.)

You can get the same report in a terminal with `scripts/check-dependencies.sh`. It installs nothing.

**Tell someone about your computer**
1. Open the **This computer** tab.
2. Click **Refresh** and copy the details you need.

#### If something goes wrong

| Message | What it means and what to do |
|---|---|
| System information is not available in this window. | The service that reads it is not running. Restart DynoShell. |
| Unable to retrieve system information. | Reading the details failed. Click **Refresh**. |

### Settings > Keyboard > Shortcuts (the shortcut editor)

Here you give a keyboard shortcut to each DynoShell action, for example Super+Space for Spotlight. The editor is the
**Shortcuts** tab of **Settings > Keyboard** (press Ctrl+6 on that page, or search for `shortcut`). The lock key can
also be set on **Settings > Lock Screen > Lock shortcut**.

![Settings > Keyboard, Shortcuts tab](images/manual-settings-keyboard-shortcuts-dark.png)

#### Shortcuts tab

From top to bottom:

| Option | What it does | Default |
|---|---|---|
| **All shortcuts at a glance** | A sheet of every shortcut: DynoShell's own (accent colour, marked "DynoShell") and the ones in your Hyprland config (grey, marked "Hyprland"). | — |
| Super, Shift, Ctrl, Alt chips | Tap a chip, or click the sheet and hold the key, to see only the shortcuts that use it. | None picked |
| Explanation | How shortcuts are applied, and the line to add to `hyprland.lua`. | — |
| Status line | The result of your last change, or a question. | — |
| Use it anyway / Cancel | Shown when the keys are already taken. **Use it anyway** takes them; **Cancel** keeps things as they were. | — |
| Use suggested | Gives the suggested shortcut to each action that has one (see the table below). Shortcuts you set for other actions stay. | — |
| Clear all | Removes every DynoShell shortcut. Asks first; **Keep** cancels. | — |
| Try again | Shown only when Hyprland did not take a change. Binds everything again. | — |
| (one row per action) | The action's name, a field with its shortcut, and **Clear**. An empty field says "Not set". | Not set |

The actions, in screen order, and their suggested keys:

| Action | Suggested by **Use suggested** |
|---|---|
| Spotlight | SUPER+space |
| Control Centre | SUPER+C |
| System dashboard | SUPER+D |
| Calendar | — |
| Weather | — |
| Power menu | — |
| Emoji and clipboard | SUPER+period |
| Notification centre | — |
| Close popups | — |
| Settings | — |
| Do Not Disturb | — |
| Caffeine | — |
| Screenshot | — |
| Screen recording | — |
| Dark mode | — |
| Find my cursor | — |
| Zoom the screen | — |
| Lock screen | — (not suggested, so it cannot clash with a SUPER+L your `hyprland.lua` already gives to another locker) |
| Open a terminal | — |

**Rules for a shortcut**
- It needs **SUPER, CTRL or ALT**. A shortcut with only SHIFT would block typing capital letters.
- While a field listens, Hyprland's own shortcuts are paused. So keys like SUPER+Q or SUPER+L reach the field
  instead of closing a window or locking the screen. **Escape** cancels.
- You can also type a shortcut, for example `SUPER+SHIFT+space`, and press **Enter**.
- If another action or your own Hyprland config already uses the keys, DynoShell asks before it takes them.

#### How to

**Set a shortcut**
1. Open **Settings > Keyboard**, **Shortcuts** tab.
2. Click the field next to the action, for example **Spotlight**. It says "Press keys…".
3. Press the keys together, for example Super and Space.
4. The field shows the new shortcut. It works at once.

**Use the suggested shortcuts**
1. Click **Use suggested**.
2. Read the status line. It says which suggestions were skipped because their keys were already used.

**Remove a shortcut**
- Click **Clear** on its row. To remove all of them, click **Clear all**.

**Keep your shortcuts after Hyprland restarts**
1. Shortcuts are written to `~/.config/dynoshell/keybinds.lua`.
2. If you let the installer write `autostart.lua`, it already loads this file.
3. Otherwise add this line to `~/.config/hypr/hyprland.lua`:
   ```lua
   pcall(dofile, "/home/yourname/.config/dynoshell/keybinds.lua")
   ```
   (The page shows the line with your own folder. `pcall` keeps a missing file from breaking the config.)

**See every shortcut that uses Super**
1. Tap the **Super** chip above the sheet, or click the sheet and hold the Super key.
2. The summary says, for example, "12 of 30 shortcuts use Super."

#### If something goes wrong

| Message | What it means and what to do |
|---|---|
| Press the new shortcut, or Escape to cancel. / Hyprland shortcuts are paused. Press the new shortcut, or Escape to cancel. | The field is listening. |
| Hyprland's own shortcuts could not be paused, so keys that Hyprland uses do not reach this field. Type such a shortcut instead and press Enter. | Type the shortcut as text, for example `SUPER+L`, and press Enter. |
| Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters. | Use SUPER, CTRL or ALT in the shortcut. |
| Use modifiers and a key, e.g. SUPER+SHIFT+space. | The typed text is not a valid shortcut. |
| … is already used by …. Move it to …? … will then have no shortcut. | Click **Use it anyway** to move the keys, or **Cancel**. |
| … is used by your Hyprland config (…). Use it for … anyway? Your Hyprland shortcut stops working while DynoShell uses these keys. | Click **Use it anyway** or **Cancel**. A Hyprland reload brings your own shortcut back once DynoShell no longer uses the keys. |
| … is used by your custom.lua (…). Use it for … anyway? Take the line out of custom.lua too, or it wins again at the next login. | Click **Use it anyway**, then remove the line from `custom.lua` (**Settings > Hyprland**, **Open**). |
| … moved from …. / … now belongs to DynoShell. | The keys were taken as you asked. |
| Hyprland did not accept the shortcut (…). It needs Hyprland 0.55+ with a Lua config. The shortcut is saved; fix the problem and press Try again. | Check your Hyprland version and that you use `hyprland.lua`, then click **Try again**. |
| Hyprland did not answer within … seconds. The shortcut is saved; press Try again. | Click **Try again**. |
| Shortcuts applied. / All shortcuts removed. / Suggested shortcuts applied. | All went well. |
| No shortcuts known yet. | The sheet is empty: no shortcut is set and none was read from Hyprland. |
| Shortcuts are not available in this window. | The shortcut service is not running. Restart DynoShell. |

---

## Command line and shortcuts

### Control DynoShell from a terminal

DynoShell can be controlled with `qs ipc call` commands. **Always name DynoShell** in the command: a bare
`qs ipc call ...` talks to a different (default) setup.

- Installed copy: `qs -c dynoshell ipc call ...`
- Running from a downloaded folder: `qs -p /path/to/dynoshell ipc call ...`

#### Every command

| Command | What it does |
|---|---|
| `qs -c dynoshell ipc call island toggle dashboard` | Opens or closes the System Dashboard. |
| `qs -c dynoshell ipc call island toggle spotlight` | Opens or closes Spotlight. |
| `qs -c dynoshell ipc call island toggle calendar` | Opens or closes the Calendar. |
| `qs -c dynoshell ipc call island toggle weather` | Opens or closes the Weather popup. |
| `qs -c dynoshell ipc call island toggle power` | Opens or closes the Power popup. |
| `qs -c dynoshell ipc call island toggle input` | Opens or closes the Input popup (keyboard, clipboard, emoji). |
| `qs -c dynoshell ipc call island toggle control-centre` | Opens or closes the Control Centre. |
| `qs -c dynoshell ipc call island toggle notifications` | Opens or closes the notification centre. |
| `qs -c dynoshell ipc call island close` | Closes any open popup and the pill bar. |
| `qs -c dynoshell ipc call island settings` | Opens the Settings window. |
| `qs -c dynoshell ipc call toggles dnd` | Turns Do Not Disturb on or off. |
| `qs -c dynoshell ipc call toggles caffeine` | Turns Caffeine on or off. |
| `qs -c dynoshell ipc call toggles screenshot` | Takes a screenshot. |
| `qs -c dynoshell ipc call toggles recording` | Starts (after a 3-second countdown) or stops a screen recording. |
| `qs -c dynoshell ipc call toggles darkmode` | Switches between dark and light. |
| `qs -c dynoshell ipc call brightness up` (`down`) | Every screen 5 % brighter (darker), external monitors too. |
| `qs -c dynoshell ipc call brightness set 60` | Every screen to 60 %. |
| `qs -c dynoshell ipc call pointer find` | "Find my cursor": the cursor grows for a moment. |
| `qs -c dynoshell ipc call pointer zoom` | Zooms the screen in around the cursor, or back out. |
| `qs -c dynoshell ipc call hyprland use` | Makes DynoShell the Hyprland config and asks **Keep this?** |
| `qs -c dynoshell ipc call hyprland back` | Puts the Hyprland config from before back. |
| `qs -c dynoshell ipc call lock lock` | Locks the screen (runs `hyprlock` while the DynoShell lock screen is off). |
| `qs -c dynoshell ipc call lock isLocked` | Answers `true` or `false`: is the DynoShell lock screen active? |

Popup names are not case-sensitive. An unknown name does nothing and writes a warning to DynoShell's log that lists
the valid names.

There is no unlock command, on purpose.

### Keyboard shortcuts

#### Shortcuts for actions (you choose them)

DynoShell does **not** bind any key by itself until you ask. You give each action a shortcut in **Settings >
Keyboard**, tab **Shortcuts**. DynoShell then:

1. binds it in the running Hyprland at once (and again after a Hyprland reload), and
2. saves it in `~/.config/dynoshell/keybinds.lua`.

These are the actions and the suggested shortcuts:

| Action | Suggested shortcut |
|---|---|
| Spotlight | SUPER+space |
| Control Centre | SUPER+C |
| System dashboard | SUPER+D |
| Calendar | none |
| Weather | none |
| Power menu | none |
| Emoji and clipboard | SUPER+period |
| Notification centre | none |
| Close popups | none |
| Settings | none |
| Do Not Disturb | none |
| Caffeine | none |
| Screenshot | none |
| Screen recording | none |
| Dark mode | none |
| Find my cursor | none |
| Zoom the screen | none |
| Lock screen | none (Settings > Lock Screen shows SUPER+L as an example) |
| Open a terminal | none |

When DynoShell is your Hyprland config, four more are set at the start: SUPER+Return for a terminal, SUPER+L for the
lock screen, Print for a screenshot, and the volume, brightness and media keys. See
[Settings > Hyprland](#settings--hyprland).

![The Shortcuts tab in Settings > Keyboard](images/manual-settings-keyboard-shortcuts-dark.png)

#### How to set a shortcut

1. Open **Settings > Keyboard** and the **Shortcuts** tab.
2. Click the field next to an action. It says **Press keys…**. While it listens, Hyprland's own shortcuts are paused,
   so keys like SUPER+Q reach the field.
3. Press the keys, for example SUPER and C together.
4. Or type a shortcut such as `SUPER+SHIFT+space` and press **Enter**.
5. Press **Escape** to cancel.

Rules:

- A shortcut needs **SUPER**, **CTRL** or **ALT**. SHIFT alone is not allowed (it would block capital letters).
- If another DynoShell action already uses the keys, DynoShell asks whether to move them; that action then has no
  shortcut.
- If your own Hyprland config uses the keys, DynoShell asks before it takes them. Click **Use it anyway** or
  **Cancel**. Taking them turns your Hyprland shortcut off while DynoShell uses them.

Other buttons on the tab:

- **Use suggested**: sets the suggested shortcut (table above) for every action that has one. Other shortcuts stay.
  A suggestion whose keys are already taken is skipped.
- **Clear** (on a row): removes that shortcut. A row without one says **Not set**.
- **Clear all**: removes all shortcuts.
- **Try again**: binds everything once more after an error.

#### Keep shortcuts after a restart

If the installer wrote `autostart.lua` and it is loaded from `hyprland.lua`, your shortcuts load by themselves.
Otherwise add this line to `~/.config/hypr/hyprland.lua`:

```lua
pcall(dofile, "/home/YOUR-NAME/.config/dynoshell/keybinds.lua")
```

Replace `/home/YOUR-NAME` with your home folder. `pcall` keeps a missing file from breaking your config.

#### If a shortcut does not work

- **"Use modifiers and a key, e.g. SUPER+SHIFT+space."** The text is not a valid shortcut.
- **"Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters."**
- **"… is already used by …"** Another action has these keys.
- **"Hyprland did not accept the shortcut (…). It needs Hyprland 0.55+ with a Lua config. The shortcut is saved; fix
  the problem and press Try again."**
- **"Hyprland did not answer within N seconds. The shortcut is saved; press Try again."**
- **"Hyprland's own shortcuts could not be paused, so keys that Hyprland uses do not reach this field. Type such a
  shortcut instead and press Enter."**

If DynoShell stops while a field is listening, Hyprland leaves the pause by itself after 30 seconds.

#### Fixed keys inside DynoShell

These always work and cannot be changed:

| Where | Key | What it does |
|---|---|---|
| Any popup | **Escape** | Closes the popup. In the Calendar's reminder form it closes only the form. |
| Spotlight | **Down** / **Up** | Selects the next or previous result. |
| Spotlight | **Enter** | Opens the selected (or first) app, or runs a `>` command. |
| Reminder form | **Enter** | Saves the reminder. |
| Reminder form, time field | **Up** / **Down** | Changes the time by 5 minutes. |
| Settings | **Escape** | Closes Settings. |
| Settings | **Ctrl+F** | Searches the settings. |
| Settings | **Ctrl+Page Down**, **Ctrl+Tab** | Next page. |
| Settings | **Ctrl+Page Up**, **Ctrl+Shift+Tab** | Previous page. |
| Settings | **Ctrl+1** … **Ctrl+9** | Opens the first … ninth tab of the page. |
| Settings | **Ctrl+Shift+Page Down**, **Ctrl+Shift+Page Up** | Next, previous tab of the page. |
| Lock screen | **Enter** | Checks the password. |
| Lock screen | **Escape** | Clears the password field, or closes a Sleep / Restart / Shut Down question. |

#### Mouse buttons on the Island

| Where | Button | What it does |
|---|---|---|
| Resting Island (not the logo) | Left | Opens the pill bar. |
| Logo on the resting Island | Left | Opens the System Dashboard. |
| Keyboard button in the pill bar | Right or middle | Switches to the next keyboard layout. |
| Tray icon | Left / middle / right | Open the app / second action / its menu. |
| Tray pill (with more than 3 icons) | Left | Shows all icons or only 3. |
| Notification pill | Left / right | Opens the notification centre / clears all notifications. |
| Waveform pill | Left | Opens the Control Centre. |
| Screen Recording tile | Right | Opens the recording options. |

## Files and folders

DynoShell keeps your settings apart from the program. An update or reinstall never touches your settings.

`~` means your home folder, for example `/home/yourname`. If you set `XDG_CONFIG_HOME`, `XDG_STATE_HOME` or
`XDG_DATA_HOME`, those folders are used instead of `~/.config`, `~/.local/state` and `~/.local/share`.

### Your settings: `~/.config/dynoshell/`

| File | What is in it |
|---|---|
| `settings.json` | All your preferences, and your saved profiles. Saved automatically. |
| `settings.json.bak` | A copy of `settings.json`, taken before DynoShell migrates or repairs it, or when the file could not be read. |
| `export.json` | Written by **Export** on Settings > Backup & Reset. |
| `import.json` | You put this here to **Import** settings. |
| `reminders.json` | Your Calendar reminders. |
| `keybinds.lua` | Your shortcuts, for Hyprland (Settings > Keyboard > Shortcuts). |
| `input.lua` | Your keyboard layouts, for Hyprland. |
| `input-options.lua` | Hyprland input options: mouse, touchpad, cursor, zoom, key repeat, colour filter, windows. |
| `monitors.lua` | Your display settings, for Hyprland. |
| `hyprland.lua` | DynoShell's Hyprland config, when it is in use (Settings > Hyprland). It loads the other files. |
| `startup.lua`, `environment.lua` | Your login apps and environment variables, for Hyprland. |
| `custom.lua` | Your own Hyprland lines. DynoShell never writes to it. |
| `autostart.lua` | Written by the installer only if you agree. Starts DynoShell with Hyprland and loads `keybinds.lua`. |

### The program: `~/.config/quickshell/dynoshell/`

The installer copies DynoShell here. `qs -c dynoshell` runs this copy, not the folder you downloaded. The file
`VERSION` in it holds the version number.

### Backups and update state: `~/.local/state/dynoshell/`

| Folder or file | What is in it |
|---|---|
| `backups/dynoshell-<date>-…` | Earlier installs, moved here by the installer and the updater. Nothing is deleted. |
| `backups/dynoshell-uninstalled-<date>-…` | The install moved away by `scripts/uninstall.sh`. |
| `backups/settings-<date>-…` | A copy of your settings folder, taken before each update. |
| `backups/hyprland-<date>-…` | The Hyprland config you had before DynoShell's took its place. |
| `backups/hyprland.lua.<date>-…` | A copy of `hyprland.lua`, taken before the installer added a line to it. |
| `update/state.json`, `update/history.json` | What the updater checked, what is ready, and the earlier versions for **Go back**. |

### The updater's copy of the source: `~/.local/share/dynoshell/`

Settings > Updates keeps its own private copy of the source here (`source.git`, and `staged` for a version that is
ready). Your own downloaded copy is never touched. The command `dynoshell-update` is a link in `~/.local/bin/`.

### Other places

| Place | What is there |
|---|---|
| `~/.config/mako/config` | Mako's settings. DynoShell can add two sections to it. Before that, a copy is saved as `config.dynoshell-bak.<date>`. |
| `~/.config/hypr/hyprland.lua` | Your Hyprland settings. DynoShell adds a line or takes its place only if you agree, and keeps a backup. |
| Your cache folder (normally `~/.cache`) | Clipboard history. The program `cliphist` stores it there, **not encrypted**. `cliphist wipe` deletes it. |
| `$XDG_RUNTIME_DIR/dynoshell-lock-state` | Remembers that the screen is locked, so a restarted DynoShell locks again. |
| `$XDG_RUNTIME_DIR/dynoshell-mic-test.wav` | A short recording made by the microphone test in Settings > Sound. |
| `~/.face` | Your picture on the lock screen, if the file exists. |

### Logs

DynoShell does not write its own log file. To see its messages, start it in a terminal:

```sh
qs kill -c dynoshell
qs -c dynoshell --no-duplicate
```

The messages appear in the terminal. You can also read recent messages of a running DynoShell with
`qs log -c dynoshell`.

### Reporting a problem

One command collects what is needed to find a bug: versions, screens, sound devices, the settings you changed and
DynoShell's messages. It opens and closes each popup once, takes less than a minute and writes one text file,
`dynoshell-report.txt`, in your home folder:

```sh
bash ~/.config/quickshell/dynoshell/scripts/bug-report.sh
```

It only reads and sends nothing: look at the file, then attach it to your report. Passwords, clipboard, notifications,
window titles and the contents of your files are never in it. Your name, computer, networks, Bluetooth devices, place,
addresses and serial numbers are replaced by words such as `<network>`. `--quiet` leaves the popups closed.

---

## Troubleshooting and FAQ

### Starting, updating and going back

**How do I update DynoShell?**
Open **Settings > Updates**, click **Check now**, then **Update now**. Or, in a terminal, run `dynoshell-update` and
then `dynoshell-update --apply`.

**I ran `git pull`, but nothing changed.**
`qs -c dynoshell` runs the installed copy in `~/.config/quickshell/dynoshell`, not your downloaded folder. After
`git pull`, install again and restart DynoShell:

```sh
cd dynoshell
git pull
scripts/install.sh --yes
qs kill -c dynoshell; hyprctl eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

Your settings are kept, and the previous install is backed up. `--yes` only skips the questions. It never adds the
optional extras (autostart, Mako, `hyprland.lua`) unless you ask for them.

**An update went wrong. How do I go back?**
Open **Settings > Updates** and click **Go back** next to an earlier version. Or run
`dynoshell-update --rollback` in a terminal. The last 3 versions are kept. If a new version does not start within
30 seconds, the previous one comes back by itself, and a notice says why. Your settings are not changed.

**How do I remove DynoShell?**
Run `scripts/uninstall.sh`. It moves the program to a backup and deletes nothing. It leaves your settings, the Mako
sections, the line in `hyprland.lua` (remove it, or Hyprland reports an error for the missing file) and your
clipboard history. It prints the list at the end.

**How do I get my old Hyprland config back?**
Open **Settings > Hyprland** and press **Go back to the config from before**. Without a screen: press Ctrl+Alt+F3, sign
in, and run `sh ~/.config/quickshell/dynoshell/scripts/hyprland-config.sh back`.

**DynoShell does not start with Hyprland.**
Run the installer again with `scripts/install.sh --autostart`, or add these lines to `hyprland.lua`:

```lua
hl.on("hyprland.start", function () hl.exec_cmd("qs -c dynoshell --no-duplicate") end)
```

Check the exact names against the Hyprland wiki for your version; they changed during the 0.5x series.

**Which systems does DynoShell work on?**
It needs Hyprland 0.55 or newer with the **Lua** config (`hyprland.lua`), Quickshell 0.3.x and Qt 6.12. If you
have an old `hyprland.conf`, DynoShell can be your Hyprland config instead (**Settings > Hyprland**). It is developed on CachyOS (Arch). Fedora, Ubuntu, Debian, openSUSE, other
compositors, GNOME, KDE and ARM64 are not tested. X11 is not supported.

**DynoShell crashes after a system upgrade.**
Quickshell is built for one exact Qt version. After Qt is upgraded, an old Quickshell may fail or crash. Install a
Quickshell package built for your Qt version.

**DynoShell crashed when I changed the display scale.**
Fixed in 1.0.0. It used to crash (Quickshell closed with "Aborted") when the scale changed, and at every start with a
scale such as 1.25 or 1.6. Update DynoShell.

**Some icons in the tray are missing.**
They come from the icon theme of your system. Choose another one in **Settings > Icons**.

**A feature does nothing at all.**
Many features need an extra program. Open **Settings > About > DynoShell** and read "Optional tools not found:", or
run `scripts/check-dependencies.sh`.

### Settings

**Settings says "The settings file could not be read".**
`settings.json` is damaged or cannot be opened. DynoShell leaves it untouched and does not save changes until it is
fixed. A copy is saved as `settings.json.bak`. Fix the file, or move it away to start with the defaults, then restart
DynoShell.

**Settings says "The settings file was written by a newer DynoShell".**
You went back to an older version after a newer one changed the file. The file is left untouched and changes are not
saved. Update DynoShell again.

**A search result opened the right page but not the option.**
Fixed in 1.0.0. On a slow computer the page did not scroll to an option in another tab. It now keeps trying for up to
3 seconds.

**I cannot see which Settings tab my mouse is over.**
Fixed in 1.0.0. The hover colour is now visible in every theme.

### The Island and popups

**The volume HUD appears at login.**
Fixed in 1.0.0. After a cold start, PipeWire answered late and its first volume reading counted as a change. Now a
reading right after the sound comes online, or after the output switches (headphones, Bluetooth), is not shown. The
HUD still shows for volume keys, sliders, mute and brightness keys.

**The volume slider says "n/a".**
`wpctl get-volume` failed, usually because PipeWire has no output device yet. DynoShell writes the reason to the log
once and tries again every 4 seconds while the Control Centre is open. See also **Settings > Sound**, which can fix a
"Dummy Output".

**The Calendar's + button closed the Calendar.**
Fixed in 1.0.0. The reminder form now opens. The same fix covers Spotlight, the Input popup and the Wi-Fi password
box.

**I could not add a reminder after 23:00.**
Fixed in 1.0.0. The form now suggests the next five minutes, or 00:00 tomorrow from 23:55.

**A tray menu's submenu opened empty.**
Fixed in 1.0.0.

**DynoShell used a lot of CPU while charging.**
Fixed in 1.0.0. The charging mark blinked with a smooth fade that redrew the Island 60 times a second. It now costs
about a sixth.

**The Island is only on one screen.**
That is a known limit. There is one Island, on the main screen. Several monitors and plugging screens in and out are
not handled yet.

**The weather does not load.**
The weather uses the free Open-Meteo service. It needs an internet connection.

### Wi-Fi, Bluetooth and sound

**Wi-Fi keeps saying "Looking for networks...". Bluetooth keeps saying "Looking for devices...".**
Fixed in 1.0.0. A scan now ends after its time limit, when you click Stop, or when the radio goes off. Update
DynoShell.

### Notifications (Mako)

**Every notification appears twice.**
Mako draws its own banner next to DynoShell's. Open **Settings > Notifications > Hide Mako's own banners** and click
**Add to Mako config**. Or append `config/mako-dynoshell.conf` to `~/.config/mako/config` yourself. Then run
`makoctl reload`.

**After DynoShell crashed, no notification banners appear at all.**
Mako still hides its banners for DynoShell. Run:

```sh
makoctl mode -r dynoshell
```

The next start of DynoShell sets things up again.

**Notifications disappear from the notification centre.**
The centre shows only what Mako still holds. When Mako expires a notification, it leaves the centre too. To keep
notifications until you dismiss them, set `default-timeout=0` in your Mako config.

**Do Not Disturb is on, but some banners still appear.**
Critical notifications still get a banner. Everything stays in the notification centre.

### Lock screen

**The screen is locked and DynoShell stopped. How do I get back in?**
The screen stays locked on purpose. A restarted DynoShell locks again at once and asks for your password. To restart it:

1. Press **Ctrl+Alt+F3** and log in.
2. Run:
   ```sh
   hyprctl --instance 0 eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
   ```
3. Go back to your desktop with **Ctrl+Alt+F1** (or the number it was on).

**The lock screen does not load.**
It needs Quickshell built with its PAM, session-lock and screencopy parts (they are on by default). If your package
lacks them, turn off **Settings > Lock Screen > Use DynoShell lock screen** and lock with `hyprlock`.

**Pressing my lock key starts two lock programs.**
Two binds on one key. Remove the key from `hyprland.lua`, or choose another key in **Settings > Lock Screen** or
**Settings > Keyboard**.

**Lock did nothing.**
If DynoShell's lock screen is off, locking uses `hyprlock`. If `hyprlock` is not installed, a dialog names the
missing program and points to Settings > Lock Screen.

### Shortcuts and the command line

**My shortcuts are gone after a restart.**
If DynoShell is your Hyprland config, they load by themselves. With a config of your own, add the line that loads `keybinds.lua` to `hyprland.lua` (see [the shortcut editor](#settings--keyboard--shortcuts-the-shortcut-editor)),
or let the installer write `autostart.lua`.

**`qs ipc call …` does nothing.**
Always name DynoShell: use `qs -c dynoshell ipc call …` for the installed copy. A bare `qs ipc call` talks to a
different config.

**A shortcut stopped my own Hyprland shortcut.**
You let DynoShell take keys that your config uses. Clear the DynoShell shortcut and reload Hyprland
(`hyprctl reload`) to get your own back.

### Clipboard and privacy

**Is my clipboard history private?**
It is stored by `cliphist` in your cache folder, **not encrypted**. Copies that a password manager marks as secret
are never stored. Turn off **Settings > Control Centre > Record clipboard history** to stop recording. Use the
**Clear** button in the Input popup to delete the history.

---

## Glossary

| Word | Meaning |
|---|---|
| **Island** | The black, rounded shape at the top of the screen. It shows the clock and grows into popups. |
| **Pill** | A small rounded shape. The idle Island is a pill; small pills beside it show workspaces, the tray and notifications. |
| **Pill module** | The wider row the Island becomes when you open it; popups open from it. |
| **Popup** | A panel that opens out of the Island, such as Spotlight, the Calendar or the Control Centre. |
| **HUD** | Short for "heads-up display": the level bar the Island shows when the volume or brightness changes. |
| **Spotlight** | The popup for finding and starting apps, doing sums and running commands. |
| **Control Centre** | The popup with Wi-Fi, Bluetooth, volume, brightness, media and quick switches. |
| **System dashboard** | The popup with your computer's meters, and the button to open Settings. |
| **Caffeine** | A switch that keeps the computer awake. |
| **Do Not Disturb** | A switch (or schedule) that holds back notification banners. |
| **Profile** | A saved set of look and layout settings you can apply in one click. |
| **Accent** | The highlight colour of switches, sliders and selections. |
| **IPC** | "Inter-process communication": how one program gives orders to another. `qs -c dynoshell ipc call …` uses it. |
| **Hyprland** | The window manager (compositor) that DynoShell runs on. It draws and arranges your windows. |
| **`hyprland.lua`** | Hyprland's settings file in the Lua language, in `~/.config/hypr/`. DynoShell needs this kind of config. |
| **`hyprctl`** | Hyprland's command-line tool. DynoShell uses it to send shortcuts and options. |
| **hyprlock** | Hyprland's own lock screen program, used when DynoShell's lock screen is off. |
| **hyprsunset** | The program that makes the screen warmer for the night light. |
| **Quickshell** | The toolkit DynoShell is built with. It gives the `qs` command. |
| **QML** | The language DynoShell's screens are written in. |
| **Qt** | The library under Quickshell. |
| **Wayland** | The modern way Linux programs show windows. DynoShell needs a Wayland session. |
| **Mako** | The program that receives notifications. DynoShell shows them in its own style. |
| **PipeWire** | The sound system. DynoShell reads and sets the volume through it (`wpctl`, `pactl`). |
| **NetworkManager** | The system service that manages Wi-Fi, cable and VPN connections. |
| **BlueZ** | The Linux Bluetooth service. |
| **UPower** | The service that reports the battery. |
| **PAM** | The system part that checks your password on the lock screen. |
| **Administrator password** | The password that lets you change system-wide things, like the time zone. |
| **NTP / time server** | A server on the internet that tells your computer the exact time. |
| **Time zone** | The region whose clock time you use, for example Europe/London. |
| **cliphist** | The program that stores your clipboard history. |
| **Metered connection** | An internet connection where you pay per amount of data, such as a phone hotspot. |
| **SHA-256** | A fingerprint of a file. DynoShell checks it to be sure a download is the real release. |
| **Stable / main** | Stable releases are finished versions. Main is the newest work, which can be rough. |
| **XDG folders** | Standard places for settings (`~/.config`), state (`~/.local/state`), data (`~/.local/share`) and cache (`~/.cache`). |
| **Terminal** | A window where you type commands. |
| **`~`** | Short for your home folder. |

---
