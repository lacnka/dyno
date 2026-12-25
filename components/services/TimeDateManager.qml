import QtQuick
import "../data/TimeDate.js" as TimeDate

// The system clock's time zone and network time (systemd-timedated through
// `timedatectl`; a change asks for the administrator password through the
// polkit agent, never here) and the offsets of the world clocks.
//
// Light by design: `timedatectl show` runs once when Settings > Date & Time
// opens and after a change; the time zone list is read once, when a search
// first needs it; a world clock's offset is read once (`env TZ=... date +%z`)
// when the page or the calendar shows it, and again every hour while shown
// (summer time). Commands run one at a time.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // True while Settings > Date & Time is open.
    property bool monitoring: false

    // The world clocks to show (zone names) and whether anything shows them.
    property var clocks: []
    property bool clocksWanted: false

    // timedatectl show
    property var status: ({ timezone: "", localRtc: false, ntp: false, canNtp: false, synced: false })
    property bool loaded: false
    property bool available: true
    property bool busy: false
    property string message: ""
    // Set after a time zone change, until DynoShell restarts.
    property bool zoneChanged: false

    // The typed date and time were taken.
    signal timeSet()

    property var zones: []
    property bool zonesLoaded: false

    // Zone -> minutes from UTC; and ours, when they were read.
    property var offsets: ({})
    property int localOffset: -(new Date()).getTimezoneOffset()

    onMonitoringChanged: if (root.monitoring) root.refresh()
    onClocksWantedChanged: if (root.clocksWanted) root.readOffsets()
    onClocksChanged: if (root.clocksWanted) root.readOffsets()

    function refresh() {
        root.run(["timedatectl", "show"], 10000, (code, out, err) => {
            root.loaded = true
            root.available = code === 0
            if (code === 0)
                root.status = TimeDate.parseShow(out)
            else {
                root.message = TimeDate.errorMessage(err)
                console.warn("[Time] timedatectl show failed:", String(err).trim())
            }
        })
    }

    function loadZones() {
        if (root.zonesLoaded)
            return
        root.zonesLoaded = true
        root.run(["timedatectl", "list-timezones", "--no-pager"], 10000, (code, out, err) => {
            root.zones = code === 0 ? TimeDate.parseZones(out) : []
            // Asked again with the next search.
            root.zonesLoaded = code === 0
            if (code !== 0)
                console.warn("[Time] timedatectl list-timezones failed:", String(err).trim())
        })
    }

    // A change that may ask for the password: the window can stay open long.
    function change(command, waiting, done, after) {
        if (command.length === 0 || root.busy)
            return false
        root.busy = true
        root.message = waiting
        root.run(command, 300000, (code, out, err) => {
            root.busy = false
            if (code === 0) {
                root.message = done
                if (after)
                    after()
            } else {
                root.message = TimeDate.errorMessage(err)
                console.warn("[Time] " + command.slice(0, 2).join(" ") + " failed:", String(err).trim())
            }
            root.refresh()
        })
        return true
    }

    function setTimezone(zone) {
        if (zone === root.status.timezone)
            return false
        return root.change(TimeDate.setTimezoneArgs(zone), "Waiting for the administrator password…",
            "Time zone set to " + TimeDate.city(zone) + ". If the clock still shows the old time, restart DynoShell.",
            () => { root.zoneChanged = true; root.readOffsets() })
    }

    function setNtp(on) {
        return root.change(TimeDate.setNtpArgs(on), "Waiting for the administrator password…",
            on ? "The time is now set automatically." : "Automatic time is off. You can set the time by hand.")
    }

    function setTime(dateText, timeText) {
        const command = TimeDate.setTimeArgs(dateText, timeText)
        if (command.length === 0) {
            root.message = "Use a real date as YYYY-MM-DD and a time as HH:MM."
            return false
        }
        return root.change(command, "Waiting for the administrator password…", "Date and time set.", () => root.timeSet())
    }

    // ---- world clocks -------------------------------------------------------

    function readOffsets() {
        root.localOffset = -(new Date()).getTimezoneOffset()
        for (const zone of root.clocks) {
            const command = TimeDate.offsetCommand(zone)
            if (command.length === 0)
                continue
            root.run(command, 5000, (code, out, err) => {
                const minutes = code === 0 ? TimeDate.parseOffset(out) : NaN
                if (!isFinite(minutes)) {
                    console.warn("[Time] The offset of " + zone + " could not be read:", String(err || out).trim())
                    return
                }
                const next = Object.assign({}, root.offsets)
                next[zone] = minutes
                root.offsets = next
            })
        }
    }

    // Summer time starts and ends on the hour; nothing runs while hidden.
    Timer {
        interval: 3600000
        repeat: true
        running: root.clocksWanted && root.clocks.length > 0
        onTriggered: root.readOffsets()
    }

    // ---- one command at a time ----------------------------------------------

    readonly property var commands: CommandQueue { name: "Time" }

    function run(command, timeout, done) {
        root.commands.run(command, timeout, done)
    }
}
