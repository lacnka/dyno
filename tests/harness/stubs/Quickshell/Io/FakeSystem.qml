pragma Singleton
import QtQuick
import Quickshell.Hyprland

// Fake operating system for service tests: records every command and models
// Mako's Do Not Disturb mode and a long-running idle inhibitor.
QtObject {
    id: root

    property var log: []
    property bool dndOn: false
    property var ownModes: []                 // the same without Mako: DynoShell's own file
    property var makoModes: []                // Mako's modes other than "default" and "do-not-disturb"
    property string notificationProgram: "mako"   // the one that runs already; "" for none
    property string notificationsJson: "[]"   // what `makoctl list -j` prints
    property var longRunning: []

    // Screen brightness / volume model (SystemLevelsManager tests).
    property bool hasInternalPanel: true
    property int internalPercent: 50
    property var ddcDisplays: []          // [{ bus, max, value, output }]; without a value it answers, but not that
    property var ddcSilent: []            // [{ bus, output }]: connected, no DDC/CI
    property string ddcError: ""          // `ddcutil detect` says this and finds nothing
    property real wpctlVolume: 0.45
    // Non-empty: `wpctl get-volume` fails with this error (no output device).
    property string wpctlError: ""
    // While true, set commands stay "running" until release() is called.
    property bool holdSets: false
    property var held: []
    // `pactl subscribe` model: broken = exits at once (missing tool).
    property bool pactlBroken: false
    // What `pactl list short sources` / `source-outputs` print (PrivacyManager tests).
    property string pactlSources: ""
    property string pactlRecorders: ""
    // A fake sound server for `pactl --format=json ...` (AudioDevicesManager):
    // { defaultSink, defaultSource, sinks: [{ index, name, description, volume, mute }],
    //   sources: [... monitor: true for a monitor], streams: [{ index, app, volume, mute }] }.
    property var audio: null
    property int audioExit: 0                // non-zero: every JSON read fails
    property string audioError: ""
    property int audioCardsExit: 0               // non-zero: `list cards` fails (an old pactl)
    // `systemctl --user is-active pipewire pipewire-pulse wireplumber` words,
    // and what `restart` turns them into; /proc/asound/cards.
    property string audioServices: "active\nactive\nactive\n"
    property int audioRestarts: 0
    property var audioAfterRestart: null          // the sound server after a restart
    property int paplayExit: 0
    property int parecordExit: 124                // `timeout` ends the recording
    function audioVolume(percent) { return { "front-left": { value: 0, value_percent: percent + "%", db: "" } } }
    function audioJson(what) {
        if (what === "info")
            return JSON.stringify({ server_name: "fake", default_sink_name: audio.defaultSink, default_source_name: audio.defaultSource })
        if (what === "sinks" || what === "sources")
            return JSON.stringify(audio[what].map(d => ({ index: d.index, name: d.name, description: d.description, mute: d.mute === true,
                volume: audioVolume(d.volume), monitor_source: d.monitor ? "of-a-sink" : "", properties: d.properties || {},
                channel_map: d.channelMap || "front-left,front-right", balance: d.balance || 0,
                ports: (d.ports || []).map(p => ({ name: p.name, description: p.description, type: "Speaker", priority: 0,
                    availability_group: "", availability: p.unplugged ? "not available" : "available" })),
                active_port: d.activePort || null })))
        if (what === "sink-inputs")
            return JSON.stringify(audio.streams.map(st => ({ index: st.index, sink: st.sink || 0, corked: false, mute: st.mute === true,
                volume: audioVolume(st.volume), properties: { "application.name": st.app } })))
        if (what === "cards")
            return audioCardsExit !== 0 ? "" : JSON.stringify((audio.cards || []).map(c => ({ index: c.index, name: c.name, driver: "fake",
                owner_module: null, properties: { "device.description": c.description }, profiles: c.profiles,
                active_profile: c.active, ports: {} })))
        return "[]"
    }
    function audioSet(cmd) {
        const find = (list, key) => list.find(d => d.name === key || String(d.index) === key)
        const verb = cmd[1], key = String(cmd[2]), arg = String(cmd[3])
        if (verb === "set-default-sink") audio.defaultSink = key
        else if (verb === "set-default-source") audio.defaultSource = key
        else if (verb === "set-sink-volume" || verb === "set-source-volume") { const d = find(audio[verb === "set-sink-volume" ? "sinks" : "sources"], key); if (d) d.volume = parseInt(arg) }
        else if (verb === "set-sink-mute" || verb === "set-source-mute") { const d = find(audio[verb === "set-sink-mute" ? "sinks" : "sources"], key); if (d) d.mute = arg === "1" }
        else if (verb === "set-sink-input-volume") { const d = find(audio.streams, key); if (d) d.volume = parseInt(arg) }
        else if (verb === "set-sink-input-mute") { const d = find(audio.streams, key); if (d) d.mute = arg === "1" }
        else if (verb === "set-sink-port" || verb === "set-source-port") { const d = find(audio[verb === "set-sink-port" ? "sinks" : "sources"], key); if (d) d.activePort = arg }
        else if (verb === "set-card-profile") {
            const c = (audio.cards || []).find(x => x.name === key)
            if (!c) return
            c.active = arg
            // A profile with outputs brings the card's output instead of the dummy.
            if (c.profiles[arg] && c.profiles[arg].sinks > 0 && c.sink) {
                audio.sinks = audio.sinks.filter(d => d.name !== "auto_null").concat([c.sink])
                audio.defaultSink = c.sink.name
            }
        }
    }

    // Hyprland model (KeybindingsManager tests): `hyprctl eval` runs Lua text;
    // only hl.bind / hl.unbind are understood. hyprBinds: key text -> [commands].
    property var hyprBinds: ({})
    property string hyprReply: "ok"       // what `hyprctl eval` prints
    property int hyprExit: 0
    property bool hyprHang: false         // the call never answers
    property var hyprEvals: []            // every Lua text `hyprctl eval` received
    property int hyprReloads: 0           // `hyprctl reload` calls
    property var hyprOptions: ({})        // `hyprctl -j getoption` answers: "input:repeat_rate" -> JSON text
    property var hyprOptionsAfterReload: null  // when set, `hyprctl reload` replaces hyprOptions with this
    // `hyprctl descriptions` answers: "decoration:rounding" -> [current, min, max]
    // (min and max null when the option has none). null: the command fails.
    property var hyprDescribed: null
    property var hyprDescribedAfterReload: null
    // What is open (Settings > Windows): `hyprctl -j clients | layers | animations | workspaces | monitors`.
    property var hyprClients: []
    // This many times that question gets no answer.
    property int hyprBusy: 0
    // This many times a read of the options gets no answer.
    property int hyprSilent: 0
    property var hyprLayers: ({})
    property var hyprAnimations: [[], []]
    property var hyprOpenWorkspaces: []
    property var hyprScreens: []
    property var hyprEvalFails: null      // (lua) -> an error text, or "" to accept it
    property var hyprFileAtReload: null   // copy of `files` when `hyprctl reload` ran
    property bool saveFails: false        // FileView.setText cannot write
    // Hyprland 0.55 and 0.56 do not say the real value there; `getoption` does.
    property bool hyprDescribesOld: false
    function valuesText() {
        return Object.keys(hyprDescribed || {}).map(name => {
            const v = hyprDescribed[name][0]
            const kind = typeof v === "boolean" ? "bool" : Array.isArray(v) ? "vec2" : typeof v === "string" ? "str" : Number.isInteger(v) ? "int" : "float"
            return "{\"option\": \"" + name + "\", \"" + kind + "\": " + JSON.stringify(v) + ", \"set\": true }\n"
        }).join("\n")
    }
    function descriptionsText() {
        const quote = v => typeof v === "string" ? "\"" + v + "\"" : Array.isArray(v) ? "[" + v.join(", ") + "]" : String(v)
        return "[\n" + Object.keys(hyprDescribed || {}).map(name => {
            const d = hyprDescribed[name]
            return "    {\n        \"name\": \"" + name + "\",\n        \"description\": \"x\",\n        \"default\": " + quote(d[0])
                + ",\n        \"current\": " + quote(!hyprDescribesOld ? d[0] : typeof d[0] === "boolean" ? false : typeof d[0] === "number" ? 0 : d[0]) + (typeof d[0] === "number" ? ",\n        \"min\": " + (d[1] === undefined ? null : d[1])
                + ",\n        \"max\": " + (d[2] === undefined ? null : d[2]) + ",\n        \"map\": null" : "") + "\n    }"
        }).join(",\n") + "\n]\n"
    }
    // Mouse & Touchpad (R52): `hyprctl -j devices` mice, `hyprctl setcursor`
    // calls, a gesture that clashes with the person's own, and the cursor
    // theme scan (sh scripts) answers.
    property var hyprMice: []
    property var setcursorCalls: []
    property string gestureClash: ""      // a direction whose hl.gesture fails
    property string themeScanOutput: ""
    property string themeReadOutput: ""
    property var themeReadArgs: []
    // Shortcut capture: the person's own binds (`hyprctl -j binds` entries), the
    // current submap and the submaps that exist (each emits Hyprland's `submap` event).
    property var hyprUserBinds: []
    property string hyprSubmap: ""
    property var hyprSubmaps: ({})
    property int hyprBindsExit: 0
    property bool hyprBindsHang: false
    property bool holdReads: false             // `getoption` answers wait for releaseReads()
    property var heldReads: []
    function releaseReads() {
        const pending = heldReads
        heldReads = []
        pending.forEach(r => finish(r.proc, 0, r.text))
    }
    property int layoutExit: 0            // exit code of the InputManager layout-writing script
    property var files: ({})              // FileView.setText: path -> text
    property string passwdLine: ""        // what `getent passwd <user>` prints ("" = no such user)
    property int fileWrites: 0

    // Lock screen test: whether a new ScreencopyView already has its frame.
    property bool screencopyReady: true

    // Shell start test: every IpcHandler by target, every WlSessionLock.
    property var ipc: ({})
    property var sessionLocks: []

    // NetworkManager model (NetworkDetailsManager tests). nmHandler(cmd, stdin)
    // returns { code, out, err }, or null when the call never answers.
    // nmMissing = the program is not installed (the process just stops).
    property var nmHandler: null
    property bool nmMissing: false
    property var nmCalls: []              // [{ cmd, stdin, env }] in order
    property int nmRunning: 0             // calls running at once (must never pass 1)
    property int nmMaxRunning: 0
    property var nmHung: []

    function startNm(proc, cmd) {
        nmCalls = nmCalls.concat([{ cmd: cmd, stdin: "", env: proc.environment }])
        const index = nmCalls.length - 1
        nmRunning++
        nmMaxRunning = Math.max(nmMaxRunning, nmRunning)
        if (nmMissing) {
            left(proc)
            Qt.callLater(() => { nmRunning--; proc.running = false })   // no `exited`, like a real failed start
            return
        }
        // The answer is read when the call finishes, after standard input was written.
        Qt.callLater(() => {
            const stdin = proc.written
            nmCalls[index].stdin = stdin
            const reply = nmHandler ? nmHandler(cmd, stdin) : { code: 127, out: "", err: "nmcli: not found" }
            if (reply === null) {
                nmHung.push(proc)             // stays running until the manager stops it
                return
            }
            nmRunning--
            finish(proc, reply.code, reply.out || "", reply.err || "")
        })
    }

    // Global names of Hyprland's Lua: DYNOSHELL_CONFIG while DynoShell is its
    // config, and the marks of the files it has loaded (HyprEval.unlessLoaded).
    property var hyprGlobals: ({})
    property int hyprSkipped: 0           // calls that did nothing for that reason

    // What `hyprctl reload` finds: like `files`, but only once it is written.
    property var disk: ({})

    function evalLua(lua) {
        hyprEvals = hyprEvals.concat([lua])
        const guard = /^if not \(DYNOSHELL_CONFIG and (\w+) == "(\w+)"\) then\n([\s\S]*)\nend ?$/.exec(lua)
        if (guard) {
            if (hyprGlobals.DYNOSHELL_CONFIG && hyprGlobals[guard[1]] === guard[2]) {
                hyprSkipped++
                return ""
            }
            const seen = hyprEvals
            const answer = evalLua(guard[3])
            hyprEvals = seen
            return answer
        }
        if (gestureClash !== "" && lua.indexOf("hl.gesture({") >= 0 && lua.indexOf('direction = "' + gestureClash + '"') >= 0)
            return "error: hl.gesture: Gesture will be overshadowed by a previous gesture."
        if (hyprEvalFails !== null && lua.indexOf("local bad = {}") < 0) {
            const refused = hyprEvalFails(lua)
            if (refused !== "")
                return refused
        }
        if (lua.indexOf("hl.monitor(") >= 0) {
            lua.split("\n").forEach(line => applyMonitorLua(line))
            return ""
        }
        // Several binds in one call: one on each line.
        const lines = lua.split("\n").filter(l => l.indexOf("local free = function(") !== 0 && l.indexOf("local bad = {}") !== 0 && l.indexOf("if #bad > 0") !== 0)
        if (lines.length > 1 && lines.every(l => /^(hl\.bind\("|free\()/.test(l))) {
            const before = hyprEvals
            let bad = ""
            for (const l of lines) {
                const said = evalLua(l)
                if (said !== "" && lua.indexOf("local bad = {}") < 0) { hyprEvals = before; return said }     // the rest is not run
                bad = bad || said
            }
            hyprEvals = before
            return bad
        }
        // free({ names of a key }, { modifiers }): the names of the bind, whatever their order.
        let m = /^free\(\{ (.*) \}, \{ (.*) \}\)$/.exec(lines[0])
        if (m) {
            const keys = m[1].split(", "), mods = m[2].trim() === "" ? "" : m[2].split(", ").map(t => JSON.parse(t)).sort().join()
            const next = Object.assign({}, hyprBinds)
            Object.keys(next).forEach(text => {
                const parts = (text.split(" + ")), key = parts.pop()
                if (parts.sort().join() === mods && keys.indexOf(key.charAt(0) === "(" ? key.replace(/'/g, '"') : JSON.stringify(key)) >= 0)
                    delete next[text]
            })
            hyprBinds = next
            return ""
        }
        if (lua.indexOf("hl.dsp.submap(") >= 0) {
            const def = /hl\.define_submap\("([^"]+)"/.exec(lua)
            if (def) {
                const defined = Object.assign({}, hyprSubmaps)
                defined[def[1]] = (defined[def[1]] || 0) + 1
                hyprSubmaps = defined
            }
            // The last submap dispatch of the chunk decides (the safety timer is not modelled).
            const enter = /hl\.dispatch\(hl\.dsp\.submap\("([^"]+)"\)\)/.exec(lua)
            if (enter) {
                const name = enter[1] === "reset" ? "" : enter[1]
                if (name !== "" && !hyprSubmaps[name])
                    return "error: Cannot set submap " + name + ", submap doesn't exist (wasn't registered!)"
                setSubmap(name)
            }
            return ""
        }
        m = /^hl\.bind\("([^"]*)", hl\.dsp\.exec_cmd\("(.*)"\)(?:, \{ description = "[^"]*" \})?\)$/.exec(lua)
        if (m) {
            const next = Object.assign({}, hyprBinds)
            next[m[1]] = (next[m[1]] || []).concat([m[2]])
            hyprBinds = next
            return ""
        }
        // A shortcut for windows: a dispatcher or a function (R70).
        // The wheel's name is worked out when the line runs: `"SUPER + " .. (...)`.
        lua = lua.replace(/^hl\.bind\("([^"]*)" \.\. (\(hl\.get_config.*?\)), /, (all, mods, name) => "hl.bind(" + JSON.stringify(mods + name.replace(/"/g, "'")) + ", ")
        m = /^hl\.bind\("([^"]*)", (.*), \{ description = "([^"]*)"(?:, (?:mouse|repeating|locked) = true)* \}\)$/.exec(lua)
        if (m) {
            const next = Object.assign({}, hyprBinds)
            next[m[1]] = (next[m[1]] || []).concat([m[2]])
            hyprBinds = next
        }
        return ""
    }

    // Hyprland's monitors (DisplayManager tests): `hyprctl -j monitors all`
    // entries; hl.monitor({...}) lines change them like Hyprland would.
    property var hyprMonitors: []
    property int hyprMonitorsExit: 0
    function applyMonitorLua(line) {
        const out = /output = "([^"]+)"/.exec(line)
        if (!out)
            return
        const mon = hyprMonitors.find(x => x.name === out[1])
        if (!mon)
            return
        const field = (name, quoted) => {
            const r = quoted ? new RegExp(name + ' = "([^"]*)"').exec(line) : new RegExp(name + " = (-?[0-9]+|true|false)").exec(line)
            return r ? r[1] : null
        }
        if (field("disabled") === "true") { mon.disabled = true; return }
        mon.disabled = false
        const mode = field("mode", true)
        if (mode && mode !== "preferred") {
            const p = /^(\d+)x(\d+)(?:@([\d.]+))?$/.exec(mode)
            if (p) { mon.width = Number(p[1]); mon.height = Number(p[2]); if (p[3]) mon.refreshRate = Number(p[3]) }
        }
        const pos = field("position", true)
        if (pos && pos !== "auto") { const p = pos.split("x"); mon.x = Number(p[0]); mon.y = Number(p[1]) }
        const scale = field("scale", true)
        if (scale && scale !== "auto") mon.scale = Number(scale)
        if (field("transform") !== null) mon.transform = Number(field("transform"))
        if (field("vrr") !== null) mon.vrr = Number(field("vrr")) > 0
        if (field("bitdepth") !== null) mon.currentFormat = field("bitdepth") === "10" ? "XRGB2101010" : "XRGB8888"
        const mirror = field("mirror", true)
        if (mirror !== null) mon.mirrorOf = mirror === "" ? "none" : mirror
        hyprMonitors = hyprMonitors.slice()
    }

    // Night light: whether hyprsunset is running (`pgrep -x hyprsunset`),
    // the user's own one, and what its socket received.
    property bool sunsetRunning: false
    property var sunsetCalls: []
    property string sunsetReply: "ok"
    property bool sunsetInstalled: true
    function sunsetProcs() { return longRunning.filter(p => p.command[0] === "hyprsunset") }

    // Wallpaper: what `find` lists, and the wallpaper programs running
    // (`pgrep -l -x`, `pkill -x`).
    property string findOutput: ""
    property int findExit: 0
    property var findDirs: []
    property var wallpaperTools: []

    // systemd-timedated (`timedatectl`): its state, the zones it knows, the
    // UTC offsets `date +%z` gives per zone, and the answer to a change
    // (0 = allowed; otherwise timeError is printed).
    // Power: notify-send and hypridle.
    property bool notifyInstalled: true
    property bool hypridleRunning: false
    property var timeState: ({ Timezone: "Asia/Jakarta", LocalRTC: "no", CanNTP: "yes", NTP: "yes", NTPSynchronized: "yes" })
    property var timeZones: ["Asia/Jakarta", "Asia/Tokyo", "Europe/Paris", "America/New_York", "Australia/Perth", "UTC"]
    property var zoneOffsets: ({ "Asia/Jakarta": "+0700", "Asia/Tokyo": "+0900", "Europe/Paris": "+0100", "America/New_York": "-0500", "Australia/Perth": "+0800", "UTC": "+0000" })
    property int timeChangeExit: 0
    property string timeError: "Failed to set time zone: Interactive authentication required."
    property bool timedatectlInstalled: true

    // Hyprland changes submap and announces it on its event socket.
    function setSubmap(name) {
        hyprSubmap = name
        Qt.callLater(() => Hyprland.rawEvent({ name: "submap", data: name }))
    }

    // `j/binds`: the person's binds plus DynoShell's own (by description).
    function bindsJson() {
        const own = Object.keys(hyprBinds).map(keys => {
            const parts = keys.split(" + ")
            const bits = { SUPER: 64, SHIFT: 1, CTRL: 4, ALT: 8 }
            const mask = parts.slice(0, -1).reduce((m, p) => m | (bits[p] || 0), 0)
            return { modmask: mask, key: parts[parts.length - 1], submap: "", mouse: false,
                     catch_all: false, description: "DynoShell: x", dispatcher: "function: 0x1", arg: "1" }
        })
        return hyprUserBinds.concat(own)
    }

    // The answer to `hyprctl --batch "j/binds;binds"`, laid out as Hyprland does. A
    // bind of the person with a `written` key ("SUPER + code:11") has it in the text only.
    function bindsAnswer() {
        const binds = bindsJson()
        const json = "[" + binds.map(b => "\n{\n    " + Object.keys(b).filter(k => k !== "written")
            .map(k => JSON.stringify(k) + ": " + JSON.stringify(b[k])).join(",\n    ") + "\n}").join(",") + "]"
        return json + "\n\n\n" + binds.map(b => "bind\n\tmodmask: " + b.modmask + "\n\tsubmap: " + (b.submap || "")
            + "\n\tkey: " + (b.written || b.key) + "\n\tkeycode: " + (b.keycode || 0) + "\n\tcatchall: false\n\tdescription: "
            + (b.description || "") + "\n\tdispatcher: " + b.dispatcher + "\n\targ: " + b.arg + "\n\n").join("")
    }

    function pactlProcs() { return longRunning.filter(p => p.command[0] === "pactl") }

    // `udevadm monitor` model (SystemLevelsManager backlight events, R53):
    // off = exits at once, as an unknown program does.
    property bool udevAvailable: false
    function udevProcs() { return longRunning.filter(p => p.command[0] === "udevadm") }
    function emitBacklight(line) {
        udevProcs().forEach(p => p.stdout.read(line))
    }

    // Feeds one output line to the running `pactl subscribe`.
    function emitPactl(line) {
        pactlProcs().forEach(p => p.stdout.read(line))
    }

    // The running `pactl subscribe` dies on its own (no change to `running`).
    function killPactl() {
        pactlProcs().forEach(p => {
            longRunning.splice(longRunning.indexOf(p), 1)
            Qt.callLater(() => p.exited(1, 0))
        })
    }

    // Language centre model (LanguageManager tests).
    property var localeValues: ({ LANG: "en_US.UTF-8" })   // what `localectl status` shows
    property string localeList: "C.UTF-8\nde_DE.UTF-8\nen_US.UTF-8\nid_ID.UTF-8\n"
    property int localeExit: 0           // non-zero: every localectl call fails
    property string localeError: ""
    property bool localeHang: false      // `localectl set-locale` never answers (password window left open)
    property bool fcitxUp: true          // fcitx5 answers on the session bus
    property int fcitxStateValue: 2
    property string fcitxCurrentName: "keyboard-us"
    property var fcitxGroupItems: [["keyboard-us", ""], ["mozc", ""]]
    property var fcitxAll: [["keyboard-us", "English (US)", "", "input-keyboard", "en", "en", false],
                            ["mozc", "Mozc", "Mozc", "fcitx-mozc", "あ", "ja", true],
                            ["pinyin", "Pinyin", "拼音", "fcitx-pinyin", "拼", "zh_CN", true]]
    property int fcitxSetExit: 0
    property string configStatus: "main=/h/.config/hypr/hyprland.lua\nown=no\nwanted=no\nprovider=lua\nexplicit=\nnow=lua\n"
    property var configAsked: []
    property string dictionaryListing: "en_US.aff\nen_US.dic\nde_DE_frami.dic\nhyph_de.dic\n"

    function startLanguage(proc, cmd) {
        if (cmd[0] === "localectl") {
            if (localeExit !== 0)
                return finish(proc, localeExit, "", localeError)
            if (cmd[1] === "status") {
                const lines = Object.keys(localeValues).map((k, i) => (i === 0 ? "System Locale: " : "               ") + k + "=" + localeValues[k])
                return finish(proc, 0, lines.join("\n") + "\n    VC Keymap: us\n")
            }
            if (cmd[1] === "list-locales")
                return finish(proc, 0, localeList)
            if (cmd[1] === "set-locale") {
                if (localeHang)
                    return
                const next = {}
                cmd.slice(2).forEach(a => { const at = a.indexOf("="); next[a.slice(0, at)] = a.slice(at + 1) })
                return finish(proc, 0, "", "", () => { localeValues = next })
            }
        } else if (cmd[0] === "busctl") {
            if (!fcitxUp)
                return finish(proc, 1, "", "Call failed: The name org.fcitx.Fcitx5 was not provided by any .service files\n")
            const method = cmd[7]
            const answer = data => finish(proc, 0, JSON.stringify(data))
            if (method === "State") return answer({ type: "i", data: [fcitxStateValue] })
            if (method === "CurrentInputMethodGroup") return answer({ type: "s", data: ["Default"] })
            if (method === "InputMethodGroupInfo") return answer({ type: "sa(ss)", data: ["keyboard-us", fcitxGroupItems] })
            if (method === "CurrentInputMethod") return answer({ type: "s", data: [fcitxCurrentName] })
            if (method === "AvailableInputMethods") return answer({ type: "a(ssssssb)", data: [fcitxAll] })
            if (method === "SetCurrentIM") return finish(proc, 0, "", "", () => { fcitxCurrentName = cmd[9] })
            if (method === "Toggle") return finish(proc, 0, "", "", () => { fcitxStateValue = fcitxStateValue === 2 ? 1 : 2 })
            if (method === "Configure") return finish(proc, 0, "")
            if (method === "SetInputMethodGroupInfo") {
                if (fcitxSetExit !== 0)
                    return finish(proc, fcitxSetExit, "", "Call failed: Access denied\n")
                const count = Number(cmd[11])
                const items = []
                for (let i = 0; i < count; i++)
                    items.push([cmd[12 + i * 2], cmd[13 + i * 2]])
                return finish(proc, 0, "", "", () => { fcitxGroupItems = items })
            }
            return finish(proc, 1, "", "Unknown method " + method + "\n")
        } else if (cmd[0] === "cat" && cmd[1] === "--") {
            const text = files[String(cmd[2])]
            return text === undefined ? finish(proc, 1, "", "cat: " + cmd[2] + ": No such file or directory\n") : finish(proc, 0, text)
        } else if (cmd[0] === "sh" && String(cmd[2]).indexOf("hunspell") >= 0) {
            return finish(proc, 0, dictionaryListing)
        }
        return false
    }

    function reset() {
        pactlBroken = false; pactlSources = ""; pactlRecorders = ""
        hyprMonitors = []; hyprMonitorsExit = 0; sunsetRunning = false; sunsetCalls = []; sunsetReply = "ok"; sunsetInstalled = true; findOutput = ""; findExit = 0; findDirs = []; timeState = { Timezone: "Asia/Jakarta", LocalRTC: "no", CanNTP: "yes", NTP: "yes", NTPSynchronized: "yes" }; timeChangeExit = 0; timedatectlInstalled = true; wallpaperTools = []; notifyInstalled = true; hypridleRunning = false
        audio = null; audioExit = 0; audioError = ""; audioCardsExit = 0; audioServices = "active\nactive\nactive\n"
        audioRestarts = 0; audioAfterRestart = null; paplayExit = 0; parecordExit = 124
        log = []; dndOn = false; makoModes = []; notificationsJson = "[]"; longRunning = []; udevAvailable = false; missingPrograms = []; handler = null; signalLog = []; ignoredSignals = []
        hyprBinds = ({}); hyprReply = "ok"; hyprExit = 0; hyprHang = false; files = ({}); fileWrites = 0; passwdLine = ""
        hyprUserBinds = []; hyprSubmap = ""; hyprSubmaps = ({}); hyprBindsExit = 0; hyprBindsHang = false
        hyprEvals = []; hyprReloads = 0; hyprDescribesOld = false; hyprOptions = ({}); hyprOptionsAfterReload = null; hyprDescribed = null; hyprDescribedAfterReload = null; hyprEvalFails = null; hyprFileAtReload = null; saveFails = false; holdReads = false; heldReads = []; layoutExit = 0
        hyprMice = []; setcursorCalls = []; gestureClash = ""; themeScanOutput = ""; themeReadOutput = ""; themeReadArgs = []
        hasInternalPanel = true; internalPercent = 50; ddcDisplays = []; ddcSilent = []; ddcError = ""; holding = []
        wpctlVolume = 0.45; wpctlError = ""; holdSets = false; held = []
        screencopyReady = true
        nmHandler = null; nmMissing = false; nmCalls = []; nmRunning = 0; nmMaxRunning = 0; nmHung = []
        localeValues = ({ LANG: "en_US.UTF-8" }); localeExit = 0; localeError = ""; localeHang = false
        fcitxUp = true; fcitxStateValue = 2; fcitxCurrentName = "keyboard-us"; fcitxGroupItems = [["keyboard-us", ""], ["mozc", ""]]; fcitxSetExit = 0
    }

    function release() {
        const pending = held
        held = []
        pending.forEach(entry => finish(entry.proc, 0, undefined, undefined, entry.apply))
    }

    function ddcDisplay(bus) { return ddcDisplays.find(d => d.bus === bus) }

    // Runs that still have to end. One that is stopped (`running = false`) ends with SIGTERM's
    // code, as with Quickshell; one that never started says nothing.
    property var alive: []
    function left(proc) {
        const at = alive.indexOf(proc)
        if (at >= 0)
            alive.splice(at, 1)
        return at >= 0
    }

    function finish(proc, code, stdoutText, errorText, apply) {
        left(proc)
        Qt.callLater(() => {
            if (apply)
                apply()
            if (stdoutText !== undefined && proc.stdout) {
                proc.stdout.text = stdoutText
                proc.stdout.streamFinished()
            }
            if (errorText !== undefined && proc.stderr)
                proc.stderr.text = errorText
            proc.running = false
            proc.exited(code, 0)
        })
    }

    // Set commands can be held back to test coalescing.
    function finishSet(proc, apply) {
        if (holdSets)
            held.push({ proc: proc, apply: apply })
        else
            finish(proc, 0, undefined, undefined, apply)
    }

    // Programs that are "not installed": like Quickshell, the process only
    // stops running and sends no `exited` (R53).
    property var missingPrograms: []

    // A test's own answers: a function(cmd) that returns null (not mine) or
    // { code, out, err }. Asked before every built-in answer (R54).
    property var handler: null
    // Processes a handler answered with { hold: true }: they keep "playing"
    // until signalled, then end as a killed process would (exit code 15).
    property var holding: []
    // Signals sent to processes (Process.signal), and the ones a process ignores,
    // like a wf-recorder that never answers SIGINT. SIGKILL (9) cannot be ignored.
    property var signalLog: []
    property var ignoredSignals: []

    function signal(proc, number) {
        signalLog.push(number)
        if (number !== 9 && ignoredSignals.indexOf(number) >= 0)
            return
        stop(proc)
    }

    function start(proc) {
        const cmd = proc.command || []
        log.push(cmd.join(" "))
        left(proc)

        if (missingPrograms.indexOf(cmd[0]) >= 0) {
            Qt.callLater(() => { proc.running = false })
            return
        }

        alive.push(proc)

        const own = handler ? handler(cmd) : null
        if (own && own.hold) {
            if (own.out !== undefined && proc.stdout)
                proc.stdout.text = own.out
            holding.push(proc)
            return
        }
        if (own) {
            finish(proc, own.code || 0, own.out || "", own.err || "")
            return
        }

        // Which terminals are installed (SystemShortcuts.INSTALLED_TERMINALS).
        if (cmd[0] === "sh" && cmd[3] === "terminals") {
            finish(proc, 0, "foot\nkitty\n")
            return
        }

        // scripts/hyprland-config.sh: what `status` says, and what was asked.
        if (cmd[0] === "env" && String(cmd[3]).indexOf("hyprland-config.sh") >= 0) {
            configAsked = configAsked.concat([cmd.slice(4).join(" ")])
            // Its file is in place after `take`; whether Hyprland loaded it is up to the test.
            if (cmd[4] === "take")
                configStatus = configStatus.replace("own=no", "own=yes").replace("wanted=no", "wanted=yes")
            else if (cmd[4] === "back")
                configStatus = configStatus.replace("own=yes", "own=no").replace("wanted=yes", "wanted=no")
            finish(proc, 0, cmd[4] === "status" ? configStatus : cmd[4] === "read" ? "@@dynoshell home /h\n\n@@dynoshell end\n" : "")
            return
        }

        if (cmd[0] === "localectl" || cmd[0] === "busctl" || (cmd[0] === "cat" && cmd[1] === "--")
            || (cmd[0] === "sh" && String(cmd[2]).indexOf("hunspell") >= 0)) {
            startLanguage(proc, cmd)
        } else if (cmd[0] === "nmcli"
            || (cmd[0] === "sh" && cmd[1] === "-c" && (String(cmd[2]).indexOf("passwd-file") >= 0 || String(cmd[2]).indexOf("wl-copy") >= 0))) {
            startNm(proc, cmd)
        } else if (cmd[0] === "hyprctl" && cmd[1] === "eval") {
            if (hyprHang)
                return
            if (hyprReply === "ok" && hyprExit === 0) {
                const error = evalLua(String(cmd[2]))
                finish(proc, 0, (error || "ok") + "\n")
                return
            }
            finish(proc, hyprExit, hyprReply + "\n")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "-j" && cmd[2] === "monitors") {
            finish(proc, hyprMonitorsExit, hyprMonitorsExit === 0 ? JSON.stringify(hyprMonitors) : "", hyprMonitorsExit === 0 ? "" : "HYPRLAND_INSTANCE_SIGNATURE was not set!\n")
        } else if (cmd[0] === "timedatectl") {
            if (!timedatectlInstalled)
                return finish(proc, 127, "", "execvp: No such file or directory\n")
            if (cmd[1] === "show")
                return finish(proc, 0, Object.keys(timeState).map(k => k + "=" + timeState[k]).join("\n") + "\nTimeUSec=Sun 2026-12-20 14:05:00 WIB\n")
            if (cmd[1] === "list-timezones")
                return finish(proc, 0, timeZones.join("\n") + "\n")
            if (timeChangeExit !== 0)
                return finish(proc, timeChangeExit, "", timeError + "\n")
            if (cmd[1] === "set-timezone") {
                if (timeZones.indexOf(cmd[2]) < 0)
                    return finish(proc, 1, "", "Failed to set time zone: Invalid or not installed time zone '" + cmd[2] + "'\n")
                return finish(proc, 0, "", "", () => { const n = Object.assign({}, timeState); n.Timezone = cmd[2]; timeState = n })
            }
            if (cmd[1] === "set-ntp") {
                if (timeState.CanNTP !== "yes")
                    return finish(proc, 1, "", "Failed to set ntp: NTP not supported\n")
                return finish(proc, 0, "", "", () => { const n = Object.assign({}, timeState); n.NTP = cmd[2] === "true" ? "yes" : "no"; n.NTPSynchronized = n.NTP; timeState = n })
            }
            if (cmd[1] === "set-time") {
                if (timeState.NTP === "yes")
                    return finish(proc, 1, "", "Failed to set time: Automatic time synchronization is enabled\n")
                return finish(proc, 0, "")
            }
            return finish(proc, 1, "", "Unknown command verb " + cmd[1] + ".\n")
        } else if (cmd[0] === "env" && String(cmd[1]).indexOf("TZ=") === 0 && cmd[2] === "date") {
            const zone = String(cmd[1]).slice(3)
            return finish(proc, 0, (zoneOffsets[zone] || "+0000") + "\n")
        } else if (cmd[0] === "find" && cmd.indexOf("-maxdepth") >= 0 && cmd[cmd.indexOf("-maxdepth") + 1] === "0") {
            // Which of the given folders exist (`findDirs`); missing ones are an error.
            const asked = cmd.slice(2, cmd.indexOf("-maxdepth"))
            const there = asked.filter(p => findDirs.indexOf(p) >= 0)
            finish(proc, there.length === asked.length ? 0 : 1, there.map(p => p + "\n").join(""),
                   asked.filter(p => findDirs.indexOf(p) < 0).map(p => "find: '" + p + "': No such file or directory\n").join(""))
        } else if (cmd[0] === "find") {
            finish(proc, findExit, findOutput, findExit !== 0 ? "find: '" + cmd[2] + "': No such file or directory\n" : "")
        } else if (cmd[0] === "pgrep" && cmd[1] === "-l") {
            finish(proc, wallpaperTools.length > 0 ? 0 : 1, wallpaperTools.map((n, i) => (100 + i) + " " + n).join("\n") + "\n")
        } else if (cmd[0] === "pkill" && cmd[1] === "-x") {
            const was = wallpaperTools.length
            wallpaperTools = wallpaperTools.filter(n => n !== cmd[2])
            finish(proc, wallpaperTools.length < was ? 0 : 1, "")
        } else if (cmd[0] === "notify-send") {
            finish(proc, notifyInstalled ? 0 : 127, "", notifyInstalled ? "" : "execvp: No such file or directory\n")
        } else if (cmd[0] === "pgrep" && cmd[2] === "hypridle") {
            finish(proc, hypridleRunning ? 0 : 1, hypridleRunning ? "777\n" : "")
        } else if (cmd[0] === "pgrep" && cmd[2] === "hyprsunset") {
            finish(proc, sunsetRunning ? 0 : 1, sunsetRunning ? "4242\n" : "")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "hyprsunset") {
            sunsetCalls = sunsetCalls.concat([cmd.slice(2).join(" ")])
            finish(proc, 0, sunsetReply + "\n")
        } else if (cmd[0] === "hyprsunset") {
            if (!sunsetInstalled)
                finish(proc, 127, "", "")
            else
                longRunning.push(proc)
        } else if (cmd[0] === "hyprctl" && cmd[1] === "--batch" && cmd[2] === "j/binds;binds") {
            if (hyprBindsHang)
                return
            finish(proc, hyprBindsExit, hyprBindsExit === 0 ? bindsAnswer() : "", hyprBindsExit === 0 ? "" : "hyprctl: no socket")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "submap") {
            finish(proc, 0, (hyprSubmap === "" ? "default" : hyprSubmap) + "\n")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "-j" && cmd[2] === "devices") {
            finish(proc, 0, JSON.stringify({ mice: hyprMice, keyboards: [], tablets: [], touch: [], switches: [] }))
        } else if (cmd[0] === "hyprctl" && cmd[1] === "setcursor") {
            setcursorCalls = setcursorCalls.concat([cmd.slice(2).join(" ")])
            finish(proc, 0, "ok\n")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("manifest.hl") >= 0) {
            finish(proc, 0, themeScanOutput)
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("shift 4") >= 0) {
            themeReadArgs = cmd.slice(4)
            finish(proc, 0, themeReadOutput)
        } else if (cmd[0] === "hyprctl" && cmd[1] === "devices") {
            finish(proc, 0, '{"keyboards":[{"name":"fake-keyboard","main":true,"active_keymap":"English (US)"}]}')
        } else if (cmd[0] === "hyprctl" && cmd[1] === "getoption") {
            finish(proc, 0, hyprOptions[String(cmd[2])] || (String(cmd[2]) === "input:kb_variant" ? '{"str":""}' : '{"str":"us,id"}'))
        } else if (cmd[0] === "hyprctl" && cmd[1] === "reload") {
            if (hyprHang)
                return
            if (hyprExit === 0 && hyprReply === "ok") {
                hyprReloads++
                hyprFileAtReload = Object.assign({}, disk)
                // A reload makes Hyprland forget run-time options: it holds the person's own config again.
                if (hyprOptionsAfterReload !== null)
                    hyprOptions = hyprOptionsAfterReload
                if (hyprDescribedAfterReload !== null)
                    hyprDescribed = hyprDescribedAfterReload
            }
            finish(proc, hyprExit, hyprReply + "\n")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("input.lua.tmp") >= 0) {
            // InputManager writing the keyboard layouts (cmd[3]=program name, 4=dir, 5=lua, 6=file text).
            if (layoutExit === 0)
                files[String(cmd[4]) + "/input.lua"] = String(cmd[6])
            finish(proc, layoutExit, "")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("hyprctl -j clients") >= 0 && hyprBusy > 0) {
            hyprBusy--
            finish(proc, 6, "Hyprland IPC didn't respond in time\n" + cmd[4] + "\n", "")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("hyprctl -j clients") >= 0) {
            finish(proc, 0, (cmd[3] === "dynoshell-modes" ? [hyprClients, hyprScreens] : cmd[3] === "dynoshell-windows" ? [hyprClients, hyprOpenWorkspaces] : [hyprClients, hyprLayers, hyprAnimations, hyprOpenWorkspaces, hyprScreens]).map(part => JSON.stringify(part)).join("\n" + cmd[4] + "\n") + "\n", "")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("getoption") >= 0) {
            if (hyprSilent > 0) {
                hyprSilent--
                finish(proc, 0, "\n".repeat(cmd.length - 4) + "@descriptions\n\n\n@values\n")
                return
            }
            // One answer per option, in order (an unknown option gives an empty line).
            const answer = cmd.slice(4).map(name => hyprOptions[name] || "").join("\n") + "\n"
                + (String(cmd[2]).indexOf("@descriptions") >= 0 ? "@descriptions\n" + (hyprDescribed !== null ? descriptionsText() : "") : "")
                + (String(cmd[2]).indexOf("@values") >= 0 ? "\n@values\n" + valuesText() : "")
            if (holdReads)
                heldReads.push({ proc: proc, text: answer })   // the answer is what Hyprland holds NOW
            else
                finish(proc, 0, answer)
        } else if (cmd[0] === "sh" && String(cmd[2]).indexOf("for f in /proc/[0-9]*/comm") === 0) {
            finish(proc, 0, notificationProgram === "" ? "" : notificationProgram + "\n")
        } else if (cmd[0] === "sh" && String(cmd[2]).indexOf("/dynoshell-modes") >= 0) {
            if (cmd[3] === "dynoshell-modes") ownModes = cmd.slice(4)
            finish(proc, 0, ownModes.join("\n") + "\n")
        } else if (cmd[0] === "makoctl" && cmd[1] === "mode" && cmd.length === 2) {
            finish(proc, 0, ["default"].concat(dndOn ? ["do-not-disturb"] : [], makoModes).join("\n") + "\n")
        } else if (cmd[0] === "makoctl" && cmd[1] === "list") {
            finish(proc, 0, notificationsJson)
        } else if (cmd[0] === "pactl" && cmd[1] === "--format=json") {
            if (audioExit !== 0 || audio === null)
                finish(proc, audioExit !== 0 ? audioExit : 1, "", audioError !== "" ? audioError : "Connection failure: Connection refused\n")
            else
                finish(proc, 0, audioJson(cmd[2] === "info" ? "info" : String(cmd[3])))
        } else if (cmd[0] === "pactl" && cmd[1] === "move-sink-input") {
            finishSet(proc, () => { if (audio) { const st = audio.streams.find(x => String(x.index) === String(cmd[2])); const d = audio.sinks.find(x => x.name === cmd[3]); if (st && d) st.sink = d.index } })
        } else if (cmd[0] === "systemctl" && cmd[1] === "--user" && cmd[2] === "is-active") {
            finish(proc, audioServices.indexOf("inactive") >= 0 || audioServices.indexOf("failed") >= 0 ? 3 : 0, audioServices)
        } else if (cmd[0] === "systemctl" && cmd[1] === "--user" && cmd[2] === "restart") {
            finish(proc, 0, "", "", () => { audioRestarts++; audioServices = "active\nactive\nactive\n"; audioExit = 0; if (audioAfterRestart) audio = audioAfterRestart })
        } else if (cmd[0] === "cat" && cmd[1] === "/proc/asound/cards") {
            finish(proc, files[cmd[1]] === undefined ? 1 : 0, files[cmd[1]] || "")
        } else if (cmd[0] === "paplay") {
            finish(proc, paplayExit, "", paplayExit !== 0 ? "Connection failure: Connection refused\n" : "")
        } else if (cmd[0] === "timeout" && cmd[4] === "parecord") {
            finish(proc, parecordExit, "", parecordExit !== 124 && parecordExit !== 0 ? "Stream error: No such entity\n" : "")
        } else if (cmd[0] === "pactl" && String(cmd[1]).indexOf("set-") === 0) {
            finishSet(proc, () => { if (audio) audioSet(cmd) })
        } else if (cmd[0] === "pactl" && cmd[1] === "list") {
            finish(proc, pactlBroken ? 1 : 0, cmd[3] === "sources" ? pactlSources : pactlRecorders)
        } else if (cmd[0] === "pactl" && pactlBroken) {
            Qt.callLater(() => proc.exited(127, 0))
        } else if (cmd[0] === "dbus-monitor" || cmd[0] === "pactl") {
            longRunning.push(proc)
        } else if (cmd[0] === "makoctl" && cmd[1] === "mode") {
            for (let i = 2; i + 1 < cmd.length; i += 2) {
                if (cmd[i + 1] === "do-not-disturb")
                    dndOn = cmd[i] === "-a"
                else
                    makoModes = makoModes.filter(m => m !== cmd[i + 1]).concat(cmd[i] === "-a" ? [cmd[i + 1]] : [])
            }
            finish(proc, 0)
        } else if (cmd[0] === "brightnessctl" && cmd[1] !== "--class=backlight") {
            // Without the class filter a real brightnessctl would also touch LEDs.
            finish(proc, 1, "")
        } else if (cmd[0] === "brightnessctl" && cmd[2] === "-m") {
            if (hasInternalPanel)
                finish(proc, 0, "kbd_backlight,leds,0,0%,3\nintel_backlight,backlight," + internalPercent * 10 + "," + internalPercent + "%,1000\n")
            else
                finish(proc, 1, "")
        } else if (cmd[0] === "brightnessctl" && cmd[2] === "set") {
            const value = parseInt(cmd[3])
            finishSet(proc, () => { internalPercent = value })
        } else if (cmd[0] === "wpctl" && cmd[1] === "get-volume") {
            if (wpctlError !== "")
                finish(proc, 1, "", wpctlError + "\n")
            else
                finish(proc, 0, "Volume: " + wpctlVolume.toFixed(2) + "\n")
        } else if (cmd[0] === "wpctl" && cmd[1] === "set-volume") {
            const level = parseFloat(cmd[cmd.length - 1])
            finishSet(proc, () => { wpctlVolume = level })
        } else if (cmd[0] === "ddcutil" && cmd[1] === "detect") {
            const about = d => "\n   I2C bus:  /dev/i2c-" + d.bus + (d.output ? "\n   DRM connector:  card1-" + d.output : "") + "\n   Monitor:  FAK:Fake " + d.bus + ":1\n"
            if (ddcError !== "")
                finish(proc, 1, "", ddcError + "\n")
            else
                finish(proc, 0, ddcDisplays.map((d, i) => "Display " + (i + 1) + about(d)).concat(ddcSilent.map(d => "Invalid display" + about(d))).join("\n"))
        } else if (cmd[0] === "ddcutil" && cmd[3] === "getvcp") {
            const display = ddcDisplay(parseInt(cmd[2]))
            finish(proc, display ? 0 : 1, !display ? "" : display.value === undefined ? "VCP 10 ERR\n" : "VCP 10 C " + display.value + " " + display.max + "\n")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("setvcp") >= 0) {
            const targets = cmd.slice(4)
            if (!holdSets && targets.some(t => !ddcDisplay(parseInt(t))))
                finish(proc, 1, "", "Display not found\n")
            else finishSet(proc, () => targets.forEach(t => {
                const parts = t.split(":")
                const display = ddcDisplay(parseInt(parts[0]))
                if (display)
                    display.value = parseInt(parts[1])
            }))
        } else if (cmd[0] === "getent" && cmd[1] === "passwd") {
            finish(proc, passwdLine !== "" ? 0 : 2, passwdLine)
        } else if (cmd[0] === "udevadm" && cmd[1] === "monitor" && udevAvailable) {
            longRunning.push(proc)       // stays "running" until stopped
        } else if (cmd[0] === "systemd-inhibit") {
            longRunning.push(proc)       // stays "running" until stopped
        } else {
            finish(proc, 0, "")
        }
    }

    function stop(proc) {
        const wasAlive = left(proc)
        const held = holding.indexOf(proc)
        if (held >= 0) {
            holding.splice(held, 1)
            Qt.callLater(() => { proc.running = false; proc.exited(15, 0) })
            return
        }
        const hung = nmHung.indexOf(proc)
        if (hung >= 0) {
            nmHung.splice(hung, 1)
            nmRunning--
        }
        const index = longRunning.indexOf(proc)
        if (index < 0) {
            if (wasAlive)
                proc.exited(15, 1)   // Quickshell: `exited`, then the end of `running`
            return
        }
        longRunning.splice(index, 1)
        Qt.callLater(() => proc.exited(0, 0))
    }
}
