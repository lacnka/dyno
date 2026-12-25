import QtQuick
import Quickshell.Io

// Detects once, at startup, which optional external programs are installed.
// Mirrors scripts/check-dependencies.sh. Nothing is executed except
// `command -v`, so detection has no side effects.
QtObject {
    id: root

    // [program, feature that needs it]
    readonly property var catalog: [
        { name: "hyprctl", feature: "Keyboard layouts" },
        { name: "hyprlock", feature: "Lock (while DynoShell's lock screen is off)" },
        { name: "hyprshutdown", feature: "Log out" },
        { name: "systemctl", feature: "Shut down, restart and sleep" },
        { name: "getent", feature: "Full name on the lock screen" },
        { name: "systemd-inhibit", feature: "Caffeine" },
        { name: "makoctl", feature: "Notifications and Do Not Disturb" },
        { name: "dbus-monitor", feature: "Live notification updates" },
        { name: "wl-paste", feature: "Clipboard history" },
        { name: "wl-copy", feature: "Clipboard and screenshot copy" },
        { name: "cliphist", feature: "Clipboard history" },
        { name: "grim", feature: "Screenshot" },
        { name: "wf-recorder", feature: "Screen recording" },
        { name: "pactl", feature: "Recording microphone" },
        { name: "pw-play", feature: "Ringtones and sounds (PipeWire)" },
        { name: "paplay", feature: "Ringtones and sounds (without PipeWire)" },
        { name: "wpctl", feature: "Volume slider" },
        { name: "brightnessctl", feature: "Brightness slider and keys (built-in panel)" },
        { name: "playerctl", feature: "Play, pause and track keys" },
        { name: "ddcutil", feature: "Brightness slider and keys (external monitors)" },
        { name: "lspci", feature: "GPU name in Dashboard" },
        { name: "localsend", feature: "LocalSend" },
        { name: "python3", feature: "Updates" },
        { name: "git", feature: "Updates from the main branch" }
    ]

    property bool ready: false
    property var available: []

    readonly property var missing: root.ready
        ? root.catalog.filter(item => root.available.indexOf(item.name) < 0)
        : []

    function has(name) {
        // Until detection finishes assume present, so nothing flickers disabled.
        return !root.ready || root.available.indexOf(String(name)) >= 0
    }

    // True only once detection finished and a program this list knows was not
    // found. A program outside the list is never reported missing.
    function isMissing(name) {
        const program = String(name)
        return root.ready
            && root.catalog.some(item => item.name === program)
            && root.available.indexOf(program) < 0
    }

    // Looks again (Settings opened); until the answer is there the last one counts.
    function refresh() {
        if (!root.detectProcess.running)
            root.detectProcess.running = true
    }

    readonly property var detectProcess: Process {
        running: true

        command: [
            "sh",
            "-c",
            'for t in "$@"; do command -v "$t" >/dev/null 2>&1 && printf "%s\\n" "$t"; done; exit 0',
            "capability-manager"
        ].concat(root.catalog.map(item => item.name))

        stdout: StdioCollector {
            onStreamFinished: {
                root.available = this.text
                    .split("\n")
                    .map(line => line.trim())
                    .filter(line => line.length > 0)
                root.ready = true
            }
        }
    }
}
