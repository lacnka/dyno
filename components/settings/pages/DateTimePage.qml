import QtQuick
import Quickshell
import ".."
import "../../data/ClockFormat.js" as ClockFormat
import "../../data/TimeDate.js" as TimeDate

// Settings > Date & Time: how the clocks are written, the calendar, the
// system's time zone and network time (timedatectl, through
// TimeDateManager), and world clocks.
Column {
    id: root

    required property var settings
    required property var preferences

    // TimeDateManager, or null when the window runs without it.
    property var timeDate: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "clock", label: "Clock" }, { id: "calendar", label: "Date & calendar" }, { id: "system", label: "System time" }, { id: "world", label: "World clocks" }]
    property string currentTab: "clock"

    readonly property bool hour12: root.preferences.clockHourFormat === "12"
    readonly property bool hasService: root.timeDate !== null
    readonly property var status: root.hasService ? root.timeDate.status : ({ timezone: "", ntp: false, canNtp: false, synced: false, localRtc: false })
    readonly property var clocks: TimeDate.parseClocks(root.preferences.worldClocksJson)

    // For tests.
    readonly property alias clock: now

    // Only this page's preview and world clocks follow it; it ticks every
    // second only while the preview shows seconds.
    SystemClock {
        id: now
        precision: root.preferences.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    SettingsTabPane {
        tab: "clock"

        // The Island's clock and date as they will look.
        Rectangle {
            id: preview

            readonly property bool boxedByItself: true
            property string title: "Clock preview"

            width: parent.width
            height: 96
            radius: 14
            color: root.settings.popupColors.common.surfaceContainer
            border.width: 1
            border.color: root.settings.popupColors.common.outlineVariant

            Rectangle {
                anchors.centerIn: parent
                height: 40
                width: previewRow.implicitWidth + 40
                radius: height / 2
                color: "black"

                Row {
                    id: previewRow

                    anchors.centerIn: parent
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: Qt.formatDateTime(now.date, root.settings.idleClockFormat)
                        color: "white"
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(16)
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: Qt.formatDateTime(now.date, root.settings.dateFormat).toUpperCase()
                        color: "#B8FFFFFF"
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.normalFontWeight
                    }
                }
            }
        }

        SettingsChoice {
            settings: root.settings

            title: "Time format"
            icon: "clock"
            description: "12-hour adds AM or PM. Every clock follows: the Island, the lock screen and the calendar."
            options: [
                { value: "24", label: ClockFormat.example(root.preferences.clockSeparator, false, false) + "  (24-hour)" },
                { value: "12", label: ClockFormat.example(root.preferences.clockSeparator, true, false) + "  (12-hour)" }
            ]

            value: root.preferences.clockHourFormat

            onValueEdited: next => root.preferences.clockHourFormat = next
        }

        SettingsChoice {
            settings: root.settings

            title: "Clock separator"
            icon: "text"
            options: [
                { value: ".", label: ClockFormat.example(".", root.hour12, false) },
                { value: ":", label: ClockFormat.example(":", root.hour12, false) }
            ]

            value: root.preferences.clockSeparator

            onValueEdited: nextValue =>
                root.preferences.clockSeparator = nextValue
        }

        SettingsToggle {
            settings: root.settings

            title: "Show seconds"
            icon: "timer"
            description: "On the Island only. Its clock then changes every second, which costs a little more work."

            value: root.preferences.clockShowSeconds

            onValueEdited: on => root.preferences.clockShowSeconds = on
        }
    }

    SettingsTabPane {
        tab: "calendar"

        SettingsDropdown {
            settings: root.settings

            title: "Date on the Island"
            icon: "calendar"
            description: "Shown next to the clock when the Island is at rest."

            options: ClockFormat.dateOptions()
            value: ClockFormat.dateStyle(root.preferences.dateStyle).value

            onValueEdited: next => root.preferences.dateStyle = next
        }

        SettingsChoice {
            settings: root.settings

            title: "Week starts on"
            icon: "calendar"
            options: ClockFormat.FIRST_DAYS.map(d => ({ value: d.value, label: d.label }))

            value: root.preferences.calendarFirstDay

            onValueEdited: next => root.preferences.calendarFirstDay = next
        }

        SettingsToggle {
            settings: root.settings

            title: "Week numbers"
            icon: "calendar"
            description: "A column of week numbers in the calendar."

            value: root.preferences.calendarWeekNumbers

            onValueEdited: on => root.preferences.calendarWeekNumbers = on
        }

        SettingsToggle {
            settings: root.settings

            title: "World clocks in the calendar"
            icon: "globe"
            description: root.clocks.length === 0 ? "Add world clocks in the World clocks tab first."
                : "The first four world clocks under the calendar."

            value: root.preferences.calendarWorldClocks

            onValueEdited: on => root.preferences.calendarWorldClocks = on
        }
    }

    SettingsTabPane {
        tab: "system"

        SettingsHint {
            settings: root.settings
            visible: !root.hasService
            text: "The system time is not available in this window."
        }

        SettingsBanner {
            settings: root.settings
            visible: root.hasService && root.timeDate.loaded && !root.timeDate.available

            tone: "error"
            heading: "The system time cannot be read"
            detail: root.hasService ? root.timeDate.message : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Time zone"
            icon: "globe"
            // The zone's name, not this process's offset: a running program may
            // keep the old offset after the zone changes.
            value: root.status.timezone === "" ? "…"
                : TimeDate.city(root.status.timezone) + "  ·  " + root.status.timezone
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Time sync"
            icon: "datetime"
            value: !root.status.ntp ? "Off"
                : root.status.synced ? "In step with a time server" : "Waiting for a time server"
        }

        SettingsToggle {
            settings: root.settings
            visible: root.hasService

            title: "Set the time automatically"
            icon: "datetime"
            description: !root.status.canNtp && root.timeDate && root.timeDate.loaded
                ? "No time sync service is installed (systemd-timesyncd, chrony or ntpd)."
                : "Asks a time server on the internet. Changing it asks for the administrator password."
            enabled: root.hasService && root.status.canNtp && !root.timeDate.busy

            value: root.status.ntp

            onValueEdited: on => root.timeDate.setNtp(on)
        }

        TimeZonePicker {
            settings: root.settings
            visible: root.hasService

            title: "Change the time zone"
            zones: root.hasService ? root.timeDate.zones : []
            done: [root.status.timezone]
            actionLabel: "Use"
            doneLabel: "In use"
            busy: root.hasService && root.timeDate.busy

            onFocused: root.timeDate.loadZones()
            onPicked: zone => root.timeDate.setTimezone(zone)
        }

        // Setting the time by hand needs network time off.
        SettingsTextField {
            id: dateField

            settings: root.settings
            visible: root.hasService && !root.status.ntp

            title: "Date to set"
            icon: "calendar"
            description: "Year, month, day: 2026-12-20."
            placeholder: "YYYY-MM-DD"
            maximumLength: 10

            // What was typed stays until it is set; the running clock is held
            // while the cursor is here (R75: the next minute wiped the text).
            value: dateField.typed !== "" ? dateField.typed : dateField.current
            problem: dateField.typed !== "" && TimeDate.setTimeArgs(dateField.typed, "00:00").length === 0 ? "Use a real date as YYYY-MM-DD." : ""

            property string typed: ""
            property string current: ""
            onValueEdited: next => dateField.typed = next.trim()

            Binding {
                target: dateField
                property: "current"
                value: Qt.formatDate(now.date, "yyyy-MM-dd")
                when: !dateField.editing
                restoreMode: Binding.RestoreNone
            }
        }

        SettingsTextField {
            id: timeField

            settings: root.settings
            visible: root.hasService && !root.status.ntp

            title: "Time to set"
            icon: "clock"
            description: "24-hour: 14:05."
            placeholder: "HH:MM"
            maximumLength: 8

            value: timeField.typed !== "" ? timeField.typed : timeField.current
            problem: timeField.typed !== "" && TimeDate.setTimeArgs("2026-01-01", timeField.typed).length === 0 ? "Use a time as HH:MM." : ""

            property string typed: ""
            property string current: ""
            onValueEdited: next => timeField.typed = next.trim()

            Binding {
                target: timeField
                property: "current"
                value: Qt.formatTime(now.date, "HH:mm")
                when: !timeField.editing
                restoreMode: Binding.RestoreNone
            }
        }

        Connections {
            target: root.timeDate

            function onTimeSet() {
                dateField.typed = ""
                timeField.typed = ""
            }
        }

        Row {
            visible: root.hasService && !root.status.ntp
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Set the date and time"
                icon: "check"
                prominent: true
                enabled: root.hasService && !root.timeDate.busy

                onClicked: root.timeDate.setTime(dateField.typed !== "" ? dateField.typed : dateField.value,
                                                 timeField.typed !== "" ? timeField.typed : timeField.value)
            }
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService && root.status.localRtc

            label: "Hardware clock"
            icon: "warning"
            value: "Keeps local time; clocks can be an hour off after summer time changes"
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasService && root.timeDate.message !== "" && root.timeDate.available
            text: root.hasService ? root.timeDate.message : ""
        }
    }

    SettingsTabPane {
        tab: "world"

        SettingsTabIntro {
            settings: root.settings
            text: "The time in other places, here and under the calendar (the first four). Up to " + TimeDate.MAX_WORLD_CLOCKS + "."
        }

        Column {
            width: parent.width
            visible: root.clocks.length > 0

            Repeater {
                model: root.clocks

                SettingsListRow {
                    id: clockRow

                    required property string modelData
                    required property int index

                    readonly property var offset: root.hasService ? root.timeDate.offsets[modelData] : undefined
                    readonly property bool known: offset !== undefined && isFinite(offset)
                    readonly property date there: known ? TimeDate.zoneDate(now.date, offset) : now.date

                    settings: root.settings
                    title: TimeDate.city(modelData) + (known ? "   " + Qt.formatTime(there, root.settings.clockFormat) : "")
                    subtitle: !known ? TimeDate.region(modelData)
                        : [TimeDate.differenceLabel(offset, root.timeDate.localOffset),
                           TimeDate.dayLabel(now.date, there),
                           TimeDate.offsetLabel(offset)].join(" · ")

                    actions: [
                        { id: "up", label: "Move up", enabled: index > 0 },
                        { id: "remove", label: "Remove", danger: true }
                    ].filter(a => a.enabled !== false)

                    onActionTriggered: actionId => {
                        if (actionId === "up")
                            root.preferences.worldClocksJson = TimeDate.movedClock(root.clocks, clockRow.modelData, -1)
                        else if (actionId === "remove")
                            root.preferences.worldClocksJson = TimeDate.withoutClock(root.clocks, clockRow.modelData)
                    }
                }
            }
        }

        TimeZonePicker {
            settings: root.settings
            visible: root.hasService

            title: "Add a world clock"
            zones: root.hasService ? root.timeDate.zones : []
            done: root.clocks
            actionLabel: "Add"
            doneLabel: "Added"
            full: root.clocks.length >= TimeDate.MAX_WORLD_CLOCKS

            onFocused: root.timeDate.loadZones()
            onPicked: zone => root.preferences.worldClocksJson = TimeDate.withClock(root.clocks, zone)
        }
    }
}
