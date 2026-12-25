.pragma library
.import "Quote.js" as Quote

// Shortcuts that open apps, and the volume, brightness and media keys of the
// keyboard (1.4.0, Settings > Keyboard > Shortcuts). They are kept, checked and
// handed to Hyprland together with the shell's own and those for windows
// (Keybindings.js). Hyprland runs their command itself, so they work while
// DynoShell does not. Pure and unit-tested.
//
// An action has an `exec`, a fixed command line, or `terminal: true`. An app
// the person chose is an action too: its id holds its name and command.
//   ipc        DynoShell is asked first, and `exec` is for when it does not run
//              (the brightness: only DynoShell knows the external monitors, R78;
//              the media keys: then playerctl is not needed)
//   needs      programs of which one has to be installed
//   repeating  keeps going while the key is held
//   locked     also works on the lock screen
//   help       a line under the name

var ACTIONS = [
    { id: "terminal", label: "Open a terminal", group: "apps", terminal: true, suggested: "SUPER+Return" },
    { id: "volume-up", label: "Volume up", group: "keys", suggested: "XF86AudioRaiseVolume", repeating: true, locked: true,
      exec: "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+" },
    { id: "volume-down", label: "Volume down", group: "keys", suggested: "XF86AudioLowerVolume", repeating: true, locked: true,
      exec: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" },
    { id: "volume-mute", label: "Sound off and on", group: "keys", suggested: "XF86AudioMute", locked: true,
      exec: "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
    { id: "microphone-mute", label: "Microphone off and on", group: "keys", suggested: "XF86AudioMicMute", locked: true,
      exec: "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle" },
    { id: "brightness-up", label: "Brighter", group: "keys", suggested: "XF86MonBrightnessUp", repeating: true, locked: true, needs: ["brightnessctl", "ddcutil"],
      ipc: ["brightness", "up"], exec: "brightnessctl --class=backlight set 5%+" },
    { id: "brightness-down", label: "Darker", group: "keys", suggested: "XF86MonBrightnessDown", repeating: true, locked: true, needs: ["brightnessctl", "ddcutil"],
      ipc: ["brightness", "down"], exec: "brightnessctl --class=backlight -n set 5%-" },
    { id: "media-play", label: "Play or pause", group: "keys", suggested: "XF86AudioPlay", locked: true,
      ipc: ["media", "play"], exec: "playerctl play-pause" },
    { id: "media-next", label: "Next track", group: "keys", suggested: "XF86AudioNext", locked: true,
      ipc: ["media", "next"], exec: "playerctl next" },
    { id: "media-previous", label: "Previous track", group: "keys", suggested: "XF86AudioPrev", locked: true,
      ipc: ["media", "previous"], exec: "playerctl previous" }
]

ACTIONS.forEach(function (a) { a.system = true })

function inGroup(group) {
    return ACTIONS.filter(function (a) { return a.group === group })
}

// =================================
// THE TERMINAL
// =================================

// The first that is installed; config/hyprland.lua has the same list.
var TERMINALS = ["xdg-terminal-exec", "ghostty", "kitty", "alacritty", "foot", "wezterm", "konsole", "ptyxis", "gnome-terminal", "kgx",
    "xfce4-terminal", "tilix", "terminator", "st", "urxvt", "xterm"]

// The terminal chosen in Settings ("" is the first that is installed).
function cleanTerminal(name) {
    return /^[A-Za-z0-9._+\/-]{1,120}$/.test(String(name || "")) ? String(name) : ""
}

function names(chosen) {
    var first = cleanTerminal(chosen)

    return (first !== "" ? [first] : []).concat(["\"$TERMINAL\""], TERMINALS.filter(function (t) { return t !== first })).join(" ")
}

// Prints the installed ones, a line each.
var INSTALLED_TERMINALS = ["sh", "-c", "for t in \"$@\"; do command -v \"$t\" >/dev/null 2>&1 && printf \"%s\\n\" \"$t\"; done; exit 0", "terminals"].concat(TERMINALS)

function terminalLine(chosen) {
    return "for t in " + names(chosen) + "; do command -v \"$t\" >/dev/null 2>&1 && exec \"$t\"; done"
}

// A command inside a terminal: each has its own way to say it.
function inTerminalLine(command, chosen) {
    return "for t in " + names(chosen) + "; do command -v \"$t\" >/dev/null 2>&1 || continue; case ${t##*/} in "
        + "xdg-terminal-exec|kitty|foot) exec \"$t\" " + command + ";; "
        + "gnome-terminal|kgx|ptyxis) exec \"$t\" -- " + command + ";; "
        + "wezterm) exec \"$t\" start -- " + command + ";; "
        + "xfce4-terminal|terminator) exec \"$t\" -x " + command + ";; "
        + "*) exec \"$t\" -e " + command + ";; esac; done"
}

// =================================
// APPS THE PERSON CHOSE
// =================================

var MAX_COMMAND = 400
var MAX_NAME = 60

// "run:Firefox:firefox", or "term:..." for an app that runs in a terminal.
// The name is written so that it has no ":".
function appId(name, command, terminal) {
    var text = String(command || "").trim()
    var label = String(name || "").trim().slice(0, MAX_NAME) || text.slice(0, MAX_NAME)

    if (text === "" || text.length > MAX_COMMAND || /[\x00-\x1f\x7f]/.test(text + label))
        return ""

    return (terminal ? "term:" : "run:") + encodeURIComponent(label) + ":" + text
}

function isApp(id) {
    return /^(run|term):/.test(String(id))
}

// The action behind such an id; null when it is none (a changed file).
function appAction(id) {
    var m = /^(run|term):([^:]*):([\s\S]+)$/.exec(String(id))
    var label

    if (!m)
        return null

    try {
        label = decodeURIComponent(m[2])
    } catch (e) {
        return null
    }

    // Only what appId makes, so every app has one id.
    if (appId(label, m[3], m[1] === "term") !== id)
        return null

    return { id: id, label: label, group: "apps", system: true, app: true, inTerminal: m[1] === "term", exec: m[3], suggested: "" }
}

// "/usr/bin/nm-applet --indicator" -> "nm-applet": what a command starts, with
// variables and what only starts it (env, uwsm app --) left out.
function programOf(command) {
    var words = String(command || "").trim().split(/\s+/)

    for (var i = 0; i < words.length; ++i) {
        var word = words[i].replace(/^["']|["']$/g, "").replace(/^.*\//, "").replace(/[;&|]+$/, "")

        if (!/^\w+=/.test(words[i]) && word !== "" && word[0] !== "-" && ["env", "exec", "uwsm", "app", "uwsm-app", "nohup", "setsid"].indexOf(word) < 0)
            return word
    }

    return String(command || "")
}

// An installed app (a DesktopEntry) as a command line. The parts of `command`
// have no %u and the like any more.
function entryCommand(entry) {
    var parts = entry && entry.command ? entry.command : []
    var out = []

    for (var i = 0; i < parts.length; ++i)
        out.push(Quote.shell(String(parts[i])))

    return out.join(" ")
}

// =================================
// FOR HYPRLAND
// =================================

// What the shell of Hyprland's exec_cmd runs. `ask`: the command line that asks
// DynoShell for it ("" when it is none of its own).
function commandLine(action, terminal, ask) {
    if (action.terminal)
        return terminalLine(terminal)
    if (action.inTerminal)
        return inTerminalLine(action.exec, terminal)

    return (ask ? ask + " || " : "") + (action.exec || "")
}

// The options of hl.bind besides the description.
function flagsLua(action) {
    return (action.repeating ? ", repeating = true" : "") + (action.locked ? ", locked = true" : "")
}
