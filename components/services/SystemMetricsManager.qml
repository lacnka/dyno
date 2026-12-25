import QtQuick
import Quickshell.Io
import "../data/SystemMetrics.js" as SystemMetrics

// Live CPU / memory / temperature / network readings for the dashboard.
// Polls only while `active` is true, so a closed dashboard costs nothing.
QtObject {
    id: root

    property bool active: false

    property int intervalMs: 2000
    property int historyLength: 30

    // Latest readings (null = not available on this machine).
    property var cpuPercent: null
    property var load: null
    property var tempC: null
    property var swapPercent: null
    property real downBytes: 0
    property real upBytes: 0
    property bool sampled: false

    // Histories for sparklines, oldest first.
    property var cpuHistory: []
    property var downHistory: []
    property var upHistory: []

    property var previous: null
    property double previousAt: 0

    readonly property string collectCommand: [
        "echo --cpu; head -n 1 /proc/stat",
        "echo --load; cut -d' ' -f1-3 /proc/loadavg",
        "echo --mem; grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo",
        "echo --temp; cat /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null",
        "echo --net; tail -n +3 /proc/net/dev"
    ].join("; ")

    function reset() {
        root.cpuPercent = null
        root.load = null
        root.tempC = null
        root.swapPercent = null
        root.downBytes = 0
        root.upBytes = 0
        root.sampled = false
        root.cpuHistory = []
        root.downHistory = []
        root.upHistory = []
        root.previous = null
        root.previousAt = 0
    }

    function ingest(text, now) {
        const snapshot = SystemMetrics.parseSnapshot(text)

        const seconds = root.previousAt > 0
            ? (now - root.previousAt) / 1000
            : 0

        const cpu = SystemMetrics.cpuPercent(root.previous ? root.previous.cpu : null, snapshot.cpu)

        const rate = SystemMetrics.netRate(root.previous ? root.previous.net : null, snapshot.net, seconds)

        root.load = snapshot.load
        root.tempC = snapshot.temp
        root.swapPercent = SystemMetrics.swapPercent(snapshot.mem)

        // The first sample only primes the counters.
        if (root.previous !== null) {
            root.cpuPercent = cpu
            root.downBytes = rate.down
            root.upBytes = rate.up

            root.cpuHistory = SystemMetrics.pushSample(root.cpuHistory, cpu === null ? 0 : cpu, root.historyLength)
            root.downHistory = SystemMetrics.pushSample(root.downHistory, rate.down, root.historyLength)
            root.upHistory = SystemMetrics.pushSample(root.upHistory, rate.up, root.historyLength)

            root.sampled = true
        }

        root.previous = snapshot
        root.previousAt = now
    }

    onActiveChanged: {
        if (root.active) {
            root.reset()
            root.collect()
            pollTimer.start()
        } else {
            pollTimer.stop()
        }
    }

    function collect() {
        if (collectProcess.running)
            return

        collectProcess.running = true
    }

    property var pollTimer: Timer {
        interval: root.intervalMs
        repeat: true

        onTriggered: root.collect()
    }

    property var collectProcess: Process {
        command: ["/bin/sh", "-c", root.collectCommand]

        stdout: StdioCollector {
            onStreamFinished: root.ingest(this.text, Date.now())
        }
    }
}
