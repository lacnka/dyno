import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool loading: false

    property var info: ({})

    property string errorMessage: ""


    // =================================
    // SYSTEM SNAPSHOT COMMAND
    // =================================

    readonly property string snapshotCommand: [

        ". /etc/os-release 2>/dev/null || true",

        "printf 'os=%s\\n' \"${PRETTY_NAME:-Linux}\"",

        "printf 'kernel=%s\\n' \"$(uname -r)\"",

        "printf 'hostname=%s\\n' \"$(uname -n)\"",

        "printf 'session=%s\\n' \"${XDG_CURRENT_DESKTOP:-${XDG_SESSION_DESKTOP:-Unknown}}\"",

        "printf 'session_type=%s\\n' \"${XDG_SESSION_TYPE:-Unknown}\"",

        "cpu=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^[[:space:]]*//')",

        "printf 'cpu=%s\\n' \"${cpu:-Unavailable}\"",

        "printf 'cpu_threads=%s\\n' \"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)\"",

        "gpu=$(lspci 2>/dev/null | grep -m1 -E 'VGA compatible controller|3D controller|Display controller' | sed 's/^[^:]*: //')",

        "printf 'gpu=%s\\n' \"${gpu:-Unavailable}\"",

        "memory=$(awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {if (t>0) printf \"%.1f|%.1f\", (t-a)/1048576, t/1048576}' /proc/meminfo)",

        "printf 'memory=%s\\n' \"${memory:-Unavailable}\"",

        "disk=$(df -Pk \"$HOME\" 2>/dev/null | awk 'NR==2 {printf \"%.1f|%.1f|%s\", $3/1048576, $2/1048576, $5}')",

        "printf 'disk=%s\\n' \"${disk:-Unavailable}\"",

        "printf 'uptime=%s\\n' \"$(cut -d. -f1 /proc/uptime)\""

    ].join("\n")

    // =================================
    // REFRESH
    // =================================

    function refresh() {

        if (
            root.loading
            || snapshotProcess.running
        )
            return

        root.loading = true
        root.errorMessage = ""

        snapshotProcess.running = true
    }

    // =================================
    // PARSE SNAPSHOT
    // =================================

    function parseSnapshot(output) {

        const result = {}

        const lines = String(output || "")
            .split(/\r?\n/)

        for (const line of lines) {

            const separator = line.indexOf("=")

            if (separator <= 0)
                continue

            const key = line.substring(0, separator)

            const value = line.substring(separator + 1).trim()

            result[key] = value
        }

        root.info = result

        root.loading = false
    }

    // =================================
    // FORMAT MEMORY
    // =================================

    function formatMemory(value) {

        const parts = String(value || "")
            .split("|")

        if (
            parts.length !== 2
            || !parts.every(part =>
                Number.isFinite(Number(part))
            )
        )
            return "Unavailable"

        return parts[0]
            + " / "
            + parts[1]
            + " GiB"
    }

    // =================================
    // FORMAT STORAGE
    // =================================

    function formatDisk(value) {

        const parts = String(value || "")
            .split("|")

        if (parts.length !== 3)
            return "Unavailable"

        return parts[0]
            + " / "
            + parts[1]
            + " GiB · "
            + parts[2]
    }

    // =================================
    // FORMAT UPTIME
    // =================================

    function formatUptime(value) {

        let seconds = Number(value)

        if (!Number.isFinite(seconds) || seconds < 0)
            return "Unavailable"

        const days = Math.floor(seconds / 86400)

        seconds %= 86400

        const hours = Math.floor(seconds / 3600)

        seconds %= 3600

        const minutes = Math.floor(seconds / 60)

        if (days > 0)
            return days + "d " + hours + "h"

        if (hours > 0)
            return hours + "h " + minutes + "m"

        return minutes + "m"
    }

    readonly property string memoryText: formatMemory(info.memory)

    readonly property string diskText: formatDisk(info.disk)

    readonly property string uptimeText: formatUptime(info.uptime)

    // =================================
    // PROCESS
    // =================================

    property var snapshotProcess: Command {


        command: ["/bin/sh", "-c", root.snapshotCommand]

        stdout: StdioCollector {

            onStreamFinished: root.parseSnapshot(this.text)
        }

        stderr: StdioCollector {
            id: snapshotErrorOutput
        }

        onExited: (exitCode, exitStatus) => {

            root.loading = false

            if (exitCode !== 0) {

                root.errorMessage = String(snapshotErrorOutput.text || "") || "Unable to retrieve system information."

                console.warn("[SystemInfo]", root.errorMessage)
            }
        }
    }
}