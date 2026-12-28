# Changelog

## dyno - 2026-12-25

Changes of this copy (github.com/lacnka/dyno) to DynoShell 1.5.0.

### Added
- **`./dyno`** runs the shell from its folder. In a text console it starts Hyprland with the config that comes along
  (`~/.local/state/dynoshell/session.lua`); nothing in `~/.config/hypr` is read by Hyprland then, or changed.
- **DynoShell receives the notifications itself.** Mako and `dbus-monitor` are not needed any more. When Mako runs
  already it is used as before.
- `qs ipc call media play`, `next` and `previous`. The media keys use it, so `playerctl` is not needed.
- With a `hyprland.conf`, `./dyno` binds the four main shortcuts, on keys that are free.
- Windows: DynoShell's lock screen, after the one of Windows, with a passcode of its own (Settings > Lock Screen).
- Windows: DynoShell updates itself (Settings > Updates), and goes back by itself when a new version does not start.
- The lock screen says when an update is ready, and installs it after you unlock if you want.
- The parts and the buttons of the Control Centre can be moved, taken out and added, with names under the buttons if you want
  (Settings > Control Centre). New buttons: Night Light, Mute, Lock and Settings.
- Windows: `DynoShell.exe` is on the Releases page, for everyone, and follows `main` by itself. It has its own numbers, from 1.0: [every version](docs/RELEASES.md).

### Changed
- App and tray icons come from the icon theme of the system; `MacTahoe-blue` is not asked for any more. Settings >
  Icons still has the choice.
- The installer asks about Mako only when it is installed.
- Updates come from github.com/lacnka/dyno. A DynoShell that runs from its folder is updated with `git pull`.

### Fixed
- The cover of the playing song vanished from the small Island after pointing at it, and an empty space stayed.
- Windows: DynoShell could run twice when it was started again while it was still starting; two lock screens then fought for the keyboard.
- Windows: the Island floats over a maximised app and does not push it down any more, also with a taskbar that hides itself.
- Windows: the Island sometimes stayed behind the other windows after a game or a film in fullscreen.
- Windows: the Island stood still after Windows was locked and opened again.
- The pills beside the Island stayed after pointing at it: **Only the Island at rest** (Settings > Island & Popups), on in the Windows version.
- Windows: after a fullscreen app closed, the keyboard could go to the Island and not to your app.

## 1.5.0 - 2026-12-25

A new Weather popup, Settings by keyboard alone, and about a hundred bugs found and fixed in two rounds of checking
every part. Your settings and shortcuts stay as they are.

### Added
- **Liquid glass** (R76), off until you turn it on in Settings > Appearance > Glass. The Island, its pills, the popups
  and the menus become panes of glass over your desktop: blurred behind, with light that catches the rim and a shade that
  gives them depth. Eight ready-made kinds (regular, clear, frosted, tinted, thick, prism, smoked, edge light) and every
  part of them on its own: how clear, a colour, grain, the light and where it comes from, the width and colour of the rim,
  thickness, a rainbow. "Keep text readable" stops the glass where its text would get hard to read, whatever is behind
  it. Without blur in Hyprland, and in low resource mode, the surfaces stay solid.
- A window style **Liquid glass** (Settings > Window Look > Styles) for the app windows, the twentieth.
- **Windows without focus can lose some of their colour** (R77): Settings > Window Look > Gaps & corners > Faded colours,
  with how much. The window you use, fullscreen apps and apps with the rule "Never dimmed" keep theirs. Hyprland has no
  option for it, so DynoShell's own plugin does it, the one that draws the title bars; the title bars can stay off.
- **Each screen can have its own brightness** (R78): Settings > Display > Brightness has a slider for every screen under
  the common one, when there is more than one. A monitor whose brightness cannot be set is named there, with the reason
  and what to do: `ddcutil` is not installed, `i2c-dev` is not loaded, no permission, or DDC/CI is off in the monitor.
- `qs ipc call brightness up`, `down` and `set 60`, for a shortcut or a script of your own (R78).
- **`scripts/bug-report.sh`** writes one text file about a computer and the DynoShell on it, to send along with a bug
  report. It only reads, sends nothing and hides names, networks, places, addresses and serial numbers.
- **Settings can be used with the keyboard alone** (R75). Tab reaches every button, switch, choice, slider, tab and
  page, a ring shows where you are, Space presses, and the arrows move a slider or go to the next tab or page.
- Settings > Island > Popups has the height of Spotlight.
- Settings > Mouse & Touchpad can also set Hyprland's way of scrolling the window under the mouse without giving it
  the keyboard.

### Changed
- **A new Weather popup** (R74). The sky fills the top from edge to edge and melts into a surface in the colour of the
  weather, in light and dark mode: slate blue in the rain, violet in a storm, navy at night. Sun rays, stars, clouds,
  fog, rain or snow move for five seconds as the popup opens, then everything is still. The next **12 hours** are a
  ribbon of small skies, and **a click on an hour** shows that hour at the top with its chance of rain. The next days
  are bars on one scale, coloured by temperature, with a dot for now. One short sentence sums up the hours ("Rain
  easing around 18:00") and one the days ("Dry again from Saturday"). A refresh that fails says so and keeps the
  forecast. The width setting works as before.
- The README is short and has new pictures. Everything it said in detail is in the manual; old audit reports and
  pictures that nothing showed are gone (R75).

### Fixed
- **The brightness keys did nothing on an external monitor** (R78). DynoShell's shortcuts for them only knew the screen of
  a laptop. They now move every screen by 5 % from where it is, as the slider does for all, and still work for the laptop
  screen while DynoShell does not run. On a laptop whose own screen is off, the slider shows the level of the monitor.
- **The screen went dark for a moment at every login** when a display was set in Settings > Display and Hyprland loads a
  config of your own (R78): DynoShell sent its settings again, and Hyprland sets the mode anew even if nothing is
  different. A display that is as it should be is now left alone, after a reload too.
- `ddcutil`, which talks to each monitor over its cable, ran a second time a few seconds after a login where a display is
  switched off, and again each time the Control Centre was opened after a minute (R78). Monitors are looked for once now,
  and again only when one is plugged in or stops answering. With only a built-in screen it does not run at all.
- **Title bars were see-through but not blurred** when the opacity of the window made them so (R77): only the colour "Glass"
  asked for the blur. They are now blurred wherever the window is, as strongly, and the blur goes on from the bar into the
  window without a seam. The rule "No blur" and "See the wallpaper only" count for them too.
- A night with a few clouds showed the icon with a sun in it.
- **A damaged settings file was replaced by the defaults** (R75). Quickshell reads a file that is no valid JSON as "no
  settings", and DynoShell then saved the defaults over it. It is now left alone, with a copy beside it, and so are
  the files for Hyprland.
- **Changed displays were set twice at every login, with two Hyprland reloads** (R75): the settings were used before
  they had been read. Shortcuts and options for Hyprland were sent twice for the same reason.
- **A laptop taken from its desk could be left without a screen** (R75). A display that is switched off in Settings
  comes back when no other one is left, and goes off again when one is plugged in.
- **`custom.lua` did not have the last word** (R75) when DynoShell is the Hyprland config: after each start and reload
  DynoShell sent its settings once more, on top of it. It now sees that Hyprland has just loaded them.
- "Reset this display" lost a change of another display that still waited for "Keep", and Hyprland could reload the
  old `monitors.lua`.
- A display change that Hyprland refuses no longer asks to be kept.
- **An update could leave no shell running** (R75). When Hyprland refused to start it, or the old one was still on its
  way out, nothing started again. The updater now waits, looks at what Hyprland really answered and starts it itself
  if need be.
- **"At next login" could not be taken back**, and was still remembered after "Go back" or another update. There is a
  button for it now.
- "Update now" kept waiting when the full-screen window was closed instead of leaving full screen.
- An update from a text console was undone after 30 seconds, because no shell could start there.
- An update check that stopped with an unexpected error said nothing. The Updates page shows the reason now, and the
  self-test of a downloaded update takes a few seconds instead of half a minute.
- **A logout within half a minute of a login was taken for a crash of the title bars** (R75), and they stayed off
  until asked for. Turning them off in that time, or logging in again before it was over, did the same.
- The title bars could take Hyprland down when a newer version of them was loaded.
- **On Hyprland 0.55 and 0.56 it could also crash when they were taken out** (a newer version of them, or a logout) while
  a window was out of sight or closing: an app in the tray, a terminal behind the app it started (R77). The bar of such
  a window stayed on it. The version before this one still does that, so there the new title bars wait for the next login,
  once; Settings says so.
- The plugin for title bars is not built again when Hyprland is only too busy to answer at a login, and title bars that
  are turned off at such a moment go as well (R77).
- Title bars that were turned off while DynoShell did not run (another settings file, say) stayed on the windows (R77).
- **One shortcut that Hyprland refuses no longer stops the ones after it** (R75).
- **"Remember the layout of each window" forgot every layout at the next switch** (R75). Quick changes between windows
  could also leave the layout of the one before.
- **Keyboard layouts were lost when Hyprland reloaded its config** (R75), without Settings noticing, for people with a
  config of their own.
- At a login a busy Hyprland answers nothing. The keyboard layouts and options are asked for again then, and a layout
  added in that moment no longer replaces the ones there are.
- "Keep these settings?" running out switched variable refresh off on a display where your own config had set it.
- The number of a workspace no longer flashes in the Island at every start.
- The uninstaller left the command `dynoshell-update` behind, pointing at nothing.
- **Alarms, the timer and reminders could ring late or not at all after sleep** (R75). A timer of the system stands
  still while the computer sleeps; the clock is looked at now at least once a minute, and only while something is set.
- **An alarm that came due while another one rang was lost** (R75). It rings after that one now, as does a timer or an
  early alert, and each keeps its own snooze.
- A reminder for the whole day could not be made for today, and changing the words of a past reminder made it ring
  again.
- **Do Not Disturb went wrong when Mako or DynoShell restarted** (R75): the schedule forgot what it had switched on,
  and what you had switched on by hand was taken back. A notification that a program replaces is shown again with its
  new text, without a sound.
- **"Loading" could stay for ever when a program is not installed** (R75), such as `cliphist`, `pactl` or `python3`.
  DynoShell now hears about it and says which one to install.
- **A pause handed the media card to another player** (R75).
- **The microphone dot was on for music visualisers** (R75), which listen to the speakers and not to the microphone.
- Sound cards with newer drivers call their outputs "[Out] Speaker": choosing such an output or profile did nothing.
  Devices whose name has an accent showed "(null)".
- **A monitor connected later could not be dimmed** (R75), nor one that needed a moment at login. DynoShell looks
  again when a screen comes or goes, and when the Control Centre or the Displays page opens.
- **The power saver lost the mode from before** (R75) when DynoShell or the computer restarted on battery, and stayed
  on. "Sleep when idle" is decided again when the charger is pulled out.
- The notice "battery almost empty" played no sound.
- **A slideshow that changes once a day never changed** (R75) on a computer that is switched off at night.
- Lock before sleep: the computer now sleeps when the lock covers every screen. The desktop could show for a moment
  after waking up.
- Networks and connections with an accent in their name were shown and looked up with a wrong name.
- The Island follows the layout of the keyboard you switched, not only of the first one.
- With an old `cliphist`, copied images were listed as text.
- Stop on an alarm could be followed by one more ring.
- The network speed counted VPN traffic twice.
- An fcitx5 group with a space in its name could not be changed.
- **A wrong Wi-Fi password said nothing** (R75) after the first letter had been typed. The reason is shown every time
  now.
- **The lock waited for a notification to go away by itself** (R75), and for the menu of a tray icon.
- **On a low screen popups were cut off at the bottom** (R75), such as the Control Centre and the Calendar on 1366 x
  768 or at a scale of 150 %. They are drawn a little smaller there.
- **Escape in Spotlight closed it and left a command running** (R75). It stops the command first now, as the manual
  says.
- **An alarm that rings can be stopped while the Island is open** (R75). "+1 min" on a timer that rings starts a new
  minute and stops the ring.
- Lists of notifications, copied items and reminders jumped to the top when one item went away.
- A click inside the question before Sleep, Restart or Shut Down, beside its buttons, cancelled it.
- A touchpad changed the volume and the brightness far too fast.
- The menu of a tray icon closes with Escape.
- Marking a reminder as done also opened it.
- With several keyboard layouts "Add keyboard input" was out of reach. The page scrolls now, and it opens without the
  search from last time.
- The gear in the dashboard left the dashboard open, which kept the pointer from the Settings window.
- A wallpaper that changed twice in a row flashed. The modules blinked when a popup changed its size while the Island
  opened.
- A button on a notification left its banner up. The Enter key of the number block works in Spotlight, which opens at
  the top of its list again.
- Why the dashboard could not read the system was written below its edge.
- **A saved Wi-Fi network whose password had changed could not be joined** (R75): nothing asked for the new one. The
  box opens on its row now.
- **"Use my config for the curve" deleted all your own curves** (R75). "Remove all rules", "Usual title bars again"
  and "Clear all" for the shortcuts now ask first.
- **Lists were built again under the hand** (R75): the volume of an app jumped back while it was dragged, and the rows
  of Wi-Fi and Bluetooth jumped during a search. The rows stay now, and so does the list of apps while the pointer is
  on it.
- A typed date or time was wiped when the minute changed, and stayed after it was set.
- The balance under Accessibility > Hearing was missing until the Sound page had been open.
- **A "look" profile also changed habits** (R75), for example it switched the recording of copied items on again.
  Profiles leave out the clipboard, update channel, clocks, alarms, quiet hours, night light and battery notices now,
  also those saved before. Saving over a profile says so, and "Reset to defaults" names everything that goes.
- **Another update channel left the update of the last one ready to be installed** (R75). It is dropped, and the new
  channel is looked at at once.
- The panel of a connection folded up and opened again each time it was read, and buttons beside a text field needed a
  click elsewhere first.
- The question about a shortcut that is taken, and what is wrong with one, stood at the top of the page. It stands in
  the row of the shortcut now. Changing one app's shortcut no longer makes another one listen.
- **A mirrored display was not shown as one** (R75), and taking a change back could mirror a display that does not
  exist.
- Escape in the key tester and the typing test closed Settings, and long titles ran under their values.
- "Settings..." in the menu of a window opened the wrong tab, and searching for "hidden network" too.
- A programme, input method or dictionary installed while DynoShell ran was not seen until the next login. Opening
  Settings looks again.
- Messages: a wrong wallpaper path vanished without a word, "Applied." stayed on other tabs, an error stayed after the
  value was right, and what became of the hotspot stood under the hidden network.
- Settings > Weather says which place was found, and that the country code limits the search when none was.
- An app that is no longer muted vanished from the list at once when it had no notification left.
- The colour filter and the zoom show the size of their steps.
- A pale outline around the battery in the pill bar is gone (R75).
- The CPU and network charts in the System Dashboard no longer run through the text above them (R75).
- The microphone dot stayed off until the next login once the sound server had been away for more than a few seconds
  (R75).
- A search in Settings could stop beside the setting on a slow computer; the page now follows until the setting is in
  view (R75).
- Screenshots and recordings go to your own Pictures and Videos folder when the system names them in another language;
  before, a second `Pictures` folder was made beside `Gambar` (R75).
- The window pill can be clicked where it is drawn, also after the Island has moved (for example to the top edge as a
  notch): its click area was the only one that was not worked out again (R75).
- A question over the list of networks or devices in the Control Centre ("Forget network?", the Wi-Fi password) dims
  the whole popup; it dimmed only a square box around the list. The boxes are as high as their text, a click beside a
  "Forget" question closes it, and a long error is shown whole (R75).
- Control Centre, Wi-Fi: an Enterprise network that was never set up had a **Connect** button that could not work, and
  its password box did not help. It now says where to set it up.
- Control Centre, Wi-Fi: while signals changed, the list was built anew all the time: it jumped to its start and could
  miss a click. Hidden networks no longer show as "Unknown device".
- Control Centre, Wi-Fi: a password that is too short is said to be so before it is sent, and a connection that is
  being made can be cancelled. The words are the same as in Settings now.
- **An alarm could stay silent** (R75). When a timer or alarm that nobody answered gave up, the next one was stopped
  with it, and every later one waited behind it. A ring without a sound, such as a timer whose sound is off, held them
  up as well.
- A snoozed alarm that was turned off, changed or removed still rang. Settings > Ringtones shows a snooze now and can
  end it.
- A one-off alarm whose time went by while the computer was off rang a day later, and a repeating one was missed after
  a sleep over two of its times.
- Alarms from imported settings could ring at once or be turned off.
- A long ringtone for reminders could not be stopped. It ends as you answer the reminder.
- An alarm with a tone of its own was silent when the other alarms have no sound.
- A typed path to an OpenVPN file was imported as WireGuard.
- Do Not Disturb could be lost when Mako restarted (R75), and Settings now says which of its two Mako modes is
  missing.
- On low screens the song on the lock screen covered your picture, and the date touched the pill. A long prompt ran
  out of the password field.
- The desktop flashed in the background colour as a wallpaper setting was changed, and Centre and Tile drew the
  picture too big on a scaled display.
- An emptied Picture file field brought the old picture back; now it leaves the plain colour.
- "Show all apps" stopped at 60, another day in the calendar opened scrolled down, and a new notification tone for an
  app was ignored when its name was typed in other letters.
- Hyprland config: when DynoShell's config went back by itself on a slow computer, the shortcuts of your own config
  that use the same keys as DynoShell stopped working until the next login.
- Hyprland config: a key you bind in `custom.lua` does only that now. DynoShell's shortcut on the same key ran as
  well.

## 1.4.0 - 2026-12-24

DynoShell can be your whole Hyprland config. It never happens by itself: a first install asks, and after an update
nothing changes until you press a button in Settings. Your old config is kept and comes back whenever you like.

### Added
- **DynoShell as the Hyprland config** (R73, new page **Settings > Hyprland**). Hyprland then loads DynoShell's
  `hyprland.lua` instead of yours, and screens, keyboard, shortcuts, windows, login apps and environment variables are
  all set in Settings. Your screens, keyboard layouts and typing options, environment variables and the list of login
  apps are copied from the config you had, `hyprland.lua` or `hyprland.conf`; what could not be read is listed.
  Shortcuts, look and window rules start fresh.
- **Keep this?** After the change DynoShell asks for 20 seconds. Without an answer your config is back, also when
  DynoShell itself has stopped. **Go back to the config from before** does the same at any later time, and
  `scripts/hyprland-config.sh back` does it from a text console.
- **`custom.lua`** for lines of your own: loaded last, never overwritten. A mistake in one file does not keep the
  others from loading, and Hyprland names the file.
- **When another program replaces `hyprland.lua`** later, a card on the page says so and offers to put DynoShell's
  back. Nothing is overwritten without that click.
- **Startup apps** and **Environment** tabs: what starts at login, with the apps from your old config in the list but
  switched off, and variables for apps and drivers, with the ones Hyprland asks for on NVIDIA cards.
- **Open a terminal** and **any app** with a shortcut, and the volume, microphone, brightness and **media keys**
  (**Settings > Keyboard > Shortcuts**). They work while DynoShell is not running, and the media keys on the lock
  screen.
- `install.sh --hyprland-config` and `--no-hyprland-config`, and `qs -c dynoshell ipc call hyprland use` and `back`.

### Changed
- `uninstall.sh` puts the Hyprland config from before back.
- The suggested shortcut for **Make it the main window** is SUPER+M; SUPER+Return opens a terminal. A shortcut you
  have set stays.
- The hints that ask for a line in `hyprland.lua` are gone while DynoShell is the Hyprland config.

### Fixed
- After Hyprland reads its config again, DynoShell no longer switches off a shortcut of your config that has the keys
  one of its own had before.

## 1.3.0 - 2026-12-24

Shadows in the theme colour, title bars like macOS, Settings as an ordinary window, and window management in full: over
230 options, complete styles, rules made from open apps, settings for single workspaces, animation curves, automatic
modes and 130 shortcuts. The Island can be a squircle or a notch. Old settings keep working. After the update DynoShell's
own shadow follows the theme, its corners are smoother, Settings is a window you can move, and a window pill stands
beside the Island; your app windows stay as they are until you change something.

### Added
- **The shape of the Island** (R72, new Shape tab of **Settings > Island & Popups**). **Squircle** has corners that curve
  in slowly, like the icons of a phone; **Notch** hangs the Island from the top edge of the screen with curved shoulders,
  and popups come down from there; **Round** is the look of before, to the pixel. It is for the Island, the pills, the
  popups, notifications and the cards inside them; outlines and shadows follow. **Corner smoothness** goes from a circle
  to nearly square, and **Popup corner size** makes all popups rounder or sharper at once. A picture at the top of the
  tab shows it all while you choose.
- **Settings is an ordinary window** (R71). It floats, follows the layout, can be dragged, resized, maximised, fullscreen,
  minimised and kept on top, and opens again the way you left it. It has its own red, yellow and green button. Asking
  for Settings brings the open window to you.
- **Title bars like macOS for all app windows** (R71, new Title bar tab of **Window Look**, off at first): red closes,
  yellow minimises to the window pill, green opens a menu, a double click maximises, dragging moves. In the theme
  colours, glass or black, with the size, side and title you choose, and other choices for single apps. DynoShell
  builds the small Hyprland plugin behind it on your computer, for Hyprland 0.55 to 0.57, and again after an update of
  Hyprland. GTK apps that draw their own bar get their buttons on the same side in the same colours, and the minimise
  buttons of all apps work.
- **A menu for the window** (R71) from the green button, the window pill or a right click on the bar: halves, quarters,
  centre, maximised, fullscreen, floating, always on top, another workspace, and **Always open like this**.
- **Window pill** beside the Island (R71): how the active window stands, the layout of the workspace, Gaming and Power
  saver, and the minimised windows (three app icons, dots for more, all of them under the pointer). Click a part to
  change it, click an icon to get the window back. It and each part can be switched off.
- **How new windows open** (R71, new New windows tab): follow the layout, floating next to the mouse, maximised or
  fullscreen, for all apps at once, and another choice for single apps from the list of all installed ones.
- **Coloured shadows** (R70). The shadow of the Island, the pills, the popups and Settings follows the theme colour,
  is black or white, or takes any colour of your own (**Settings > Appearance > Shadows > Shadow colour**). Theme
  colours change with the accent and come in six kinds (the accent, lighter, darker, the two neighbour hues, the
  opposite hue); **Tint strength** goes from black to the full colour. **Shadow style** has five ready-made shapes:
  Soft, Deep, Crisp, Side light and Glow.
- **234 window options** (R70; there were 20), in a group of their own in Settings (R71): **Windows**, **Window Look**,
  **Window Motion**, **Workspaces** and **App Rules**. New are the gap of each screen
  edge, squircle corners, the opacity of focused and fullscreen windows, **coloured window shadows** (theme colour,
  black, own colour or the same as DynoShell's) with size, fall-off, offset and sharpness, an inner **glow**, wobble
  and motion blur, everything about blur with its eleven kinds of glass, all options of the Dwindle, Master and
  Scrolling layouts, snapping, dragging, focus, fullscreen, workspace switching, window swallowing, and window groups
  with their tab bar. The sliders end at your Hyprland's own limits, and a row your version does not have says which
  version it needs. Options few people need are folded away under **Advanced**.
- **Borders in any colour or gradient** (R70): 15 ready-made gradients or up to ten colours of your own with an angle,
  each with its opacity, for focused and other windows. Theme colours follow the accent.
- **Window rules made by picking an open app** (R70). The tab lists the apps that are open; a click makes a rule, and
  one rule can now do any of 65 things at once instead of one: floating, tiled or fullscreen, place and size, workspace,
  screen, opacity, corners, border, animation, keep the screen awake, hide it when the screen is shared, tearing for
  games and more. A rule can also look for a title, dialogs, X11 apps, video or games, says how many open windows it
  finds, and can be switched off, copied and moved. Nine ready-made rules (Picture-in-Picture, dialogs, Steam games,
  password managers, ...) are one click. Old rules are kept.
- **Window styles** (new tab of **Window Look**): 19 complete looks to put on with one click, among them ones like macOS, GNOME and Windows 11,
  Minimal, Gaming, Glass, Neon and Rainbow. **Back to the look before** undoes it, **Mix a new style** makes one up, and
  up to 12 looks of your own can be kept. The last five looks you made by hand stay in the list by themselves, however
  many styles you try.
- **Gaming and Power saver for windows** (new Automatic tab of **Windows**): blur, shadow, glow and animations go off while an app or a game
  is fullscreen, on battery, or by hand, and come back afterwards.
- **Settings for one workspace, one screen or the scratchpad** (new page **Workspaces**): a layout, gaps, border, corners,
  opacity and more of its own, the screen it lives on, a name, and staying when it is empty. **Edge to edge when alone**
  takes gaps, border, corners and shadow away while a window is alone or maximised.
- **Shortcuts for windows** (new Shortcuts tab of **Windows**): 130 things to do with a key, a mouse button or the wheel: focus, move, swap,
  resize, float, fullscreen, halves, quarters and thirds of the screen, small and always on top, groups, every layout,
  workspaces, screens, the scratchpad, hiding a window and Gaming mode. None is set until you choose it. **Use suggested
  shortcuts** fills in 58 of them and leaves out those whose keys your `hyprland.lua` uses; its rows say what uses them.
  One shortcut with **any number** stands for the ten from 1 to 10.
- **Panel rules** (new tab of **App Rules**): blur behind bars, launchers, menus and DynoShell itself, dimming, animation, order, and
  hiding a panel when the screen is shared.
- **Every animation of Hyprland on its own** (R70): 27 animations with on/off, time, curve and style, each acted out in
  a small picture. Eight quick choices (Calm, Snappy, Bouncy, Jelly, ...) set the most important ones at once.
- **Animation curves**: 15 ready-made ones, springs among them, and an editor for your own with handles to drag.
- **Living borders, shadows and glow**: their colours can run around the window, once or all the time.
- **An arrow beside every changed row** gives that one option back to your own Hyprland config.
- The pictures on the Windows page draw what the settings really do: gradient borders, corner shapes, shadows, glow,
  blur, dimming, every layout and the tab bar of a group.
- Tabs in Settings move closer together before they need a second line, which helps with fonts that have wide
  letters. Tabs that still do not fit one line now stand on two, so none is hidden. **Ctrl+Shift+Page Down** and
  **Ctrl+Shift+Page Up** go through all of them.

### Changed
- **Settings no longer covers the screen** (R71): the dark area around it is gone, and so is the × at the top right; the
  red button and Escape close it.
- **Corners are squircles** at 60 % smoothness (R72), as large as they were. For the old look choose **Round**. Settings
  and the lock screen keep theirs.
- **DynoShell's shadow now follows the theme** at 70 % tint (it was black). For the old look choose **Black**. A
  shadow colour you wrote into `settings.json` by hand is kept.
- **Accent colour border** is now **Border of the focused window** set to the theme colour. If it was on, it stays so.

### Fixed
- **Settings > Windows showed the wrong state and lost changes** (R70), found by running the page's service against a
  real Hyprland 0.57.2 and comparing every option with Hyprland's source:
  - On/off settings never showed what Hyprland had: Hyprland answers them with `"bool"`, which was not read, so 22
    switches (also on Mouse & Touchpad) showed their default. Blur looked on when it was off.
  - **Use my config** and removing a window rule reloaded Hyprland before `input-options.lua` was written again. When
    `hyprland.lua` loads that file, the old value came back and stayed. The file is now written first.
  - One value that Hyprland refused stopped everything after it (border, animations, rules, gestures). The rest is
    now still sent, and the message says what Hyprland said.
  - **Rounded corners** stopped at 20 px. The limit is now the running Hyprland's own: 100 px from 0.57, 20 px before.
  - **New windows open** did nothing when clicked and never showed its choice.
  - **Layout** showed Dwindle for every layout it did not know. Scrolling and Monocle can now be picked, and a Lua
    layout from your config is shown by its name.
  - The rules **Open in the centre** and **Show on every workspace** did nothing: Hyprland does both for floating
    windows only. They now also make the window float, and say so.
  - The window and workspace animations did nothing when `hyprland.lua` sets their parts (`windowsIn`,
    `workspacesOut`, ..., as Hyprland's example config does). The parts are now set too.
- **Shortcuts and your own `hyprland.lua`** (R70):
  - **Use it anyway** did not always take the keys: with the modifiers in another order (`SHIFT + SUPER`), a key code
    (`code:10`) or another name of the key, your shortcut and DynoShell's both ran. It is now taken however it is written.
  - The clash question and the list of all shortcuts did not know mouse shortcuts, shortcuts on key codes, and those
    inside a submap.
  - Shortcuts with a number did nothing on keyboards where numbers need Shift (AZERTY). They now go by the place of the key.
  - **Shortcuts applied.** could take the place of a question while its buttons stayed.
- Hyprland 0.55 and 0.56 stood still for five seconds when a change sent to them happened to be exactly 1,023 bytes long
  (or a multiple). No call has that length any more.
- A settings file that cannot be written is now reported instead of being ignored.

## 1.2.0 - 2026-12-22

Many more sounds, all made for DynoShell: 24 long ringtones, 24 more sound packs and a library of 60 single alert
sounds, in stereo with a little room echo, chosen from phone-style lists. Old settings keep working; every choice you
made keeps its sound.

### Added
- **24 ringtones** (R66). Long ringtones (about 25 seconds, they start softly and loop) in six moods: Gentle
  (First Light, Sunroom, Meadow, Lantern), Bright (Orchard, Kite, Copper, Sparkler), Playful (Origami, Firefly,
  Paper Boat, Hopscotch), Dreamy (Tidepool, Lagoon, Comet Tail, Velvet), Groove (Driftwood, Clockwork, Saltwater,
  Skyline) and Bold (Ember, Momentum, Quartz, Zephyr). Only alarms, the timer and reminders may use one; a ringtone
  saved by hand for another event or an app is ignored (`ring:<id>` tones, `Ringtones.js`, unit tested).
- **24 more sound packs** (R66), 30 in all, in seven families: Classic (the six from 1.1), Mallets (Acorn, Timber,
  Lilac, Tropic), Keys (Felt, Parlor, Lullaby, Nocturne), Chimes (Belfry, Wind Chime, Halo, Prism), Strings (Lyre,
  Sakura, Mbira, Willow), Airy (Reed, Mist, Cumulus, Dewdrop) and Digital (Pixel, Neon, Byte, Orbit). Each has all
  17 sounds.
- **60 alert sounds** (R66) in six groups (Chimes, Mallets, Keys, Plucks, Soft, Digital), for any event or app
  (`alert:<id>` tones).
- **Settings > Ringtones, Ringtones and Alerts tabs** (R66). Phone-style grouped lists: a round play button (a square
  stops a long preview), a click picks a sound and plays it, a tick shows the choice, and a search field. **Ringtone
  for** chooses Alarms, Timer or Reminders; **Alert sound for** chooses the event. The packs on the Sounds tab use
  the same list, by family. Previews have their own players and play one at a time; leaving the tab stops one.
- `scripts/make-sounds.py`: the generator of every new sound, from maths (numpy and ffmpeg): stereo, 44.1 kHz,
  synthesised instruments (marimba, vibraphone, celesta, music box, bells, harp, koto, kalimba, steel drum, flute,
  electric piano, pads, synth plucks), a room reverb, a limiter and a check for clashing notes. Everything is
  original and GPL like the rest.

### Changed
- **Alarms and the timer ring First Light** when no tone was chosen for them (before: the pack's short alarm and
  timer sounds, repeated). An alarm or event with a tone of its own keeps it. Reminders keep their short sound until
  you choose a ringtone.
- The event lists offer the 24 ringtones for alarms, the timer and reminders, and show an alert sound you chose.
- The size check of the source tree allows 24 MiB (was 11): the new sounds are about 11 MiB. The release archive
  grows by about as much.
- `scripts/make-tones.py` keeps the new entries of `assets/sounds/index.json` when it remakes the classic six.
- **Slimmer code, same shell** (R68). About 3,900 lines of QML and JavaScript (4 %) are gone, with no change in
  what you see or how it behaves: unused ids, properties and service fields; settings that repeated a default;
  motion and colour options nothing used (`MotionIdle` and `MotionInteraction` are removed); and copies replaced by
  small shared parts (`SettingsHint` for notes on Settings pages, `CapsuleButton` for dialog buttons, `IconButton`
  for round icon buttons, `ControlCentreColorBehavior` for the Control Centre's colour fades). Five reviewers
  compared every changed file with the code before; the full test run passes.

### Fixed
- **A screen recording with the microphone could not be stopped** (R69): wf-recorder sometimes ignores the stop
  request, and every later click on the tile only asked again. Now the tile dims while the video is finished (extra
  clicks do nothing); if wf-recorder has not finished after 5 seconds it is asked to quit (SIGTERM), and 2 seconds
  later ended (SIGKILL). With the microphone wf-recorder never finishes by itself (its PulseAudio reader does not
  end), so it is ended after 2 + 1 seconds, logged as info and announced as **Recording saved**. Recordings are saved as **MKV** (`recording-DATE-TIME.mkv`, was `.mp4`), which stays
  playable even after a forced stop. A notification says **Recording saved** with the file name, or **Recording
  stopped** after a forced stop; a missing `notify-send` is logged.
- **Battery fill turned black on the dark pill** when the shell took its colours from the album artwork (R67). The
  glyph guessed its background from its own tinted colour with a rough brightness line, and a bright pink, red or
  blue cover pushed the tint under it (about 1 cover in 13). The pill now tells the glyph its surface from the
  appearance mode, and the guess left for other places uses real contrast.
- **A new sound pack went back to Glass after a restart** (R67). The settings check still knew only the six classic
  packs, so any of the 24 new ones was reset at the next start, import or profile, with "Corrected 1 invalid
  setting". The check now knows all 30, and a test fails if the two lists ever differ.
- **Applying a profile emptied the profile list and rolled back alarms** (R67). A profile saved the profile list
  and the alarms as they were at the time, and applying it wrote them back: saving "Work" and "Home" and applying
  "Work" left no profiles at all. Profiles now never save or apply your own data (profiles, alarms, typing results),
  and "Reset to defaults" keeps your alarms as well as your profiles.
- **A ringtone preview could not be stopped** (R67). Pressing play and then picking the same row started the tone
  again; when the first player ended, the page showed it as stopped while the 25-second ringtone played on, and the
  play button started another copy. Only the current player now marks the end. A preview that plays also clears an
  old "A sound did not play" message.
- **Alarms and the timer at the edges** (R67). Turning on or setting a one-off alarm for a time that had just passed
  (07:00 at 07:05, meaning tomorrow) could ring at once and switch it off. A snooze due at the same moment as an
  alarm swallowed the alarm. A timer that ran out while the computer slept rang a whole sleep late, because Qt's
  timers do not count sleep: the timer pill now catches it on its next tick, and unlocking re-plans it.
- **An alarm with a missing sound file rang in silence** (R67). If its own file was deleted or on a drive that was
  not mounted, the player failed and was started again every 0.6 s for ten minutes with no sound and no message. It
  now falls back to the default ringtone, First Light, shows "A sound did not play", and stops trying after three
  failures in a row when nothing can play at all.
- **Text on accent colours faded to grey with album-artwork colours** (R67). While the cover colour faded in or out,
  each text colour was blended on its own, so labels and ticks on accent fills (quick toggles, menu checks, chips)
  met their fill in grey, down to 1:1. Text that reads worse than 4.5:1 on its blended fill is now moved until it
  reads. The focused workspace number picks white, ink or black against its own capsule (it used a colour made for
  a different fill; 22% of dark-mode cover colours left it below 3:1).
- **Dashboard header text hard to read with a pale album cover** (R67). Its card colours were moved towards the
  cover a second time on top of colours that already follow it and are checked for contrast, which undid the check
  (down to 2.9:1). It now uses the checked pair.
- **Album colours dipped back to the theme on every track change, and a light/dark switch made the pill text
  nearly invisible for a moment** (R67). A new cover cleared the colour before its own was read, so the tint faded
  out and in again; it now keeps the last colour until the new one is read (3 seconds at most). After a light/dark
  switch the colour, made readable for the new background, is set at once instead of gliding from the old one.
- **An icon picture of your own was flattened to one colour in the pill** (R67). With "Tint it like the other
  icons" off, a coloured picture for the weather, Control Centre, keyboard or system-info module still came out as
  a one-colour silhouette (a PNG with a background as a solid block). The pill now honours the setting.
- **The charging dot kept the screen redrawing while hidden** (R67). Under an open module, popup, banner or level
  HUD the idle content is only faded out, and the charging blink went on redrawing the window about ten times a
  second. Faded-out idle content now takes no clicks and its blink stops.
- **The Calendar kept marking yesterday as today after midnight** (R67). With the popup left open past midnight,
  the ring stayed on the old day; it now follows the clock.
- **Week numbers were one too low when weeks start on Sunday** (R67). The Calendar's week column now shows the ISO
  week of the Monday in each row, so it matches the week shown in the header.
- **A notification with line breaks spilled out of the banner** (R67). The app name, title and message are now one
  line each, cut short with "…".
- **Enter in the Wi-Fi password box did nothing** (R67). It now connects, like the Connect button.
- **The weather's hourly row ignored the 12-hour clock** (R67). With the clock set to 12 hours it now reads
  "2 PM" instead of "14:00".
- **Refreshing the weather hid the forecast** (R67). A refresh replaced the forecast on screen with a loading
  screen, and a failed one (offline, say) with an error screen. The forecast on hand now stays up; the loading and
  error screens only show when there is no forecast yet for the place and units you chose.
- **A long place name ran under the weather's refresh button** (R67). It now stops short of the button, ending in
  "…".
- **World clocks were an hour off around your own daylight-saving change** (R67). For the hours between your
  clock change and the same moment in the other city, the Calendar's and Settings' world clocks showed the wrong
  hour. They now read the other city's time directly.
- **Stopwatch laps went wrong after lap 99** (R67). Only the last 99 laps are kept; lap 100 then counted lap 1's
  time again and the numbers stopped at 99. Each lap is now the time since the one before, and the numbers go on.
- **An event's sound could show as "Choose" in Settings > Ringtones** (R67). A sound from another pack, chosen
  before the main pack was changed, was missing from the event's menu. It is now listed and named.
- **The sound-file field in Settings > Ringtones kept an old error and the path after it worked** (R67). Once a
  file is chosen the message goes and the field empties. Text fields that are switched off are now dimmed like
  the other controls, instead of looking ready to type in.
- **A wrong night-light time was thrown away without a word** (R67). Settings > Accessibility now says under the
  field why it was refused, and accepts "7:30" as 07:30.
- **A wrong wallpaper background colour was thrown away without a word** (R67). Settings > Wallpaper now says
  why it was refused.
- **"Rings in…" under each alarm in Settings stood still** (R67). It now counts down, renewed every 30 seconds
  while the Alarms tab is showing.
- **Reminders and battery notices played two sounds** (R67). DynoShell's own notices play their own tone and no
  longer also set off the notification sound.
- **A reminder whose title started with "-" never showed** (R67). notify-send read a title like "-v" as an
  option (it printed its version and showed nothing). Titles and notes are now always read as text.
- **A Spotlight command that never ends could not be stopped** (R67). A command like `ping` kept running, and
  every later command was refused. Escape now stops a running command (a second Escape closes Spotlight).
- **Sounds could stay quiet after leaving a full-screen app** (R67). Moving focus to another window or monitor,
  or closing the full-screen window, now ends the full-screen quiet.
- **Switching the output device played a volume tick** (R67). The new device's own volume is no longer taken
  for a change you made.
- **Installing again replaced an autostart.lua you had edited, with no copy** (R67). An edited one is now kept
  in `~/.local/state/dynoshell/backups/` first; an unchanged one makes no copy.
- **A copy unpacked inside another git folder recorded that folder's commit, and packaging it gave an empty
  archive** (R67). The installer and `package.sh` now ask git only when the folder is its own checkout.
- **A Go back that failed half-way could leave no shell installed** (R67). The earlier version is now copied
  first and swapped in only once the copy is complete; a failed copy changes nothing and says why.
- **Installing from a clone also copied its `dist/` and `.afk/` folders** (R67). Release archives and working
  notes are no longer installed.

### Tests
- `recording.test.cjs`: the saved file is found in the script's output, and the saved and forced-stop notices.
  `toggles_service_test.py` (R69): a recorder that ignores SIGINT gets SIGTERM, one that ignores both gets SIGKILL,
  a second press while stopping sends nothing, each stop shows its notice, and a recording with the microphone is
  ended sooner without a warning; it fails on the old code.
- `ringtones.test.cjs`: every ringtone and alert sound is listed and present, ids unique, groups complete, grouped
  lists and search, `ring:` and `alert:` tones, paths and names, the First Light default, ringtones refused where
  they do not belong. `sound_service_test.py` (23 checks): a ringtone preview plays its file and can be stopped, a
  new preview stops the last, alarms and the timer ring First Light, a ringtone saved for notifications is not used.
  The Settings window checks the six tabs, 30 pack rows in seven families, picking and playing in each list, Ringtone
  for Reminders, the search and its empty message, the Alerts tab, and which event lists offer ringtones.
- `battery_icon_test.py` (R67): the real battery glyph with album-tinted colours keeps a white fill on the dark pill
  and a black one in light mode; it fails with the old guess.

## 1.1.0 - 2026-12-22

Sound comes to DynoShell: original ringtones, alarms, a timer and a stopwatch. Cards keep their round corners
everywhere, the workspace numbers sit in the middle again, and Settings > About now shows who makes DynoShell and
the project's badges. Old settings keep working; every new setting has a default.

### Added
- **About: the developer, the badges and what's new** (R65). **Settings > About > DynoShell** shows who makes
  DynoShell (**falaaaaaaafel**, with **Open profile**) and **DynoShell on GitHub** (**Open project**), the project's
  seven badges as on its front page (CI, License, Version, Status, Hyprland, Quickshell, Qt; drawn by DynoShell, so
  no internet is needed, and CI, License and Version open their GitHub page), and **What's new in 1.1.0** with
  **All releases**. Only the project's own GitHub pages can open (`AboutInfo.js`, unit tested). The developer is
  shown by GitHub name only.
- **Ringtones** (R63). New page **Settings > General > Ringtones** with four tabs. **Sounds:** six sound packs made
  for DynoShell by `scripts/make-tones.py` from maths (Glass, Wood, Bubbles, Bells, Kalimba, Aurora; 17 sounds each,
  in `assets/sounds/`, GPL like the rest), the ringtone volume, and every sound to hear. **Events:** a tone (or Off,
  or a file of your own) for notifications, reminders, alarms, the timer, the charger, low battery, volume changes,
  screenshots, lock and unlock, a wrong password, USB devices and a ready update; taps in the interface (off by
  default); a tone per app. **Alarms:** see below. **Quiet:** keep quiet in Do Not Disturb, while an app is full
  screen and in quiet hours; alarms, timers and reminders always ring. Sounds play with `pw-play` or `paplay`
  (pool of four, rate limited); the page says what to install when neither is there. USB devices are heard with
  `udevadm monitor` only while their events are on. Choosing a tone plays it once. New settings: `soundsEnabled`,
  `soundPack`, `soundVolume`, `soundEventsJson`, `soundAppTonesJson`, `soundUiClicks`, `soundDndMutes`,
  `soundQuietHours`, `soundQuietFrom`, `soundQuietTo`, `soundQuietFullscreen` (`SoundManager`, `Ringtones.js`).
- **Alarms** (R63). Alarms with a time, days (or once), a label and a tone, kept in `alarmsJson`. They ring on the
  Island with **Snooze** and **Stop**, also on the lock screen, starting soft and growing louder (`alarmRiseSeconds`,
  30 s), snooze for `alarmSnoozeMinutes` (9) and stop after `alarmRingMinutes` (10). One timer waits for the next
  alarm (at most an hour); an alarm missed during sleep rings on waking if at most ten minutes late; a one-off alarm
  turns itself off once it rang (`AlarmManager`, `Alarms.js`).
- **Timer and stopwatch** (R63). The Calendar has **Timer** and **Stopwatch** buttons that show their card in the
  reminders' place: timer presets from 1 minute to 1 hour, the time left with a bar, Pause, +1 min and Cancel; a
  stopwatch with laps. A **clock pill** right of the Island shows a running timer or stopwatch, a snoozed alarm, or
  a ringing one with Snooze and Stop; it ticks only while shown.

### Changed
- **Rounded cards everywhere** (R62). Cards inside popups looked square: their corner was the popup's corner less
  the gap, twice over, and could end at 4 px (or 0 in the Control Centre). Cards now keep at least 14 px and the
  rows, chips, keys and pictures inside them at least 10 px; where the matching-corner sum is rounder, it still wins.
  All popups, the Settings window and its pictures, and the lock screen use the same rule (`LayoutMath.nestedRadius`,
  `rowRadius`, `floorRadius`, unit tested).
- The static check's size budget is 11 MiB (was 10) to make room for the built-in sound packs (about 0.9 MiB).

### Fixed
- **Workspace numbers centred again.** The number in the workspace pill sat up to a pixel right of (and above) the
  middle of its circle. The box of the digits' ink was measured once, before the number's font size arrived, and was
  never measured again; the number was centred on that stale box. `CentredGlyphText` now measures again whenever its
  font changes, which also helps the workspace-switch number on the island. A leading "1" is nudged a quarter of its
  flag to the left so its stem sits in the middle like other digits. Circle sizes and the pill's spacing are
  unchanged (two-digit capsules now add 9 px of air to the true ink, the size they had). The harness checks that the
  ink box matches the font the number is drawn in, with 1, 11 and 12 focused.
- **Alarm days read through QML lists.** Days that went through a QML list arrived array-like and were dropped (the
  alarm read as Once), and the next ring time could not be worked out. Both read the list by its length now.
- **Release archives hold only the project's own files.** `scripts/package.sh` also packed files git does not hold;
  a stray folder (for example an old copy of the project with its own `.git`) went into the archive whole. It now
  packs only the files git holds, and never opens a folder on its own. The updater test puts a stray copy and a stray
  file next to the project and checks that neither is packed.

## 1.0.0 - 2026-12-22

The first 1.0 release. It contains everything made after the 0.4.0 release candidate (0.4.0 was never published):
reminders, a Calendar with moving world clocks, polished popups, one-click updates, new icons, a regrouped Settings
app, rich Settings pages, workspaces and privacy dots, the wallpaper and the lock screen.

### Added
- **Icon styles** (R61). New page **Settings > Look > Icons**. **Style** switches every DynoShell icon (the Island,
  popups, the lock screen and Settings; not the battery or the OS logo) between Lucide and 15 built-in open-source
  styles: Phosphor, Phosphor Light, Bold, Fill and Duotone, Material Rounded and Rounded Fill, Fluent and Fluent Fill,
  Tabler and Tabler Fill, Solar, Heroicons, Iconoir and Hugeicons, each card drawn in its own style. **Catalogue**
  lists all 155 icons with search; any one can use another style's drawing or a picture of your own (SVG or PNG,
  which keeps its colours unless you tint it). **Changed** lists them with **Put back**. The styles are packed in
  `assets/icon-styles/` (one file per style, about 800 KiB in all, made by `scripts/pack-icon-styles.py`) and only
  the files in use are read. Licences and the Solar attribution: `assets/icon-styles/LICENSES.txt` and `NOTICE`.
  New settings `iconStyle` (`lucide`) and `iconOverridesJson` (`{}`). The size budget of the static check is now
  10 MiB to make room for the styles.
- **App icon themes** (R61). The **App icons** tab picks an installed icon theme (from `~/.local/share/icons`,
  `~/.icons` and `/usr/share/icons`) for app icons in Spotlight, the tray and notifications; an app the theme has no
  icon for keeps its usual one. The chosen theme is listed once with one `find` when it changes; nothing polls. New
  setting `appIconTheme` (empty: the system's theme).
- **A user manual** (R58). [docs/MANUAL.md](docs/MANUAL.md) explains every part of DynoShell for people new to Linux:
  installing and updating, the Island, each popup, the lock screen, every Settings page with each option and its
  default, the command line, where files are kept, troubleshooting and a glossary, with pictures. The README gains a
  feature index that links into it, and its pictures were taken again from the current version.
- **Reminders** (R55). The Calendar popup keeps reminders: a title, notes, a date and time or all day (09:00),
  repeat (daily, weekly, monthly, yearly), an early alert (5, 15 or 60 minutes before) and a colour. At its time a
  normal notification appears with **Snooze 10 min** and **Done**. Reminders that fell due while the computer was off
  or asleep are shown once, together, at the next start or unlock. Kept in `~/.config/dynoshell/reminders.json`
  (profiles, imports and Reset never touch it). One timer waits for the next alert only; nothing polls.
- **Calendar popup redesigned** (R55). A larger time, a round **+** button for a new reminder, up to three coloured
  dots under each day that has reminders, the chosen day's reminders in a card (a ring to tick off one-off
  reminders, the time, repeat and first line of the notes; press a reminder to edit or delete it), and the world
  clocks as analog faces with a red second hand (light by day, dark by night there, with the city and the time
  difference). The clocks' one timer runs only while the popup is open. The add/edit form sits over the calendar:
  title, notes, date, all day, time (Up/Down change it by 5 minutes), repeat, alert and colour; Escape closes the
  form first. The popup's height now fits its content exactly, so the air above and below is the same.
- **Updates** (R54). New page **Settings > Updates** and the terminal command `dynoshell-update` (linked into
  `~/.local/bin` by the installer). It checks once a day a few seconds after login (skipped on a metered connection;
  can be turned off) or when you press **Check now**, downloads and verifies the new version in the background, runs
  its self-test (the static validation and, with Node.js, every unit test) and then waits: nothing installs without a
  click on **Update now** (restarts in about a second) or **At next login**, and never while the screen is locked or
  a full-screen app is open. A quiet dot on the System Dashboard's Settings button says an update is ready. **Stable
  releases** by default (the archive must match its published SHA-256; pre-releases count), or **Follow main** (git,
  forward only: a rewritten history is refused). Only github.com/falaaaaaaafel/dynoshell over HTTPS. Settings are
  backed up first; if the new version does not say it started fine within 30 seconds, the previous one comes back by
  itself with one notice and that version is not offered again. **Go back** offers the last 3 versions. The updater
  keeps its own copy of the source in `~/.local/share/dynoshell`; your clone is never touched. New settings
  `updateChannel` (`stable`) and `updateAutoCheck` (on); the installer now records the installed commit in `BUILD`.
- **Settings regrouped** (R54). The sidebar had a "System" group of eleven unrelated pages. It now has six groups
  by what you touch: **Look**, **DynoShell** (the parts of the shell), **Connections**, **Devices**, **General** and
  **This computer**, none with more than five pages. **Popups** is now a tab of **Island & Popups** (popups open
  from the Island) and **System Info** is the **This computer** tab of **About**: 22 pages instead of 24. No setting
  changed or moved its stored value; old links and search open the new place. A search result in a tab or group that
  has just opened now waits for the page to finish growing before it scrolls (it could stay at the top).
- **New icons** (R54). Every UI icon except the battery is redrawn in one clean, rounded outline style based on
  [Lucide](https://lucide.dev) (ISC licence): a 24-point grid, one line width of 1.75 and round ends and corners. The
  media buttons are filled. Each icon is now one white file that the shell tints for dark and light, so the separate
  light copies are gone. Control Centre toggles show an **off icon** while they are off (Wi-Fi, Bluetooth, sound, Do
  Not Disturb, Caffeine) and swap with one short fade when switched; with motion off the swap is instant. Hand-drawn
  marks (Play buttons in the Settings pictures, the tray menu tick, the close crosses) now use the same icons.
- **Settings clean-up, Accessibility, Windows and Keyboard round 2** (R53).
  - **One home for every option.** Options that were in two places now live in one; the old place shows a
    "… has moved to … →" link that opens the right page and tab. Lock options are all on **Lock Screen**; key repeat,
    cursor size, cursor hiding, Find my cursor, night light and sound balance moved to **Accessibility**. Long pages
    are split into tabs: **Island** (Layout, Idle, Around the Island), **Popups** (Distance, Width, Closing) and
    **Appearance** gains **Motion** and **Shadows** (the separate Animation and Shadow pages are gone; old links and
    search results open the new tabs).
  - **Accessibility page** (new, five tabs, each with a picture that acts a change out once): **Vision** (screen
    zoom with `cursor:zoom_factor`, a shortcut zoom level, keep the cursor centred, **Larger text** 100–130 % and
    **Bold text** for the Settings window, text contrast, interface font, cursor size and hiding, Find my cursor),
    **Colour & light** (colour filters: greyscale, invert, red-weak, green-weak and blue-weak correction through a
    Hyprland screen shader, and night light), **Hearing** (**Flash the Island for notifications**, balance),
    **Typing** (key repeat rate and delay) and **Motion** (reduced motion). New shortcut action and IPC call
    "Zoom the screen" (`qs ipc call pointer zoom`) toggles the zoom.
  - **Windows page** (new): **Look** (gaps, border, accent border, rounding, blur, shadow, dim, inactive opacity),
    **Layout & behaviour** (dwindle or master and their options, focus and floating behaviour), **Window rules**
    (pick an app and what happens: float, centre, a workspace, an opacity, pin, no blur; listed in words) and
    **Window animations** (style and speed). A mini desktop shows each change once. Only what you change is sent to
    Hyprland; **Use my config** removes it again and reloads Hyprland so your hyprland.lua decides.
  - **Keyboard round 2**: **Remap keys** with built-in XKB options: Caps Lock can also **swap with Escape** or act as
    **Backspace**; new **Alt and Super keys** (swap them, or Super acts as Ctrl) and **Ctrl keys** (swap Ctrl and Caps
    Lock, or left Alt and left Ctrl). A hand-written `ctrl:` or `altwin:` option in your config is kept. New tab
    **Test & practice**: a **key tester** picture (a held key lights up, a tested key keeps an outline, the last key's
    name, code and modifiers) and a **typing speed test** (English words, 30 or 60 seconds, words per minute and
    accuracy, the last 20 results kept and shown as a bar chart). The **Shortcuts** tab opens with a **cheat sheet**
    of every shortcut, DynoShell's and your Hyprland config's, colour-coded and named by source; hold Super, Shift,
    Ctrl or Alt (or tap the chips) to see only the shortcuts that use them.
  - **A picture on every Settings page.** Popups, Notifications, Control Centre, Lock Screen, Sound, System,
    Weather, Backup, About and the Appearance Motion and Shadows tabs now open with a small picture of what they set.
    Like the others it plays once when a setting changes (or on Play) and then rests; each picture is built only
    for its own page.
  - **Island**: no empty gap next to the media cover in the idle Island, and the waveform and workspace pills stay
    out of the opened module (they still hide while it is open).
  - New settings, all checked by the config schema, old configs keep working: `textScale` (1, 1–1.3), `boldText`
    (false), `visualAlert` (false), `typingResultsJson` ("[]", at most 4096 characters). Accessibility, window and
    remap choices are stored in the existing `inputOptionsJson` (only what was changed).
- **Mouse & Touchpad, much richer** (R52, round 1 of the input request). The page now has five tabs, and each opens
  with a picture (a mouse or touchpad beside a small screen) that acts a change out once and then rests; a Play
  button replays it. Nothing moves while the page is only looked at.
  - **Mouse**: speed, acceleration, focus, scroll speed, natural scrolling and left-handed, grouped, plus **Each mouse**:
    every connected mouse (read with `hyprctl -j devices` when the tab opens) can have **its own settings** (speed,
    acceleration, scroll speed, natural scrolling, left-handed) through Hyprland's `hl.device`.
  - **Touchpad**: the old options plus **Drag lock**, **Two- and three-finger taps** (which one right-clicks),
    **Three-finger drag**, and **Each touchpad** with its own settings.
  - **Gestures** (all off until chosen): **Swipe left or right** switches workspace, **Swipe up** / **Swipe down** open
    the Control Centre, Spotlight, the dashboard or notifications, or show the scratchpad, fullscreen or float a
    window; **Pinch** zooms the screen live, fullscreens or floats; three or four fingers. **Fine-tuning**: swipe
    distance, how far a swipe must go, flick speed, invert, new workspace at the end, swipe past several. A gesture
    that clashes with one in your own hyprland.lua is reported with what to do.
  - **Cursor**: **Cursor size** (applied at once with `hyprctl setcursor`), **Theme**: every installed cursor theme as
    a card showing the theme's own arrow (read from its XCursor file, once, when the tab opens), **Hide the cursor
    while typing**, **Hide when not moved**, and **Find my cursor**: the cursor grows for a moment. It is a new
    shortcut action ("Find my cursor") and `qs ipc call pointer find`; there is no shake detection and nothing polls.
  - **Test**: a mouse picture lights each button while held (left, middle, right, back, forward) and counts presses,
    a second click says whether it was quick enough for a double-click, the wheel fills a scroll meter, and the pointer
    leaves a short fading trail in the box.
  - All new choices are stored in the existing `inputOptionsJson` preference (only what was changed; older values stay
    valid) and written to `input-options.lua` (gestures wrapped in `pcall`, device and cursor lines included).
- **Connections pages, richer** (R51, Settings batch 2). Each page opens with a status card that shows the state at
  a glance and only animates when the state changes:
  - **Wi-Fi**: the network in use with its signal bars, security, saved and nearby counts. New **Sort networks**
    (strongest first or A to Z, `wifiSortOrder`, "signal") and **Hide weak networks** (new networks under 25 %,
    `wifiHideWeak`, off); saved networks always show, and a note counts what is hidden.
  - **Bluetooth**: now in two tabs. Devices: connected devices and the first battery in the card, and **Hide devices
    without a name** (`bluetoothHideUnnamed`, off) for address-only phones, watches and beacons. Adapter: the name and
    id (such as hci0), **Visible to other devices**, **Visible for** (1, 3, 5, 10 minutes or until switched off) and
    **Allow pairing requests**, read from and written to BlueZ.
  - **Network**: an Overview tab (Online / Offline card with what carries the connection, and **Check the internet
    connection**, NetworkManager's own check) and a **Saved connections** tab: every profile NetworkManager keeps
    (except loopback), the ones in use first, filtered by kind with counts, with Details and Remove (asks first, and
    warns when the connection is in use).
  - **VPN**: Connections and **Add a VPN** tabs; the card names the active VPN. The Add tab lists the `.conf` and
    `.ovpn` files in your Downloads folder (read only while that tab is open) and **Use this file** fills in the form.
- **Waveform pill** (R50): the music waveform now has its own small pill right of the resting Island; the
  notification pill moves right of it. The bars move only while music plays and the pill is shown, and a click opens
  the Control Centre. The idle Island keeps the round cover on its left and gets narrower. Settings > Island >
  **Waveform pill** turns it off (`waveformPillEnabled`, on).
- **Settings > Island > Around the Island** (R50): a live preview of the Island and its pills, and switches for the
  **system tray**, the **workspace pill**, the **number on workspace switch**, the **microphone and recording dots**
  and the **charging sign**. Each part slides in or out of the preview as it is switched.
- **Settings > Appearance** (R50): **Interface font** (every installed font, with a sample), **Outline around
  surfaces** and its **width**.
- **Settings > Popups** (R50): a **gap for the other popups** (calendar, weather, notifications, Control Centre,
  power, keyboard), the **widths of the notification centre, calendar and weather**, and the **close delay** after
  the pointer leaves the open Island.
- **Settings > Wallpaper** (R50): **Shuffle** for the slideshow (never the same picture twice in a row) and **Pause
  on battery**.
- New settings, all checked by the config schema, old configs keep working: `waveformPillEnabled` (true),
  `workspacePillEnabled` (true), `workspaceBadgeEnabled` (true), `systemTrayEnabled` (true), `privacyDotsEnabled`
  (true), `chargeIndicatorEnabled` (true), `interfaceFont` ("" = system font), `surfaceOutlineEnabled` (false),
  `surfaceOutlineWidth` (1), `moduleCloseDelay` (450 ms), `popupGap` (12), `notificationsPopupWidth` (400),
  `calendarPopupWidth` (360), `weatherPopupWidth` (360), `wallpaperShuffle` (false), `wallpaperPauseOnBattery`
  (false). The defaults keep the old look.
- **Workspace pill**: the workspaces have their own small pill left of the resting Island (the focused one as its
  number, the others as dots; click one to switch). It shows with two or more workspaces and fades out while the
  pill module is open, which shows the same workspaces. The system tray moves left of it.
- **README**: many more screenshots (calendar, workspaces, tray menu, lock screen and seven Settings pages, in
  light and dark), and a refreshed feature list.
- **Tabs in Settings**: pages with many settings (Sound, Display, Keyboard, Notifications, Appearance, Wi-Fi,
  Mouse & Touchpad, Wallpaper, Date & Time, Power) have tabs under the title. Search opens the right tab, each page
  remembers its tab, and Ctrl+1 to Ctrl+9 switch tabs.
- **Settings > Date & Time**, much richer:
  - **Clock**: 12- or 24-hour time, the separator, **Show seconds** (the Island's clock then ticks every second), and
    a live preview.
  - **Date & calendar**: nine **date styles** for the Island, the week starting on Monday or Sunday, **week numbers**,
    and **world clocks under the calendar**.
  - **System time**: the time zone (search a city and press Use), **Set the time automatically**, and setting the
    date and time by hand. These use `timedatectl`; your polkit agent asks for the password.
  - **World clocks**: up to six cities with their time, the difference to yours and the day; move and remove them.
- **Settings > Power**, much richer (everything new is off by default):
  - **Battery**: the charge in large, the details, and the batteries of other devices (mouse, keyboard, headphones).
  - **Power mode**: **Power saver on battery** and **Power saver below** a level; the previous mode comes back when
    the charger is plugged in, and a mode you pick by hand is kept.
  - **Notices**: a **low battery notice** (and another one at 5 %), a **fully charged notice**, and a test button.
    They use `notify-send`.
  - **When idle**: **lock the screen**, **turn the screens off** and **go to sleep** after a chosen time,
    **sleep only on battery**, and **lock before sleep** (also for Sleep in the Control Centre). Video players that
    keep the screen awake are respected, and nothing happens while Keep awake is on. A banner warns when hypridle
    also runs.
- New settings, all checked by the config schema, old configs keep working: `clockHourFormat` ("24"),
  `clockShowSeconds` (false), `dateStyle` ("short"), `calendarFirstDay` ("monday"), `calendarWeekNumbers` (false),
  `calendarWorldClocks` (true), `worldClocksJson` ("[]"), `powerSaverOnBattery` (false), `powerSaverBelow` (0),
  `batteryLowNotice` (false), `batteryLowLevel` (15), `batteryFullNotice` (false), `idleLockMinutes` (0),
  `idleScreensOffMinutes` (0), `idleSleepMinutes` (0), `idleSleepOnBatteryOnly` (true), `lockBeforeSleep` (false).
- **Wallpaper parallax** (Settings > Wallpaper > Parallax, off by default): the picture is a little larger than the
  screen and slides when you switch workspace: workspace 1 shows one end, the last one the other end. Each display
  follows its own workspace; a special workspace (scratchpad) keeps the place. **Slide distance** (2 to 30 %),
  **Workspaces across the picture** (2 to 20) and **Slide direction** (sideways or up and down). Light on the
  computer: it moves only when Hyprland reports a workspace change (no timer, no polling), with one short animation,
  and decodes the picture at most 30 % larger. New settings: `wallpaperParallax` (false), `wallpaperParallaxAmount`
  (10), `wallpaperParallaxWorkspaces` (10), `wallpaperParallaxDirection` ("horizontal").
- **Settings > Wallpaper** (new page, off by default): DynoShell can draw the wallpaper itself, behind every window,
  on every display. A preview, the pictures of a folder as thumbnails (click one to use it), a picture file path,
  one picture for every display or a different one per display, **Picture position** (fill, fit, stretch, centre,
  tile), a background colour, **Dim the wallpaper** and a **slideshow** (every 5 minutes to every day). A new picture
  fades in over the old one. When another wallpaper program also draws (swww, awww, hyprpaper, swaybg, mpvpaper,
  wpaperd), a banner says so and **Stop** ends it; remove its line from `hyprland.lua` so it does not come back.
  Light on the computer: the picture is decoded once, at the screen's size, and then costs nothing; no timer runs
  unless the slideshow is on; while the wallpaper is off there is no window at all.
- **Settings > Sound** (was *Sound & Display*), much richer:
  - **No sound / "Dummy Output"**: when only PipeWire's Dummy Output is left, a banner says why (the sound card is
    turned off, the sound service is not running, no driver found...) and one button fixes it (turns the card on, or
    restarts PipeWire, WirePlumber and pipewire-pulse). **Restart the sound system** is also under Troubleshooting.
  - **Output port** and **Input port** (speakers or headphones, internal or headset microphone), **Balance**
    (left/right), **Play a test sound**, **Test the microphone** (records 3 seconds, plays them back, then deletes
    the recording).
  - Each app can be moved to another output (**Play … on**), and each **sound card's profile** can be chosen.
- **Settings > Display** (new page, split from Sound):
  - An **arrangement** picture of the displays; drag one to move it (it snaps to the others' edges).
  - For each display: **resolution**, **refresh rate**, **scale**, **rotation**, **variable refresh rate**,
    **10-bit colour**, **mirror**, turn it off or on, and reset it. A risky change asks *Keep these settings?* and goes
    back by itself after 15 seconds without an answer. Kept settings are applied again when DynoShell starts and
    after Hyprland reloads its config, and are written to `~/.config/dynoshell/monitors.lua` (add
    `pcall(dofile, "<that path>")` to your `hyprland.lua` if you want Hyprland itself to use them at login; DynoShell
    never edits `hyprland.lua`).
  - **Screen brightness** moved here.
  - **Night light** (needs `hyprsunset`): warmth from 1500 K to 6500 K, always or on a schedule. If you already run
    hyprsunset, DynoShell steers it instead of starting a second one. Nothing runs while it is off.
- New settings, all checked by the config schema, old configs keep working: `displaySettingsJson` ("{}"),
  `nightLightEnabled` (false), `nightLightMode` ("always"), `nightLightFrom` ("20:00"), `nightLightTo` ("07:00"),
  `nightLightTemperature` (4000), `wallpaperEnabled` (false), `wallpaperPath` (""), `wallpaperFolder` (""),
  `wallpaperFill` ("fill"), `wallpaperColor` ("#101014"), `wallpaperSlideshowMinutes` (0), `wallpaperDim` (0),
  `wallpaperPerMonitorJson` ("{}"). The two per-display ones are not saved in profiles.
- Settings > Keyboard is now the system's **language centre**, in six parts:
  - **Input languages**: the layouts you type with, now with their **variants** (every language has several: QWERTY
    or AZERTY, phonetic, Dvorak, without accent keys...). A **picture of the keyboard** shows what every key types on
    the plain, Shift, AltGr and Shift+AltGr levels, read from the system's own layout files; accent keys ("dead
    keys", press them then a letter) are marked, small corner characters show Shift and AltGr, the pointer over a
    key shows everything it types, a click copies its character, and it switches between the ANSI and ISO keyboard
    shapes, with a short animation. **Layout variant** replaces a layout by one of its variants, and a **search over
    every layout the system knows** (about 590 on a usual system) finds one by language, country or name; a result
    can be tried in the picture before it is added. Without the system's list the old short dropdown is shown.
  - **Input methods** (fcitx5), for languages typed through a converter (Chinese, Japanese, Korean, Vietnamese...):
    whether fcitx5 runs and which method is in use, its list of input methods (reorder by dragging, remove, add one
    of the installed ones), turn it on or off, open fcitx5's own settings, or start fcitx5 when it is not running.
    It talks to fcitx5 over D-Bus (`busctl --user`) only while the page is open.
  - **System language and region**: the language of apps and the formats of dates, times, numbers, money,
    measurements and paper (`localectl`), with a live preview of the formats. Changing them asks for the
    administrator password through your polkit agent (DynoShell never sees it); apps change after the next login.
  - **Layout tools**: the switch shortcut, **Remember the layout for each window** (each window keeps the layout you
    last typed in it, from Hyprland's events; off by default) and **Layout on the Island** (icon and code, code
    only, or icon only). The Island's layout code now bumps briefly when the layout changes.
  - **Typing**: repeat rate and delay, Num Lock, Caps Lock, and a **Try your keyboard** field.
  - **Typing helpers**: the Compose key with examples of what it makes, a **special character picker** (accented
    letters, currency, punctuation, maths, arrows, Greek, symbols; search by name, click to copy), and the installed
    **spell checking** dictionaries, with a note naming the languages of your layouts that have none.
- New settings `keyboardLayoutPerWindow` (false) and `keyboardIndicatorStyle` ("both"), both checked by the config
  schema; old configs keep working.
- Settings > Bluetooth: a Details button on every paired device. It shows the kind of device (headset, keyboard,
  mouse...), its address, model name, battery, pairing and adapter, and lets you rename the device, let it connect by
  itself (trusted), let it wake the computer, or block it. Changes go to BlueZ through Quickshell.
- Privacy dots on the island, at rest and in the open pill module:
  - a red, glowing dot that blinks slowly, left of the OS logo, only while an app records from a microphone. It
    follows `pactl subscribe` events (no polling) and ignores apps that only read what the speakers play (audio
    visualisers). Without `pactl` the dot stays hidden and the reason is logged once.
  - an orange, glowing dot that blinks slowly, at the right end, only while DynoShell's screen recorder is running.
    Recorders started outside DynoShell (OBS, wf-recorder) are not detected.
- Workspaces in the pill module, between the OS logo and the clock: every workspace that holds a window, the focused
  one as its number in an accent capsule and the others as dots (click a dot to switch). An empty workspace is left
  out even when it is focused, and the indicator is hidden when there is only one workspace to show. When you switch
  workspace, the resting island turns into a circle with the workspace number for a moment. Everything comes from
  Quickshell's Hyprland connection (events, no polling); special workspaces (scratchpads) are ignored.
- Tray icon menus are drawn by DynoShell in the shell's own colours, font, rounded corners and shadow (light and dark),
  instead of the toolkit's plain menu. Check boxes and radio buttons use the accent colour, a submenu opens in place
  with a Back row, and a click outside or opening a popup closes the menu.
- A more colourful and graphical System Information dashboard: every metric has its own colour (memory blue,
  storage teal, CPU orange, download violet, upload pink; a colour-blind-checked palette in light and dark), each card
  is tinted with it, rings are thicker with a tinted track, charts fade from the colour to nothing, and the network
  chart has colour dots for download and upload. The hardware chips gained small graphics: the CPU temperature as a
  bar in the status colour (green, amber, red), swap as a bar, and the three load averages as bars against the
  number of threads. Battery uses the status colours. The layout and sizes did not change.

- Settings window redesign, modelled on GNOME Settings: the rows of each group now sit on rounded cards with thin
  lines between them, group headings are bolder, and the page title and its one-line description are centred in a
  header above the page. New keyboard shortcuts: Ctrl+F jumps to the search box, Ctrl+Page Down / Ctrl+Tab opens the
  next page in the sidebar and Ctrl+Page Up / Ctrl+Shift+Tab the previous one. Every page starts at the top.
- Settings > Sound & Display can now choose the **output device** (speakers, headphones, a monitor) and the **input
  device** (microphone) from dropdowns, set the **microphone volume** and **mute the microphone**, and shows an
  **Apps** list with a volume slider and a mute button for every app that is playing sound. It uses `pactl`
  (PipeWire's pipewire-pulse or PulseAudio 16 and newer), only while the page is open, and follows its events instead
  of polling. With an older `pactl`, or none, the page says why.
- Settings > Appearance has **over 60 accent themes** in eight colour families (Classic, Blue, Cyan and teal, Green,
  Yellow and orange, Red and pink, Purple, Neutral and earth), shown as round swatches with the name of the theme
  under the pointer. The new themes are built from one hue each in a perceptual colour space (OKLCH), so every one
  has readable text in dark and light mode; a test checks the contrast of every theme with every option. Also new:
  - **Custom colour**: type any `#RRGGBB` colour, or turn the **Custom colour hue** slider, and DynoShell builds a
    readable theme from it (a very dark or very light colour works too). **Surprise me** picks a random theme.
  - **Surface tint** (None, Subtle, Strong): mixes a little of the accent into the backgrounds and outlines.
  - **Text contrast** (Standard, High): stronger text, secondary text and outlines.
  - **Dark surfaces** (Black, Graphite): graphite is a softer dark grey; black stays the default.
  All four are new preferences with defaults that keep the current look; an invalid value in the settings file falls
  back to the default.

### Fixed

- **Tray menus ran off the screen (R58).** A long menu, such as a list of
  68 updates, now stops at 12 rows and scrolls.
- **Smart edge fades everywhere a list scrolls (R58).** Spotlight's results
  and category chips, Clipboard, Emoji, the layout picker, the Control
  Centre device list, the tray menu, Calendar reminders and the Settings
  sidebar, pages and tab bar dissolve only at the edge with more content,
  and the fade grows as you scroll. It is an alpha mask, so it matches any
  colour behind it; the old painted strips showed a hard band on tinted
  panels. A Spotlight result picked with the arrow keys never sits under a
  fade.
- **Settings > Wi-Fi and Bluetooth said "Looking..." forever (R57).** The
  scan followed the system's own flag, so BlueZ restarting discovery for a
  moment cancelled its 25-second limit, and another app's scan counted as
  ours. A scan is now the shell's own session: it ends after the limit, on
  Stop, or when the radio goes off or away.
- **The volume HUD popped up at every login (R57).** After a cold boot or a
  reboot, PipeWire answered later than the shell's 3-second start window, and
  its first reading (0 % to your real volume) counted as a change. Readings
  are now compared once per event-loop turn, and the sound output carries a
  device generation: a reading within 1.5 s of the volume coming online or of
  the output switching (headphones, Bluetooth, a new default) is a new
  baseline, not a change. The HUD still shows for volume keys, sliders, mute
  and brightness keys. Tested on the real managers with a fake PipeWire
  (`tests/harness/idle_hud_test.py`).
- **The HUD's look (R57).** A 1-3 % level drew a squashed sliver (now a round
  dot), "Muted" could crowd the bar, and the digits wobbled while changing
  (now same-width digits).
- **Dialogs dimmed a square box (R57).** The dim behind the Shut down,
  Restart, Log out, Wi-Fi password, Forget network and screen recording
  questions covered only the popup's clipped area, short of the island's
  rounded edges. It now covers the whole island with its own corners.
- **Hover trails in menus (R57).** Sweeping down the tray menu or the
  keyboard layout list left two or three half-lit rows behind the pointer;
  the highlight now follows the pointer at once. Tabs and icon buttons fade
  from a clear copy of their hover colour instead of transparent black, which
  dipped darker on the way.
- **The Calendar's + button closed the Calendar (R56).** Opening the reminder
  form gives it the keyboard, and Hyprland ends DynoShell's input grab when a
  panel takes the keyboard. DynoShell read that as a click outside and closed
  the popup. The grab is now set up again after DynoShell's own switch, so the
  form opens. The same fix covers Spotlight, the Input popup and the Wi-Fi
  password box. A real click outside still closes every popup.
- **A new reminder after 23:00 could not be added.** The form suggested 23:00
  when it was already later. It now suggests the next five minutes, or 00:00
  tomorrow from 23:55, and a day in the past starts today.
- **Settings search on a slow computer** (R55). A search result inside another tab gave up scrolling after about
  0.6 s while the tab was still being laid out, so the page stayed at the top. It now keeps trying for up to 3 s.
- **Calendar day title** (R55). Picking a day further ahead read "Tomorrow, 25 December"; only the day after today
  says Tomorrow now (and only the day before says Yesterday).
- **Whole-shell bug audit** (R53), each with a test:
  - **Display**: a change that asks "Keep these settings?" is stored only after **Keep**; Revert or the time running
    out no longer leaves it in the saved file. Your own `monitors.lua` lines are read again after a reload.
  - **Keyboard options**: reading Hyprland's `kb_options` copes with an empty answer and gives up after a timeout
    instead of waiting forever.
  - **Settings profiles and backups** no longer copy the profile list into themselves and refuse a file that is too
    large; settings are not written while a blocking error is shown.
  - **Brightness** follows changes made outside DynoShell through udev events instead of reading only on open.
  - **System actions and night light**: a program that cannot start (for example a missing `hyprsunset`) is now
    reported instead of leaving the button waiting.
  - **Power**: the battery pill and its module wait for UPower to be ready and for a battery to exist.
  - **Weather** gives up after a timeout; the **waveform** follows low-resource mode; the **media card** tint, the
    **workspace** labels with emoji, the **level sliders'** mouse wheel, **Calendar > Today** and the **cover art**
    size were corrected.
- **CI icon tint test** (R50): the GitHub runner now installs the X11 libraries (`libxcb-cursor0` and related)
  that Qt needs to open a window under Xvfb, so the icon tint pixel test runs there instead of failing to start.
- **Workspace switch number** (R50): the number now sits exactly in the middle of the circle at any display scale
  (it was rounded to whole pixels, which at 1.25 put it up to half a pixel off), and two digits get a capsule
  instead of a crowded circle. The pop-in is a short ease-out instead of an overshoot.
- **Tinted icons showed washed-out colours** (R50): an icon tinted with a colour (the notification bell in the accent,
  for example) came out much paler, e.g. orange as pale yellow. Qt's `MultiEffect` brightens before it colours and
  does not clamp, so the old "brightness 1" doubled white icons. Icons now come out in exactly the tint colour; a new
  OpenGL pixel test checks 20 glyph and tint colours.
- **DynoShell crashed when the display scale changed** (Quickshell closed with "Aborted"), and then at every start
  while the screen kept a fractional scale such as 1.25 or 1.6. Not Hyprland and not a version problem: when the
  scale changes, Qt reloads every picture at the new sharpness while it goes through the window's items. The
  icon tint switched itself off while its picture reloaded, which deleted the tint effect in the middle of that
  walk, and Qt then used the deleted effect. The tint now depends only on whether it is wanted. This was in every
  version up to now.
- **Tray menus: a submenu opened empty** (for example an update tool's "All", "Packages" or "Flatpak" entries showed
  only the back row). Quickshell drops an app's menu, submenus included, when nothing holds it any more; opening a
  submenu moved the only holder into the submenu, so its rows were gone. The top menu is now held while the menu is
  open.
- **Popups looked broken while closing**: the island shrank around a popup whose content stayed fully visible, so the
  shrinking edge cut through the cards (for example the Control Centre's Wi-Fi and media cards). The content now
  fades out and lifts a little in 90 ms at the start of the close, before the edge reaches it. All popups; with
  animations off it goes at once.
- The microphone and recording dots no longer blink on the surface that is hidden (the idle Island while the pill
  module is open, and the other way round).
- **Uneven spacing in two kinds of Settings rows with some fonts** (and the failing CI check since R43): an app's
  row on Sound > Apps with the "Play ... on" choice under it, and a Wi-Fi network row with a note under it (an
  enterprise network). The space above followed the font while the space below was fixed, so with fonts such as
  DejaVu Sans the row had 9 px above and 7 px below. The space below now matches the space above with any font.
- **About 12 % CPU while the charger is plugged in**: the charging bolt or dot next to the Island's clock blinked
  with a smooth fade that redrew the Island on every screen refresh (60 times a second), for as long as the charger
  was in. It now blinks the same way, drawn in steps 10 times a second, so it costs about a sixth.
- **Hover on the Settings tabs could not be seen**: the hover colour was almost the same as the tab bar (in the
  default dark theme `#25272A` on `#25272B`). It is now drawn from the tab bar's own colour and shows in every
  theme, light and dark.
- **Settings > Wallpaper did not find the pictures of a folder that exists**: only pictures directly in the folder
  were read, so pictures in folders inside it, or in a linked folder, were missed; and the empty field's example
  looked like a chosen folder. Pictures are now found up to four folders deep (links followed, hidden folders such
  as `.thumbnails` skipped, at most 2000), and when no folder is set DynoShell finds your wallpaper folder itself
  (for example `~/Pictures/Wallpapers`) and fills it in.

### Changed
- **A calm sky in the Weather popup** (R60). The cartoon pictures in the Weather popup's top card are gone. In their
  place is a soft sky gradient for the weather and time of day (a low sun glow, haze bands, fine rain or snow that
  fades out before the text), drawn in OKLCH so white text keeps its contrast (checked by a unit test for every
  weather, by day and by night). It settles in once when the popup opens, then stays still. The temperature is
  larger and lighter.
- **Evenly spaced side pills** (R59). The workspace, waveform and tray pills now follow one rule: the first and
  last item sit centred on the pill's round ends, and the air between items equals the air above and below them.
  The workspace pill shows a 20 px circle with 5 px of air all round, its dots 5 px apart (each dot is still easy
  to click); the tray icons are 7 px apart with 7 px of end air; the waveform has 7.5 px at its ends. A new
  `LayoutMath.concentricRow` does the sums, and the test harness measures the ends and gaps of all three pills.
- **Matching corners** (R59). Cards and rows inside a rounded popup or panel now have corners that follow the
  outer corner (its radius less the gap, at least 4 px), in the popups, Settings and the lock screen. Wallpaper
  thumbnails and the preview have rounded corners, and the switch knob has the same air at its ends as above it.
- **Colourful popup headers** (R56). The popups get a coloured header card in your accent: a gradient lit from the
  top left, a second hue glowing in the far corner and a thin light rim. The colours are worked out in OKLCH, so
  every one of the 138 accents gives a header where white text keeps at least 4.6:1 contrast, the light end leans
  warm and the shaded end cool, and a grey accent stays a calm slate (checked by a unit test over every palette).
  Drawn once; nothing animates in the background.
  - **Calendar**: the time, the date, and the ISO week and day of the year ("Week 51 · Day 352 of 365") on the card,
    with a white **+** button. The chosen day wears the card's gradient; today has an accent ring and an accent
    number that stays readable on every palette.
  - **Weather**: each day's range bar runs from the colour of its low to the colour of its high (blue when it
    freezes, green when mild, orange when warm, red when hot, all equally bright). Loading and errors show a
    coloured card with **Try again** and a hint.
  - **Power**: a battery gauge (a 270° ring) with the level, the state and the time left on the card; the chosen
    mode wears the card's gradient; rate, health and energy in one tidy card below.
  - **Input**: the active layout is the card, its code on a frosted key cap; each layout in the list has its code
    on a badge in its own hue from your accent's family.
  - **Control Centre**: with nothing playing (or no cover art), the media card is the coloured card with white
    controls; with cover art it keeps the blurred art.
  - **Spotlight**: with no results, a coloured card says what to type and shows `> ls` (run) and `12*4`
    (calculate) as chips.
  - **Notifications**: the header is the card, with **Clear all** as a white chip; "No notifications" gets a tick.
- **Settings pictures** (R56). Every picture at the top of a Settings page (and the Wi-Fi, Pointer, Windows,
  Accessibility and Island pictures) sits on a backdrop washed with your accent and lit by soft glows in its
  neighbouring hues, placed on a golden-ratio lattice so they spread evenly at any size. The parts are coloured too:
  gradients from the popup headers and a hue from your accent's family for each tile, meter and sound wave. A
  picture acts itself out once when its page opens or a setting changes, on a critically damped spring (no
  overshoot), and then rests: nothing moves or redraws in the background.
- **Popups polished** (R55). Every popup was checked in dark and light themes at scale 1 and 1.25:
  - No popup text is smaller than 11 px any more (some labels were 8 to 10 px).
  - **Spotlight**: the empty state says what to do ("Start typing to find an app", and how to run a command or
    calculate). The placeholder fits. Categories are a scrolling row of pills sized to their names (long names were
    cut), with a soft edge while more are hidden.
  - **Control Centre**: the Wi-Fi and Bluetooth tiles are compact (68 px instead of 112) with a round icon badge and a
    clear status line, so no tile is half empty.
  - **Input**: the check mark of the active layout sits at the right edge; the footer only shows a message when there
    is one.
  - **Power**: the popup fits its content (no empty strip at the bottom); the header no longer repeats the selected mode.
  - **Dashboard**: the uptime badge reads "Up 3d 4h" or "Uptime unknown" (was "up Unavailable").
  - **Weather**: when the forecast cannot load, the popup shows a cloud, "Weather unavailable", the reason and a
    **Try again** button.
- **Lighter microphone and recording dots**: they blink in steps 10 times a second, like the charging bolt and dot
  since R46, instead of redrawing the Island on every screen refresh for as long as a call or a recording lasts. The
  blink itself (shared by all four indicators) is now one small component, `StepBlink`.
- **Smaller battery glyph in the pill module**; the number in it keeps its size (it only shrinks for "100" while
  charging, so it still fits next to the bolt).
- Code: the eight island popups share one `PopupViewport` (position, clip, close fade) instead of eight copies;
  `IslandPopupLayer.qml` went from 550 to about 380 lines. Three unused properties removed.
- Workspaces in the pill module: the circle behind the focused workspace's number is smaller while the number keeps
  its size, and the number sits exactly in the middle of it (its own ink decides the rounding).
- Control Centre media card: the artwork, the title and the controls share one centre line and the same space on all
  sides, also while media plays.
- Settings dropdowns (OS logo and every other one): scrolling the open list with the mouse wheel no longer closes it
  at its ends, the arrow keys move a keyboard cursor that stays in view (also Page Up/Down, Home, End and typing the
  first letters), hovering only highlights and no longer moves the list or the cursor, and Enter picks the cursor's
  row.
- Settings: every row sits in its card with the same space above and below (sliders, text fields, choices, lists,
  information rows, the hotspot and hidden-network forms), the Shortcuts list no longer gets one huge card around it,
  and buttons with an icon centre the icon and the words together (the icon could overlap the words).
- Settings > Keyboard shortcuts no longer clash with other shortcuts while you set them:
  - while a shortcut field listens for keys, DynoShell pauses Hyprland's own shortcuts (it switches Hyprland to an
    empty key mode, a "submap"), so keys such as SUPER+Q or SUPER+L reach the field instead of closing a window or
    locking the screen. The field says "Hyprland shortcuts are paused". The pause ends when a shortcut is taken, on
    Escape, when the field loses focus or Settings closes, after 25 seconds, after a Hyprland config reload, and, as
    a last resort if DynoShell stops, Hyprland ends it by itself after 30 seconds (Escape also always works).
  - a shortcut that another DynoShell action already uses is no longer just refused: DynoShell asks "Move it to ...?"
    with **Use it anyway** and **Cancel**.
  - a shortcut that your own Hyprland config already uses (read with `hyprctl -j binds`) is no longer taken silently:
    DynoShell names the Hyprland shortcut and asks first. **Use suggested** skips such keys. The same question appears
    for the lock shortcut in Settings > Lock Screen.
  - DynoShell's own Hyprland binds now carry a description ("DynoShell: Spotlight"), so `hyprctl binds` shows which
    are DynoShell's.
- Settings controls:
  - long lists of choices are now **dropdown menus** instead of a row or grid of buttons: the operating system logo
    (with each logo in the list), Add a layout, Caps Lock key, Compose key, Switch layout with, wind speed and the
    other choices with more than three options. The list opens over the page, scrolls with soft fading edges when it
    is long, and works with the keyboard (Up/Down change the value; in the open list Enter picks and Escape closes
    it without closing Settings).
  - advanced settings are folded into **groups that open with a click** (Island > Fine-tuning, Shadows > Shape and
    position, Mouse & Touchpad > More touchpad options). Searching for a setting inside a folded group opens it.
  - keyboard layouts are reordered by **dragging the grip** (the dotted handle) or with **up and down arrow buttons**,
    instead of a menu with Move up / Move down; the other rows slide apart to show where a dragged layout will land,
    and a remove button sits next to the arrows. A drag is written in one change.
  - many more icons: almost every row has a small coloured icon tile, group headings and buttons have icons, short
    choices show an icon in each button (Dark/Light, motion presets), and the chosen accent colour has a check mark.
    The look of the window is otherwise unchanged.
- Workspaces: the number in the pill module is smaller, and the circle the island turns into when you switch is as
  tall as the resting island (it was a quarter taller). Both numbers are centred by the shape of the digits, not by the
  font's line box, so they sit in the middle with any font.
- Notifications live inside the island now, in the same style as the other popups:
  - a new notification turns the resting island into a card (application icon, name, title, text, up to two action
    buttons and a close button) that shrinks back into the island when it goes. A click on the card opens the
    notification centre. No banner appears while the island is open.
  - the notification centre opens out of the island like the Control Centre (click the notification pill, or
    `qs ipc call island toggle notifications`, which can also get a keyboard shortcut in Settings > Keyboard). It shows
    the count, a Clear all button, and the notifications grouped by application on rounded cards with their actions;
    the first action is highlighted. It grows with the list and scrolls past a maximum height with soft edges. With
    nothing to show it says so.
  - the separate full-screen notification window is gone.
- Battery icon: shorter, and the terminal (the nub on the right) is a separate piece with a small gap. It fills only
  at 100 %.
- Smoother rounded corners: the cover on the island and in the Control Centre media card, the blurred media
  background, the weather picture and the lock screen avatar no longer show stair-stepped edges or a light fringe
  (the masks now turn their soft edge into coverage; same single pass, no extra cost). The network and CPU charts in
  the dashboard follow the card's rounded bottom corners instead of filling a square corner.

## 0.4.0 - 2026-12-19

First stable release. It adds a macOS-style lock screen (on by default) whose padlock pill grows out of the island,
fixes Wi-Fi details races, and adds two new test layers: one starts the real `shell.qml` with stand-ins for
Quickshell, and one lints every component against the shell's own types. Settings files from 0.3.0-beta.1 stay
valid. See `docs/RELEASE_REPORT.md` for exactly what was tested and at which level.

**Needs:** Quickshell 0.3.x built with its default PAM, session-lock and screencopy options (they are on unless a
package turned them off). Without them, turn the lock screen off in Settings to use `hyprlock`.

### Fixed (R39)
- Settings > Wi-Fi: Hide details left a large empty space (about 1000 px) under the network. Two Qt behaviours
  together: a switched-off Loader keeps its last height, and a Column keeps its last height once none of its items is
  visible. Closed panels are now hidden, and list rows measure only what is visible. The same fix applies to VPN and
  Ethernet details and to the hidden-network and hotspot panels.

### Changed (R38)
- Thinner system icons: every line icon (Control Centre, Settings, lock screen, input, power, weather) is drawn with a
  thinner line (1.7-1.8 px became 1.35-1.4 px on the 24 px grid), and the icons that were filled outlines (restart,
  search, clear all, chevron, volume) were inset by the same amount.
- The cover over the island in the desktop copy now fades in only once the blur is strong enough to soften its edges:
  in the lock animation it showed as a hard-edged box around the island for a frame or two.
- README: an "Update" section. `git pull` alone does not change the installed copy that `qs -c dynoshell` runs; the
  installer has to run again. (The R37 screen recording was made with the R36 install for this reason.)

### Fixed (R37, from a screen recording of R36)
- The screen still flickered when locking: one black frame. Hyprland treats the session as locked once every lock
  surface has drawn a frame and then draws black under it; the lock surface's own copy of the desktop arrived one
  frame later. DynoShell now takes a picture of every screen just before it locks (inside its own top-bar window,
  never visible) and the lock surface draws that picture from its very first frame. If the picture cannot be taken
  within 0.6 s, or cannot be shown, the lock surface copies the screen itself, as before.
- A light band and an empty black pill stayed for a moment as the unlock ended. The cover over the island in the
  desktop copy now fades out with the blur (on the sharp desktop the copy shows the island's own shadow, so there is
  no stretched band and no doubled shadow), the blur, zoom and pill finish earlier, and the island's own clock and
  logo fade back into the pill before the lock screen goes away. The cover also takes in the tray bubble and the
  notification pill beside the island, which stayed as a dark smudge under the blur.
- The island's content inside the shrinking pill had square corners of desktop around it; it is now cut to the
  pill's round shape.
- The volume slider in the Control Centre showed "n/a" with no reason anywhere. When `wpctl get-volume` fails, the
  reason (its error message, or its exit code) is now written to the log once, and the volume is tried again every
  4 s while the Control Centre is open, so it comes back by itself once PipeWire has an output device. Before, a
  failed read was only retried when the Control Centre was opened again.

### Fixed (R36, lock screen on a live session)
- The screen flashed when locking: the lock surface showed its dark placeholder for a frame or two before the copy of
  the desktop arrived, then the sharp desktop again, then the blur. The lock surface now starts see-through (the
  first frame looks exactly like the desktop), the animation waits for the copy (at most 0.3 s, then it starts over a
  plain dark background), and the blur layer stays on instead of being switched on as the blur starts.
- A shadow stayed behind while the pill grew back into the island on unlock: the lock screen covered only 14 px
  around the island in its copy of the desktop, but the island's shadow reaches 24 px to the sides and 32 px below
  (default settings). The cover now reaches as far as the shadow (it follows Settings > Appearance), and the pill
  casts the island's own shadow, so it matches the island when it takes its place and when it gives it back.

### Fixed (R35, release review)
- Sleep, Restart or Shut Down on the lock screen gave no answer when it could not run (a missing `systemctl`, or the
  system refusing, for example polkit). The reason is now shown under the password field.
- Turning the lock screen on in Settings no longer binds SUPER+L by itself. DynoShell cannot see the keys
  `hyprland.lua` binds, and a second bind on SUPER+L (often given to `hyprlock`) started two lock programs at once.
  Choose a key on the Lock Screen page or in Settings > Keyboard.

### Fixed (R34)
- Locking from the Control Centre (or with any popup, module or the notification centre open) left the open island in
  the blurred picture behind the lock, because that picture is taken as the lock starts. The lock now closes the
  island first, waits until it has settled and one more short moment for the screen to show it, then locks (at most
  1.5 s; it locks anyway after that and says so in the log). The padlock pill then starts from the closed island.

### Changed (R33)
- **The lock screen is on by default.** A settings file without the switch (older versions, new installs) gets it
  on; a file that already turned it off keeps it off. No key is bound by itself (see R35), so a hyprland.lua bind
  for another locker keeps working.

### Fixed (R33)
- In light mode the island became a white pill on the (always dark) lock screen. The pill now always uses the
  island's dark colours there, and blends from the island's own colours while it morphs, so the light island does
  not flip in one frame.

### Fixed (R32)
- Control Centre > Lock did nothing when `hyprlock` was not installed (a detached command cannot report a missing
  program). Lock and Log out now check the programs DynoShell knows first; Lock then opens a dialog that names the
  missing program and points to Settings > Lock Screen. On the About page, `hyprlock` is now listed as "Lock (while
  DynoShell's lock screen is off)".

### Added (R31, lock screen)
- **macOS-style lock screen** (*Settings > Lock Screen*; on by default since R33, off when first added). A large date and clock, the user's picture (`~/.face`, else initials) and full name (`getent passwd`), a
  rounded password field, a now-playing card with playback buttons, Wi-Fi and battery at the top right, and Sleep /
  Restart / Shut Down buttons (each asks first), over a blurred, slightly zoomed copy of the desktop taken as the lock
  starts.
- **The island becomes a lock pill.** On the island's screen the island shrinks (from wherever it was, an open popup
  included) into a round pill with a padlock whose shackle snaps shut; on unlock the shackle pops open, the clock and
  field slide up and fade, the blur clears and the pill grows back into the island before the lock is released.
  The whole animation is one timeline (`LockMotion.js`, unit-tested frame by frame) and snaps with animations off or
  reduced motion. A wrong password shakes the field.
- `LockScreenManager` (service): Quickshell's `WlSessionLock` (ext-session-lock-v1) and `PamContext` (PAM `login`).
  The typed password goes to PAM only and is cleared from the field at once. Phases and texts are pure
  (`LockScreen.js`). A check that does not answer in 60 s is ended; a refused lock, a lock ended by the compositor,
  a PAM stack that cannot start, too many attempts and system messages (for example `pam_faillock`) are all handled
  and shown without unlocking.
- Crash recovery: before locking, Hyprland's `misc:allow_session_lock_restore` is turned on (`hyprctl eval`) and
  `$XDG_RUNTIME_DIR/dynoshell-lock-state` records the lock, so a restarted DynoShell locks again at once. Recovery
  steps are on the Settings page and in the README.
- "Lock screen" keyboard shortcut (Settings > Lock Screen and Settings > Keyboard; none by default, SUPER+L is the
  suggested key). `qs -c dynoshell ipc call lock lock` / `isLocked`. Control Centre > Lock uses the new lock screen while it is on.
- `suspend` system action (`systemctl suspend`) for the lock screen's Sleep button; `getent` added to the optional
  programs.
- Tests: `lock-screen` and `lock-motion` unit tests, `lock_screen_service_test.py` (81 checks of the real manager and
  surfaces against stand-ins for the session lock, PAM and the system), 7 Settings window checks.

### Fixed (R30, Wi-Fi details and a system review)
- A change made while another was still being applied is now applied right after it instead of being dropped without
  a word. This happened for example when a Search domains or MTU field was left by pressing **Apply address**: the
  field's change went first and the address change was lost.
- Reading the details again (after a change, or when the network connects) can no longer reopen a panel that was
  closed meanwhile, or replace another network's panel that was opened meanwhile.
- What is being typed in the panel stays when it is read again: only fields whose stored value changed are refilled. A
  DNS choice that could not be saved shows the stored one again.
- Open details (Wi-Fi and Ethernet) are read again when the connection connects or disconnects, so the address,
  router and adapter appear without closing and reopening the panel.
- The panel no longer closes by itself when its network vanishes from the scan for a moment (a connection that
  restarts with a new private address can). It closes once the network has been gone for 15 seconds.
- A network row that goes away closes its details in the manager, so no shown password stays in memory.
- Details open faster: reading the access point in use no longer starts a Wi-Fi scan (`--rescan no`).
- Connecting has nmcli's own 40-second limit (`-w 40`), shorter than DynoShell's (50 s). Before, nmcli waited up to 90
  seconds, so DynoShell gave up first, reported a failure and undid a change that was still being started. The
  temporary password file of a join is now removed on every way out, also when the script is stopped.
- A saved profile named "Home 1" (NetworkManager's name for a second profile) is found for the network "Home"; an
  unplugged cable with one saved Ethernet profile shows that profile's details.

## 0.3.0-beta.1 - 2026-12-18

First beta of DynoShell. Verified by unit tests, mock-level QML service tests and a sandboxed installer test; **not yet
run on a live Hyprland session** (see `docs/RELEASE_REPORT.md` for exactly what was and was not tested).

### Added
- Mini media player on the idle Island: a round cover (no border) on the left end, the usual clock in the middle and a
  waveform on the right end of one surface whose width follows its content. It stays while a track exists, also when
  paused. Hovering shows the same layout scaled. The pill module gets the cover and the waveform on its ends.
  *Settings > Island > Cover padding* sets the gap between the cover and the surface edge.
- Popup input grab (`PopupInputGrab`, Hyprland `hyprland_focus_grab_v1`): while a popup or the notification centre is
  open, DynoShell takes pointer and keyboard input; the first click outside DynoShell's windows closes the popups and
  returns input to the active application (the click is consumed). Not live-tested.
- Artwork palette: pill-module and dashboard content colours glide (RGB) to an accent taken from the active artwork
  (`MediaAccentExtractor`, `ColorExtract.js`); switch in *Settings > Appearance > Colours from the artwork*.
  `idleMediaMiniSeconds` was removed (the player no longer times out).
- OS logo catalogue of 76 monochrome logos (Simple Icons, CC0; Font Logos, Unlicense), including the original Apple
  logo and the Windows 11 logo; see `assets/os-logos/NOTICE.md`.
- Interactive installer (colour, progress, summary; `--yes --dry-run --autostart --mako --add-to-hyprland ...`) and a
  leftovers-aware uninstaller. Nothing outside DynoShell's own directories changes unless you opt in.
- Mako status in *Settings > Notifications* with an **Add to Mako config** button (backup first); mode sections
  `[mode=dynoshell]` and `[mode=do-not-disturb]` in `config/mako-dynoshell.conf`.
- Clipboard recording switch; copies flagged by password managers are skipped; no second watcher if one is running.
- Quick toggles whose program is missing are dimmed and inert (`ToggleRequirements.js`).
- Escape closes popups and the Settings overlay.
- `LICENSE` (GPL-3.0-or-later), `NOTICE`, `scripts/package.sh` (reproducible archive + SHA-256), CI workflow,
  version label in *Settings > About*.

### Changed (R9-R12, R15-R18)
- Hovered idle island: the clock and the date are centred on the surface, also with a cover or a waveform on the ends
  (both sides reserve the wider of the two). The cover art is exactly as tall as the clock plus the date block and
  grows from the resting circle to a rounded square with the hover animation.
- The accent colour of every popup (notification centre, dashboard, Spotlight, Settings ...) follows the artwork while
  media is active and glides back to the chosen accent when it stops (`AccentDerive.js`; every text-on-accent pair keeps a
  contrast of at least 4.5). Switch: *Settings > Appearance > Colours from the artwork*.
- OS logos are one-colour shapes without a card; they take the colour of the text they sit next to. Old ids of renamed
  distributions (for example `raspbian`, `antergos`) still resolve.

### Added (R23, idle Island)
- Charging state beside the idle clock: a green lightning bolt with a glow that blinks very slowly (4 s) while the
  battery charges, and a white dot with a glow that blinks slowly (2.4 s) while a charger is connected but nothing is
  charging (battery full, or charging held back). Nothing is shown on battery or on a desktop PC. The dot uses the
  clock colour, so it stays visible on the light Island. The blink stops with animations off, reduced motion or
  low-resource mode; the glow stays.
- The clock reads `12.15` instead of `12:15` (the idle Island, the hovered Island, the pill module and the calendar).
  *Settings > Date & Time > Clock separator* switches back to `12:15`. Settings files written before this get the
  dot; nothing else in them changes.

### Fixed (R29, Settings bugs)
- Closing the Settings window now really ends what its page started: the open page is unloaded while the window is
  closed (and loaded again, on the same page, when it opens). Before, the shell hid the window around the page, so the
  page never noticed: a Wi-Fi or Bluetooth scan kept running in the closed window, and the search was not cleared.
  Nothing is loaded at all until Settings is first opened.
- Text fields now keep what you typed without pressing Enter: clicking empty page space, opening another page (sidebar
  or search) or closing the window saves the text first. Before, the text was silently lost.
- Quiet-hours times are checked: `7:30` is stored as `07:30`, and an invalid time (`25:00`, empty) is refused with a
  message under the field. Before, a time like `7:30` worked until the next start and was then replaced by the default.
- The weather country code accepts two letters or nothing, with a message for anything else (a one-letter code used to
  be replaced by the default at the next start).
- *Backup & Reset*: **Reset to defaults** and a profile's **Delete** ask once more before they change anything; the
  profile name has a **Save profile** button (Enter works too), is cleared after saving and kept when the name is
  refused, and is no longer saved by just clicking away; **Export** reports success only once the file is really
  written, and an error when it is not.
- *About* shows the real settings folder instead of a fixed `~/.config/dynoshell`.
- The Mako config check runs every time *Notifications* opens; "checking..." is no longer shown in red. A property that
  shadowed the built-in `Item.state` was renamed.
- Switches grow with a long description instead of overlapping the next row, and are compact without one.
- Sliders keep a sideways drag instead of the page scrolling under the finger.
- Controls with no effect are dimmed and locked: shadow sliders while shadows are off, animation speed and preset while
  animations are off. A motion preset from an older file that has no button here is explained.
- Choice, appearance and accent buttons show the hand cursor.

### Added (R28, Wi-Fi details, DNS, VPN, hidden networks and hotspot)
- The Wi-Fi page now works like the macOS one. A saved network has a **Details** button that opens, under its row:
  IP address, subnet mask, router, the DNS servers in use, hardware address, channel and band, speed and security;
  switches for **Connect automatically** and **Low data mode**; a **Priority** choice; **Private Wi-Fi address**
  (system default, random, fixed per network, off); **Configure IPv4** (automatic or manual address, subnet mask and
  router); **DNS servers** (automatic, Cloudflare, Google, Quad9 or custom IPv4/IPv6 addresses); search domains; MTU;
  and **Show password** with **Copy password** for the saved Wi-Fi password.
- The Network page gives an Ethernet cable the same Details (without the Wi-Fi-only rows).
- New **VPN** page (Connections group, 20 pages now): lists the VPN and WireGuard connections that NetworkManager has,
  with Connect, Disconnect, Details (automatic joining) and Remove (asks first); **Add a VPN** imports a WireGuard
  `.conf` or OpenVPN `.ovpn` file from a typed path (the type follows the file name).
- The Wi-Fi page also has **Join a hidden network** (name, open or password) and a **Personal hotspot** (name; the
  password is made by NetworkManager and shown on request).
- Everything uses `nmcli` through the new `NetworkDetailsManager` (Quickshell does not expose addresses, DNS or VPN).
  Safety: every address, DNS server, name, path and number is checked before a command is built, and the commands are
  argument lists, never shell text; saved connections are found by their UUID, never by name; commands run one at a
  time with a time limit; a Wi-Fi password only travels on standard input (never in a command line) and a hidden
  network that fails to connect is removed again. After a change to the address, DNS, MTU or private address of the
  connection in use, the manager checks the internet and **puts the old settings back automatically if it was working
  before and is not now**; if NetworkManager cannot tell, the page says so and **Back to automatic** resets address, DNS,
  search domains and MTU without any check. Without `nmcli` the pages explain what is missing.
- Nothing is read until the Settings window is open, and nothing is polled. No new preference, so older settings files
  are unaffected.
- Not included: proxy settings, sharing a Wi-Fi password as a QR code, enterprise (802.1X) set-up.

### Changed (R27, battery icon)
- The battery glyph on the Island's pill module and in the Power popup has a new look: one rounded body with a small
  nub, a level fill cut straight at the percentage, and the number inside in a single colour. Charging is green with
  the number moved left and a bolt after it, power saver is yellow, 20 % or less is red. There is a dark and a light set
  of colours; the set follows the colour of the surface the glyph sits on. The Power page in Settings shows the same
  battery, larger, instead of a thin bar. Sizes and properties of `BatteryIcon` are unchanged.

### Added (R26, Input: Keyboard and Mouse & Touchpad)
- New sidebar group **Input** with two pages. The shortcuts (bindings) moved into the Keyboard page, so the old
  Keyboard page id still opens it.
  - **Keyboard**: layouts (see, add, remove, move up and down; the last layout cannot be removed), typing options
    (repeat rate, repeat delay, Num Lock at start, what the Caps Lock key does, a Compose key, a shortcut to switch
    layouts), and the **Shortcuts** section (the former Keyboard page, unchanged).
  - **Mouse & Touchpad**: mouse speed, acceleration (adaptive or flat), scroll speed, natural scrolling, left-handed
    buttons and focus follows mouse; touchpad tap to click, tap and drag, natural scrolling, ignore while typing,
    scroll speed, click by number of fingers and middle button emulation. Each section has a Reset button.
- Only the options you change are sent to Hyprland. Every other option stays whatever your own `hyprland.lua` says,
  and the controls show the value Hyprland has now (read with `hyprctl -j getoption`). Changes apply at once
  (`hyprctl eval`), a slider drag is sent once, and they are applied again after a Hyprland reload while DynoShell runs.
- They are also written to `<config>/input-options.lua`, so they can be kept without DynoShell running by adding
  `pcall(dofile, ".../input-options.lua")` to `hyprland.lua` (the page shows the exact line). Your own `hyprland.lua`
  is never edited. Removing a choice (or Reset) reloads Hyprland so that it forgets it; the Lua is then built from the
  values Hyprland reports after the reload, so a removed Caps Lock choice does not linger in `kb_options`.
- A new preference `inputOptionsJson` (default `{}`, at most 4096 characters, not part of profiles). Settings files
  written before this keep working: the missing key gets the default and nothing else changes.
- `InputManager` gained `removeKeyboardLayout` and `moveKeyboardLayout`; adding a layout works as before.
- The Settings window now has 19 pages and five groups (20 since R28).

### Added (R25, Connections: Wi-Fi, Bluetooth, Network)
- New sidebar group **Connections** with three pages, built into Settings (no popup dialogs):
  - **Wi-Fi**: radio switch (explains a hardware switch), "Connect automatically", scan, the connected network with
    Disconnect, saved networks (Connect, Forget with an in-row confirmation), available networks. Each row shows
    signal bars, security and a percentage. A new secured network opens a password box right under it (hidden
    text, Show / Hide, checked before sending: WPA 8-63 characters, WEP key lengths). A rejected password is
    reported on the row. Enterprise networks explain that they need a one-time setup with `nmtui` or
    `nm-connection-editor`. Hidden networks (no name) are left out, a name seen twice is listed once, and the
    adapter name and address are shown.
  - **Bluetooth**: adapter switch, "Visible to other devices", scan, connected, paired and nearby devices with
    battery level, and Connect, Disconnect, Pair, Cancel pairing and Forget (asks first). Devices without a name show
    their address. Pairing works for devices that need no PIN code.
  - **Network**: internet status (connected, limited, captive portal, none) with Check again, **Airplane mode**
    (Wi-Fi and Bluetooth off together, and back on), and the Ethernet cable (state, speed, Connect, Disconnect).
- While a password box is open the lists do not reshuffle, so a scan cannot throw away a half-typed password.
  Scanning starts when a page opens and stops when it closes.
- The Settings window now has 18 pages. No preference was added; nothing is stored. The password lives only in the
  box until it is sent to NetworkManager.
- `ConnectivityManager` gained plain-word helpers for the pages, the Wi-Fi adapter details, wired devices, the
  internet state, Airplane mode and Bluetooth details. Every existing function is unchanged.

### Added (R24, system settings pages)
- **Power** page: battery level, status, time left, health, energy and power flow, and the power mode (Power saver,
  Balanced, Performance; Performance only when the system offers it). A desktop PC without a battery gets a plain
  note. An unavailable power mode says it needs power-profiles-daemon. Uses the existing `PowerManager`.
- **System Info** page: device name, operating system, kernel, session, processor, graphics, memory, storage and
  uptime, read once when the page opens, with a Refresh button. Uses the existing `SystemInfoManager`.
- **Muted apps** list in *Notifications*: every app that has sent a notification (and every app already muted) with
  a switch to mute it. A muted app raises no banner; its notifications stay in the list. Uses the existing mute list,
  so older settings files keep working.
- The Settings window now has 15 pages (Power and System Info are in the **System** group). No preference was added.

### Changed (R19, Settings overhaul)
- The Settings window is now a system-settings style app: a sidebar with a **search box** and three groups, a header
  with the page name and a one-line description, and 13 pages at the time (19 since R26): **Personalise** (Appearance, Island, Popups),
  **System** (Sound & Display, Notifications, Control Centre, Keyboard, Date & Time, Weather), **Advanced** (Animation, Shadows,
  Backup & Reset, About). Settings were moved to where their name suggests, none were removed or renamed, and the
  settings file is unchanged (no migration).
- Search finds a setting by its name, a related word ("dnd", "colors", "mute", "battery") or its page, ranks the
  closest title first, opens its page and scrolls to it with a short highlight. Up, Down and Enter work in the box;
  Escape clears it first and closes Settings only when it is empty.
- New page **Sound & Display**: output volume, mute and brightness, using the same service as the Control Centre, so
  both agree. Brightness cannot be set below 5 %. The service watches the levels only while this page is open.
  A missing tool is explained on the page instead of showing a dead slider.
- Moved: *Colours from the artwork* is now in Appearance; the Mako status, *Hide Mako's own banners* and the Do Not
  Disturb schedule are in Notifications; Large media card, Caffeine timer and Record clipboard history are in Control
  Centre; the weather fields are in Weather; the top offset and window spacing joined the idle-display settings in
  Island; Animation and Shadows keep their pages. Old page names (`general`, `idle`) still open the right page.
- Each page is one file in `components/settings/pages/`; `SettingsCatalog.js` (pure, unit-tested) lists the pages,
  their order and what search can find. `SettingsWindow.qml` went from about 1500 to about 600 lines.

### Fixed (R19)
- The accent colour swatches were at the very bottom of Appearance, below all 76 OS logos, while the "Accent theme"
  label sat above the logo heading. They now sit directly under their label.
- The window drew its shadow twice (two stacked copies). It is drawn once now.
- Hiding and showing a settings slider logged "Binding loop detected for property height" in the console.

### Fixed (R14, keybindings)
- Settings > Keyboard fields now always show the stored shortcut. After a captured key the field stopped following
  the stored value, so Clear, Clear all and Use suggested left stale text in it.
- A captured combination ends the capture; a refused one puts the old text back and says why. Typing `+` or a capital
  letter is typing, not a capture. Shift+digit and Shift+punctuation (US layout), Escape, Backspace, Delete, Home, End,
  Page Up and Page Down can be captured.
- A shortcut needs SUPER, CTRL or ALT (SHIFT alone would take capital letters from every program). Shortcuts that are
  already stored are not re-checked.
- Each shortcut is bound once: the new key is unbound before it is bound, so a shortcut that Hyprland already loaded
  from `keybinds.lua` is no longer bound a second time (a toggle then opened and closed at once).
- When a `hyprctl` call fails, the rest of the queue is dropped, the error is shown with a **Try again** button, and the
  next change (or the button) unbinds and binds everything again, also shortcuts removed in between. A call that never
  answers is given up on after 8 seconds instead of blocking every later change.
- *Use suggested* keeps the shortcuts you set for actions without a suggestion and says which suggestions it skipped.

### Fixed (R21)
- The CI workflow was invalid YAML (an unquoted step name containing `: `), so GitHub ran no job at all. The names are
  quoted and the static validator now rejects the mistake.

### Fixed (R20)
- Notification centre and banner panels were black in every theme (the panel read colour channels from a hex string,
  which gives zero), so light mode showed dark text on black and dark mode ignored the accent tint. They now use the
  popup surface colour with the opacity setting. The bundled bell glyph, shown when a notification has no icon of its
  own, is tinted to be readable on its tile in both modes; an application's own icon is never tinted.

### Fixed (R10)
- Notification centre: the list edges dissolve cleanly (alpha mask instead of strips of surface colour), the last row is
  no longer cut off (the panel height now counts the application group headers), and the fade overlay no longer sits
  inside the layout column where it was laid out below the list.
- Notification banner: the shadow fades and shrinks together with the banner.

### Changed
- Opening the pill module: its content no longer appears before the island has finished growing. The content is clipped
  to the current island and fades in over the second part of the morph (progress 0.35 to 1.0,
  `motion.pill.revealStartProgress`), so it is fully visible when the island first reaches its size.
- Spotlight: Up and Down select an application. Nothing is selected until the first arrow press; Enter opens the
  selected result, or the first one when nothing is selected. The selection resets when the query or category changes.
- Hovered idle island: a rounded box instead of a pill. The corner radius is the radius of the nearest content plus its
  distance to the edge (12.2 px with a cover, 22.8 px without, at the default scale); a live HUD stays a pill.
- Idle media: the cover is a circle at rest and becomes a rounded square (corner ratio 0.30) while the idle island is
  hovered, animating with the island.
- Hovered idle spacing: the expanded height was computed from the 30 px pill height although the header is shorter, so
  the surplus sat between the clock and the date. It now uses the real header height (22 px) and the edge inset default
  is 8 px. A stored inset of 4 (the old default) is raised to 8 by settings migration 2 to 3.
- The dashboard is exactly as tall as its content; the gauge row follows the popup width. The `dashboardPopupHeight`
  preference was removed (an old value in `settings.json` is ignored).
- The idle media state is no longer a separate "media" mode; `idleMediaMiniSeconds`, `idleMediaWidth` and
  `idleMediaHeight` are gone.
- Hyprland support is the **Lua config only** (Hyprland 0.55+). Shortcuts and keyboard layouts are applied with
  `hyprctl eval`; files are `keybinds.lua`, `input.lua`, `autostart.lua` in `~/.config/dynoshell/`.
- `qs ipc` calls use `-c dynoshell` (installed) or `-p <dir>`.
- Volume follows `pactl subscribe` instead of polling; brightness is polled slowly and only when a backlight answers;
  `brightnessctl --class=backlight` is used so keyboard/LED devices are ignored.
- Do Not Disturb also holds DynoShell's own banner (critical notifications break through).
- Notification centre: no dimming backdrop (a click outside still closes it).
- Plain `Image` icons (chevrons, refresh, close, check, search) go through `AdaptiveIcon` and follow the popup text
  colour in dark and light mode.
- Colour properties `on<Colour>` were renamed `textOn<Colour>` (QML read them as signal handlers).
- Export now holds settings only; profiles stay in `settings.json`.
- The Notification centre lists what `makoctl list` returns; dismissed items (`makoctl history`) are not merged.

### Fixed
- All `Text` items render `PlainText`; notification markup is stripped and entities decoded (no rich-text injection).
- App name `constructor` (and other `Object.prototype` names) no longer breaks grouping/muting.
- A newer or unreadable `settings.json` is never overwritten; migrations back the old file up first.
- Black pill text when tinting palette colours (hex strings were read as colour components).
- `export.json` is no longer preloaded (a warning on every start).
- Leftover `[Connectivity Audit]` log lines removed.
- Keyboard layouts no longer go into a file Hyprland ignores.

### Not done / known limits
- One monitor is assumed (multi-monitor support, group G, is not implemented).
- The popup registry and the split of `SettingsWindow.qml` (group F) are not done.
- Several labels still use 8-9 px fonts.

## 0.3.0 development notes (before the beta)

### Renamed
- The project is now **DynoShell**. Install target `~/.config/quickshell/dynoshell`; the installer migrates a
  `settings.json` from `quickshell/dynamic-island-lab` once and leaves the old directory untouched.

### Added (0.3.0)
- Config store: preferences live in `~/.config/dynoshell/settings.json` (not in the install tree), saved debounced
  and atomically, versioned with migrations, validated against `ConfigSchema.js` (checked against the adapter by
  `validate-static.py`), with reset, export/import and named profiles (*Settings > Configuration*).
- Control Centre: dark-mode quick toggle (also `qs ipc call toggles darkmode`); the toggle row keeps its layout, the
  six buttons share the width.
- Dashboard: live CPU usage, temperature, network up/down with sparklines, swap and load average
  (`SystemMetricsManager`, `SystemMetrics.js`); polling runs only while the dashboard is open. Default dashboard
  height 440 -> 560.
- Media card: the blurred, darkened artwork background is now drawn for both the compact and the large card.
- Notification banner: enters and leaves with the popup transition, shows action buttons when expanded, and the
  details line no longer prints `[object Object]` for actions. The history list gets the same edge fade as the other
  scrolling popups.
- Mako banners can be hidden (`docs/MAKO.md`, `config/mako-dynoshell.conf`): the shell sets the Mako mode `dynoshell`
  while it runs. Toggle in *Settings > Popups*.
- Keybindings page: one shortcut per shell action, captured from the keyboard or typed, conflict-checked, applied
  with `hyprctl` and written to `keybinds.conf` (`Keybindings.js`, `KeybindingsManager`).
- Idle level HUD (volume/brightness) and mini media display inside the idle Island (`IdleTransientManager`,
  `IdleTransient.js`, harness scenario `idle-live`). Switches and duration in *Settings > Island*.
- Tests: `ConfigStore`, `Keybindings`, `SystemMetrics`, `IdleTransient`; `ConfigManager` service test.

### Added
- Settings: text fields now accept typing. The settings overlay requested no keyboard focus from the compositor
  (`WlrKeyboardFocus.None`); it now uses `OnDemand` (focus follows a click). Unverified on a real compositor.
- Dashboard: redesigned as an identity card (OS logo, short name, host, kernel, uptime), three ring gauges (memory,
  storage, battery) and compact CPU/GPU chips. Long strings are shortened by the pure `DashboardModel.js`
  ("AMD Ryzen 7 5800H with Radeon Graphics" becomes "Ryzen 7 5800H").
- Weather: hero illustration behind the current conditions (`assets/weather-hero/`, one per condition, readable in
  dark and light through a fixed scrim); hourly and daily rows use each hour's/day's own condition icon at 26/20 px
  (they used the *current* condition at 52 px); the 5-day forecast is a day / icon / low / range bar / high table.
- Media card: compact (thumbnail) or large (artwork as a blurred, darkened, rounded background) — *Settings > Popups >
  Large media card*. Text and controls switch to light colours over the artwork.
- Battery: iOS-style glyph (outline, level fill, number knocked out of the fill, cap; green when charging, yellow in
  power-saver, red at 20 % or below) in the pill and the Power popup. The pill button now shows the glyph with the
  percentage inside instead of an icon plus text. No public reference for an "iOS 27" glyph could be found; this
  follows the current iOS design as I know it.
- Brightness slider also sets external monitors via DDC/CI (`ddcutil`); one value drives every screen.
- Volume/brightness sliders follow the pointer immediately while dragging, ease towards external changes, grow while
  pressed, support the mouse wheel, and send one command per percentage step.
- Notifications: action buttons (up to two per entry, `makoctl invoke`), history grouped by application with a count,
  per-application mute (no banner; history kept; stored as `notificationMutedApps`), pure `NotificationModel.js`.
- Tests: `DashboardModel`, `NotificationModel`, DDC parsing and optical-balance maths; a service test of the real
  `SystemLevelsManager` (`tests/harness/levels_service_test.py`).
- `scripts/validate-static.py`: dark and light icon variants must have identical shapes.

- `qs ipc` control: `island toggle <popup>`, `island close`, `island settings`, and `toggles dnd|caffeine|screenshot|recording`
  (see README). Popup names are resolved by the pure `IpcRoutes.js`.
- Do Not Disturb schedule (Settings > Popups): start/end time, overnight windows supported; it only switches off
  what it switched on itself. Pure logic in `DndSchedule.js`.
- Caffeine auto-stop (Never, 30 min, 1 h, 2 h).
- Tests: `DndSchedule`, `IpcRoutes`, and a service test of the real `QuickToggleManager` against a fake
  `Quickshell.Io` (new test stubs under `tests/harness/stubs/Quickshell/Io`).
- Control Centre: volume slider with mute (click the icon) and brightness slider (never below 5 %), backed by
  `SystemLevelsManager` (`wpctl`, `brightnessctl`) and the pure `SystemLevels.js`. A row is dimmed and shows
  "n/a" when its tool is missing. The collapsed Control Centre is 108 px taller (`controlCentreLevelsHeight`).
- Weather: `WeatherManager` service + pure `WeatherModel.js`; location, country code and units are now persisted
  preferences editable in *Settings > Popups*. The default location is the neutral "Jakarta, Indonesia" (existing
  `settings.json` files have no weather keys, so they pick up this default).
- Settings controls `SettingsTextField` and `SettingsChoice`.
- Tests: `WeatherModel` unit tests and a service test of the real `WeatherManager` against a local fake API.
- Clipboard history: delete a single item (trash button on the hovered row).
- Control Centre: *Forget* for paired, disconnected Bluetooth devices (shares the Wi-Fi confirmation dialog).
- Keyboard indicator: right or middle click cycles to the next layout (left click still opens the Input popup).
- `CapabilityManager`: detects optional external programs once at start-up; *Settings > About* lists missing ones.
- Unit tests: emoji data shape, WCAG contrast of every palette's on-colour pairs.

### Fixed
- Settings window: header title/subtitle overlapped ("System Settings" was placed in the content column); the
  *Match Pill Module width* toggle was nested inside the *Spotlight width* slider and overlapped it; sliders without a
  description left a blank line.
- `AdaptiveIcon`: MultiEffect colorization keeps the source luminance, so dark (light-mode) glyphs tinted with a light
  colour came out dim. Glyphs are normalised to white first, so `tintColor` is exact in both appearances.
- 14 icons had a different shape in the light variant than in the dark one; the light variants now match.
- Text without `font.family` (37 places in Settings, Spotlight, Weather, Dashboard) fell back to the system font.
- Idle: the logo and clock were top-aligned in the header row and sat 3 px low when expanded; the visible gap above the
  clock and below the date is now balanced optically (`LayoutMath.opticalBalanceOffset`).

### Removed
- Unused `batteryIconSource` and `assets/icons/battery.svg`, the unused `mediaMask` palette key.

## 0.2.0-audit — 2026-12-18

Full audit; details and evidence in `docs/AUDIT.md`.

### Fixed
- The island's morph never finished when animations were off, *Reduced motion* was on, or the `reduced-motion`
  preset was selected (the snap path left the radius unsynchronised): stuck `transition` content mode, wrong
  corner radius, closed popups left visible.
- `scripts/install.sh` now carries the user's `settings.json` over on upgrade (and no longer copies `.git`).
- `scripts/run-tests.sh` now syntax-checks every shell script (previously only the first).

### Removed
- Vendored `MacTahoe-icon-theme/` (11,642 files, ~60 MB). The 41 OS logos actually used are bundled in
  `assets/os-logos/` with provenance in `NOTICE.md`; the tree went from 29 MB to 1.7 MB.
- Orphan files: `ShadowPage.qml`, two unused OS-logo SVGs, four unused icon pairs, the author's `settings.json`
  (now git-ignored), and four outdated documents.
- 28 dead members across the services, motion tokens and theme code, duplicate/unused imports and
  per-event debug logging.

### Changed
- `Island.qml`: one popup lifecycle function replaces seven copied handlers; `activePopupSpec` and
  `popupReservations` replace parallel if-chains for popup width, inset, height, radius and reserved size.
- `IslandMorphController`: a single `snapSurfaceTo()` for every no-animation path.
- `OsLogoCatalog.js` is a plain data table resolved against `assets/os-logos/`.
- `scripts/check-dependencies.sh` reports every external program the shell actually uses.
- Documentation rewritten to match the code (README, ARCHITECTURE, COMPATIBILITY); added TESTING, ROADMAP, AUDIT.

### Added
- Validator checks: logo catalogue ↔ files, self-contained logos, orphan components, duplicate imports, network
  I/O outside services, unreferenced icons, tree-size budget.
- Unit tests for `LayoutMath`, `PaletteCatalog`, `OsLogoCatalog`.
- `tests/harness/`: headless Qt Quick regression harness for the Island state machine (needs PySide6).

## 0.1.2-idle-alignment

- Kept the Idle content width and center stable between compact and hovered states.
- Aligned the date beneath the centered logo and clock group, with typographic uppercase rendering.

## 0.1.1-idle

- Rebuilt Idle content as a centered logo and clock row with a date row beneath it on hover.
- Uppercased the locale-formatted date and reserved expanded geometry for the date row.
- Kept the hover input region sized from expanded content dimensions to avoid resizing it as date visibility changes.

## 0.1.0-stabilization — 2026-12-16

- Fixed Weather, Power and Input popup viewport height to use stable vertical inset.
- Fixed Calculator input shadowing and added arithmetic unit tests.
- Bounded Notification D-Bus monitor recovery with exponential backoff.
- Replaced remaining control glyphs with theme-aware SVG assets.
- Added dark/light Settings gear icon assets.
- Moved Spotlight command execution and application launching into shared services; Dashboard Settings launch now goes through SystemActionsManager.
- Streamed Spotlight command output with `SplitParser` and capped retained output to reduce memory growth for verbose commands.
- Expanded static checks for dynamic icon helper calls, bounded command output, and single-instance shared service composition.
- Removed confirmed unused Island geometry, settings tokens and color-math helpers.
- Added static project validation, unit tests, dependency report, and safe backup-based install/uninstall scripts.
- Replaced stale project documentation with current architecture, capability, compatibility and validation status.

This was a stabilization milestone, not a production release.
