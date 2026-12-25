import QtQuick
import ".."
import "../../data/Ringtones.js" as Ringtones
import "../../data/Alarms.js" as Alarms

// Settings > Ringtones (R63): DynoShell's own sounds. Six tabs: the sound
// pack and volume, the long ringtones (R66), the single alert sounds (R66),
// which events make which sound (and per app), alarms, and when DynoShell
// keeps quiet. Every choice of a tone plays it once.
// The sounds are played by SoundManager; alarms are kept by AlarmManager.
Column {
    id: root

    required property var settings

    // Preferences, SoundManager and AlarmManager, or null when the window
    // runs without them.
    property var preferences: null
    property var sounds: null
    property var alarms: null

    width: parent ? parent.width : 400
    spacing: 18

    readonly property var tabs: [{ id: "sounds", label: "Sounds" }, { id: "ringtones", label: "Ringtones" },
                                 { id: "alerts", label: "Alerts" }, { id: "events", label: "Events" },
                                 { id: "alarms", label: "Alarms" }, { id: "quiet", label: "Quiet" }]
    property string currentTab: "sounds"

    // The time the alarm rows count from, renewed every 30 s while the Alarms tab shows (R67: "rings in"
    // was worked out once and then stood still).
    property double now: Date.now()
    readonly property bool countdownTicking: countdownTick.running

    Timer {
        id: countdownTick
        interval: 30000
        repeat: true
        running: root.currentTab === "alarms" && root.visible
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    readonly property var colors: root.settings.popupColors.common
    readonly property bool hasPrefs: root.preferences !== null
    readonly property string pack: root.hasPrefs ? root.preferences.soundPack : "glass"
    readonly property var eventState: Ringtones.events(root.hasPrefs ? root.preferences.soundEventsJson : "{}")

    function preview(tone, eventId) {
        if (root.sounds)
            root.sounds.preview(tone, eventId)
    }

    // The tone playing in a preview now ("" for none).
    readonly property string playing: root.sounds && root.sounds.previewTone !== undefined ? root.sounds.previewTone : ""

    // The play button of a list: plays the tone, or stops it if it plays.
    function togglePreview(tone, eventId) {
        if (!root.sounds)
            return
        if (root.playing === tone && root.sounds.stopPreview)
            root.sounds.stopPreview()
        else
            root.sounds.preview(tone, eventId)
    }

    // The tone an event rings with now: its own, or its default.
    function effectiveTone(eventId) {
        const own = root.eventState[eventId] ? root.eventState[eventId].tone : ""
        if (own !== "")
            return own
        const e = Ringtones.event(eventId)
        return e && e.tone ? e.tone : ""
    }

    // Leaving the page or the tab stops a long preview.
    onCurrentTabChanged: {
        if (root.sounds && root.sounds.stopPreview && root.playing !== "")
            root.sounds.stopPreview()
    }
    Component.onDestruction: {
        if (root.sounds && root.sounds.stopPreview && root.playing !== "")
            root.sounds.stopPreview()
    }

    // Which event the Ringtones and Alerts tabs choose for.
    property string ringFor: "alarm"
    property string alertFor: "notification"

    // A line of text inside a card, with the same air as the other rows.
    component Note: Item {
        property alias text: noteText.text
        property alias color: noteText.color

        width: parent ? parent.width : 400
        height: noteText.implicitHeight + 16

        SettingsHint {
            settings: root.settings
            id: noteText
            y: 8
        }
    }

    // One event's tone, a row of its own in the page's card.
    component EventTone: SettingsDropdown {
        required property var modelData
        readonly property var current: root.eventState[modelData.id]

        objectName: "event-" + modelData.id
        settings: root.settings
        title: modelData.label
        icon: "sound"
        enabled: root.hasPrefs && root.preferences.soundsEnabled === true
        options: root.toneOptions(modelData.id, true, current.tone)
        value: current.on ? current.tone : "off"
        onValueEdited: v => root.chooseTone(modelData.id, v)
    }

    // The tones offered for an event: off, its default, the ringtones (for
    // alarms, timers and reminders), that sound in every pack, every other
    // sound of the chosen pack, the current choice if it is an alert sound,
    // and a file of your own. All 60 alert sounds are on the Alerts tab.
    function toneOptions(eventId, withOff, current) {
        const e = Ringtones.event(eventId)
        const own = e ? e.sound : "notification"
        const list = []
        if (withOff)
            list.push({ value: "off", label: "Off" })
        list.push({ value: "", label: e && e.tone ? Ringtones.toneLabel("", root.pack, eventId)
                                                 : "Pack sound (" + Ringtones.pack(root.pack).name + ")" })
        if (Ringtones.allowsRingtone(eventId))
            Ringtones.RINGTONES.forEach(r => list.push({ value: Ringtones.ringTone(r.id), label: "Ringtone · " + r.name }))
        if (String(current).indexOf("alert:") === 0)
            list.push({ value: current, label: "Alert · " + Ringtones.toneLabel(current) })
        Ringtones.PACKS.forEach(p => {
            if (p.id !== root.pack)
                list.push({ value: Ringtones.packTone(p.id, own), label: p.name + " · " + Ringtones.sound(own).name })
        })
        Ringtones.SOUNDS.forEach(s => {
            if (s.id !== own)
                list.push({ value: Ringtones.packTone(root.pack, s.id), label: Ringtones.pack(root.pack).name + " · " + s.name })
        })
        if (String(current).indexOf("file:") === 0)
            list.push({ value: current, label: Ringtones.toneLabel(current) })
        // A saved choice the list above leaves out (another pack's other sound, say, after the pack was changed)
        // is still listed, so the menu names it instead of reading "Choose" (R67).
        const cur = String(current || "")
        if (cur !== "" && cur !== "off" && cur !== "file" && !list.some(o => o.value === cur))
            list.splice(list.length, 0, { value: cur, label: Ringtones.toneLabel(cur) })
        list.push({ value: "file", label: "A file of your own (below)…" })
        return list
    }

    // The event whose "file of your own" field is open, or "".
    property string fileFor: ""
    property string fileProblem: ""

    function chooseTone(eventId, value) {
        if (value === "file") {
            root.fileFor = eventId
            root.fileProblem = ""
            return
        }
        root.fileFor = ""
        root.fileProblem = ""
        if (value === "off") {
            root.preferences.soundEventsJson = Ringtones.setEvent(root.preferences.soundEventsJson, eventId, { on: false })
            return
        }
        root.preferences.soundEventsJson = Ringtones.setEvent(root.preferences.soundEventsJson, eventId, { on: true, tone: value })
        root.preview(value, eventId)
    }

    function useFile(path) {
        const problem = Ringtones.fileProblem(path)
        if (problem !== "" || String(path).trim() === "") {
            root.fileProblem = problem || "Give the full path of a sound file."
            return
        }
        root.chooseTone(root.fileFor, Ringtones.fileTone(path))
        // Done: no old message, and the field is empty for the next file (R67: both stayed).
        ownSoundFile.clear()
    }

    PageStage {
        settings: root.settings
        mode: "ringtones"
        on: !root.hasPrefs || root.preferences.soundsEnabled === true
        label: Ringtones.pack(root.pack).name
        level: root.hasPrefs ? root.preferences.soundVolume / 100 : 0.7
    }

    // A problem with playing (no player, a failing one).
    Rectangle {
        objectName: "soundProblem"
        readonly property bool boxedByItself: true

        width: parent.width
        height: problemText.implicitHeight + 24
        radius: 14
        visible: !!root.sounds && root.sounds.problem !== ""
        color: Qt.rgba(root.colors.error.r, root.colors.error.g, root.colors.error.b, 0.12)

        Text {
            id: problemText
            x: 16
            y: 12
            width: parent.width - 32
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: root.sounds ? root.sounds.problem : ""
            color: root.colors.error
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
        }
    }

    // =================================
    // SOUNDS
    // =================================

    SettingsTabPane {
        tab: "sounds"

        SettingsToggle {
            settings: root.settings
            title: "Sounds"
            icon: "sound"
            description: "DynoShell's own sounds for notifications, alarms and system events. Off: nothing plays, alarms included."
            value: root.hasPrefs && root.preferences.soundsEnabled === true
            onValueEdited: on => root.preferences.soundsEnabled = on
        }

        SettingsSlider {
            settings: root.settings
            title: "Ringtone volume"
            icon: "sound"
            description: "Of these sounds only, on top of the system volume. Alarms start softer and grow to this."
            enabled: root.hasPrefs && root.preferences.soundsEnabled === true
            value: root.hasPrefs ? root.preferences.soundVolume : 70
            minimum: 0
            maximum: 100
            unit: "%"
            stepSize: 5
            onValueEdited: v => {
                root.preferences.soundVolume = Math.round(v)
                previewSettle.restart()
            }
        }

        // The volume preview plays once the slider rests.
        Timer {
            id: previewSettle
            interval: 350
            onTriggered: root.preview("", "notification")
        }

        SettingsSection {
            settings: root.settings
            heading: "Choose a pack"
            icon: "palette"
            description: "Thirty sets made for DynoShell, each with every sound. Pick one to hear it; the play button only plays."
        }

        // The packs, grouped by family; picking one plays its notification.
        SoundList {
            objectName: "soundPacks"
            title: "Sound pack"
            settings: root.settings
            namePrefix: "pack-"
            groups: Ringtones.packsByFamily("")
            toneOf: item => Ringtones.packTone(item.id, "notification")
            chosen: Ringtones.packTone(root.pack, "notification")
            playing: root.playing
            onPicked: (tone, item) => {
                root.preferences.soundPack = item.id
                root.preview(tone, "notification")
            }
            onPlayToggled: tone => root.togglePreview(tone, "notification")
        }

        SettingsDropdown {
            settings: root.settings
            title: "Hear a sound"
            icon: "play"
            description: "Every sound of the chosen pack."
            placeholder: "Choose a sound"
            options: Ringtones.SOUNDS.map(s => ({ value: s.id, label: s.name }))
            value: ""
            onValueEdited: id => root.preview(Ringtones.packTone(root.pack, id), id)
        }
    }

    // =================================
    // RINGTONES
    // =================================

    SettingsTabPane {
        tab: "ringtones"

        SettingsChoice {
            objectName: "ringFor"
            settings: root.settings
            title: "Ringtone for"
            icon: "clock"
            description: "Alarms and the timer ring until you answer them. A reminder plays its ringtone once, and it stops as you answer it. An alarm can also have a tone of its own (Alarms tab)."
            options: [{ value: "alarm", label: "Alarms" }, { value: "timer", label: "Timer" }, { value: "reminder", label: "Reminders" }]
            value: root.ringFor
            onValueEdited: v => root.ringFor = v
        }

        Item {
            readonly property bool boxedByItself: true
            width: parent.width
            height: ringSearch.height

            SettingsSearchField {
                id: ringSearch
                objectName: "ringtoneSearch"
                settings: root.settings
                width: parent.width
                placeholder: "Search ringtones (gentle, bells, groove…)"
            }
        }

        SoundList {
            objectName: "ringtoneList"
            settings: root.settings
            namePrefix: "ringtone-"
            groups: Ringtones.ringtonesByMood(ringSearch.text)
            toneOf: item => Ringtones.ringTone(item.id)
            chosen: root.effectiveTone(root.ringFor)
            playing: root.playing
            emptyText: "No ringtone matches \"" + ringSearch.text + "\"."
            onPicked: tone => root.chooseTone(root.ringFor, tone)
            onPlayToggled: tone => root.togglePreview(tone, root.ringFor)
        }

        Note {
            text: "Twenty-four ringtones made for DynoShell, about 25 seconds each. They start softly and loop. "
                + (Ringtones.event(root.ringFor).tone ? "Without a choice, " + Ringtones.event(root.ringFor).label.toLowerCase()
                   + " rings " + Ringtones.ringtone(Ringtones.DEFAULT_RINGTONE).name + "." : "Without a choice, reminders play the pack's short sound.")
        }
    }

    // =================================
    // ALERTS
    // =================================

    SettingsTabPane {
        tab: "alerts"

        SettingsDropdown {
            objectName: "alertFor"
            settings: root.settings
            title: "Alert sound for"
            icon: "notifications"
            description: "Pick the event, then its sound below. A tick shows what it plays now."
            options: Ringtones.EVENTS.filter(e => e.id !== "ui-click").map(e => ({ value: e.id, label: e.label }))
            value: root.alertFor
            onValueEdited: v => root.alertFor = v
        }

        Item {
            readonly property bool boxedByItself: true
            width: parent.width
            height: alertSearch.height

            SettingsSearchField {
                id: alertSearch
                objectName: "alertSearch"
                settings: root.settings
                width: parent.width
                placeholder: "Search sounds (chime, soft, digital…)"
            }
        }

        SoundList {
            objectName: "alertList"
            settings: root.settings
            namePrefix: "alert-"
            groups: Ringtones.alertsByGroup(alertSearch.text)
            toneOf: item => Ringtones.alertTone(item.id)
            chosen: root.effectiveTone(root.alertFor)
            playing: root.playing
            emptyText: "No sound matches \"" + alertSearch.text + "\"."
            onPicked: tone => root.chooseTone(root.alertFor, tone)
            onPlayToggled: tone => root.togglePreview(tone, root.alertFor)
        }
    }

    // =================================
    // EVENTS
    // =================================

    SettingsTabPane {
        tab: "events"

        SettingsSection {
            settings: root.settings
            heading: "Alarms, timers and reminders"
            icon: "clock"
            description: "These ring through Do Not Disturb, quiet hours and full screen."
        }

        Repeater {
            model: Ringtones.EVENTS.filter(e => e.group === "alerts")
            EventTone {}
        }

        SettingsSection {
            settings: root.settings
            heading: "Notifications"
            icon: "notifications"
        }

        Repeater {
            model: Ringtones.EVENTS.filter(e => e.group === "notifications")
            EventTone {}
        }

        SettingsSection {
            settings: root.settings
            heading: "System"
            icon: "system"
        }

        Repeater {
            model: Ringtones.EVENTS.filter(e => e.group === "system")
            EventTone {}
        }

        SettingsToggle {
            settings: root.settings
            title: "Taps in the interface"
            icon: "mouse"
            description: "A soft tap when a popup opens or closes. Off by default."
            value: root.hasPrefs && root.preferences.soundUiClicks === true
            onValueEdited: on => {
                root.preferences.soundUiClicks = on
                if (on)
                    root.preview("", "ui-click")
            }
        }

        SettingsSection {
            settings: root.settings
            heading: "A file of your own"
            icon: "file"
            description: root.fileFor !== ""
                ? "For \"" + Ringtones.event(root.fileFor).label + "\": type the full path of an OGG, Opus, WAV, FLAC or MP3 file and press Enter."
                : "Choose \"A file of your own\" in an event's list above, then type the file's path here."
        }

        SettingsTextField {
            id: ownSoundFile
            objectName: "ownSoundFile"
            settings: root.settings
            enabled: root.fileFor !== ""
            title: "Your sound file"
            icon: "file"
            placeholder: "/home/you/Music/tone.ogg"
            maximumLength: 1000
            draft: true
            value: ""
            problem: root.fileProblem
            onAccepted: root.useFile(typedText)
        }

        SettingsSection {
            settings: root.settings
            heading: "Tones for apps"
            icon: "apps"
            description: "An app with its own notification tone, for example a chat app. The name is as it shows on its notifications."
        }

        Repeater {
            model: Ringtones.appTones(root.hasPrefs ? root.preferences.soundAppTonesJson : "{}")

            SettingsListRow {
                required property var modelData

                settings: root.settings
                title: modelData.app
                subtitle: Ringtones.toneLabel(modelData.tone)
                actions: [{ id: "play", label: "Play" }, { id: "remove", label: "Remove", danger: true }]
                onActionTriggered: id => {
                    if (id === "play")
                        root.preview(modelData.tone, "notification")
                    else
                        root.preferences.soundAppTonesJson = Ringtones.setAppTone(root.preferences.soundAppTonesJson, modelData.app, "")
                }
            }
        }

        SettingsTextField {
            id: appName
            objectName: "newAppTone"
            settings: root.settings
            title: "App name"
            icon: "apps"
            description: "Type the app's name, then pick its tone below."
            placeholder: "Telegram"
            maximumLength: 120
            draft: true
            value: ""
        }

        SettingsDropdown {
            settings: root.settings
            title: "App tone"
            icon: "sound"
            enabled: appName.typedText.trim() !== ""
            placeholder: "Choose a tone"
            options: root.toneOptions("notification", false, "").filter(o => o.value !== "" && o.value !== "file")
            value: ""
            onValueEdited: v => {
                root.preferences.soundAppTonesJson = Ringtones.setAppTone(root.preferences.soundAppTonesJson, appName.typedText, v)
                root.preview(v, "notification")
                appName.clear()
            }
        }
    }

    // =================================
    // ALARMS
    // =================================

    SettingsTabPane {
        tab: "alarms"

        Note {
            visible: !root.alarms || root.alarms.alarms.length === 0
            text: "No alarms yet. Add one below. Alarms ring on the Island with Snooze and Stop, also on the lock screen."
        }

        Repeater {
            model: root.alarms ? root.alarms.alarms : []

            SettingsListRow {

                required property var modelData

                objectName: "alarm-" + modelData.id
                settings: root.settings
                title: modelData.time + (modelData.label !== "" ? "  " + modelData.label : "")
                readonly property real snoozedUntil: root.alarms.snoozes ? root.alarms.snoozedUntil(modelData.id) : 0
                subtitle: Alarms.daysLabel(modelData.days)
                    + (snoozedUntil > 0 ? " · snoozed, rings " + Alarms.untilLabel(snoozedUntil - root.now) : modelData.on ? " · rings " + Alarms.untilLabel(Alarms.nextFire(modelData, root.now) - root.now) : " · off")
                    + (modelData.tone !== "" ? " · " + Ringtones.toneLabel(modelData.tone) : "")
                actions: (snoozedUntil > 0 ? [{ id: "awake", label: "End snooze", prominent: true }] : [])
                    .concat([{ id: "toggle", label: modelData.on ? "Turn off" : "Turn on", prominent: !modelData.on && snoozedUntil === 0 },
                             { id: "remove", label: "Remove", danger: true }])
                onActionTriggered: id => {
                    if (id === "awake")
                        root.alarms.forget(modelData.id)
                    else if (id === "toggle")
                        root.alarms.setOn(modelData.id, !modelData.on)
                    else
                        root.alarms.remove(modelData.id)
                }
            }
        }

        SettingsSection {
            settings: root.settings
            heading: "New alarm"
            icon: "clock"
        }

        SettingsTextField {
            id: alarmTime
            objectName: "alarmTime"
            settings: root.settings
            title: "Alarm time"
            icon: "clock"
            description: "24-hour time, for example 07:00."
            placeholder: "07:00"
            maximumLength: 5
            draft: true
            value: ""
        }

        // The days, Monday first; none picked: once.
        Row {
            id: dayPicker

            objectName: "alarmDays"
            readonly property bool boxedByItself: true
            property string title: "Days"
            property var days: []

            spacing: 6

            Repeater {
                model: [1, 2, 3, 4, 5, 6, 0]

                Rectangle {
                    id: dayChip

                    required property int modelData
                    readonly property bool chosen: dayPicker.days.indexOf(modelData) >= 0

                    width: 46
                    height: 32
                    radius: 16
                    color: chosen ? root.colors.accent : dayHover.hovered ? root.colors.hover : root.colors.surfaceContainer
                    border.width: chosen ? 0 : 1
                    border.color: root.colors.outlineVariant

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: Alarms.DAY_SHORT[dayChip.modelData]
                        color: dayChip.chosen ? root.colors.textOnAccent : root.colors.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(12)
                        font.weight: Font.Medium
                    }

                    HoverHandler { id: dayHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: dayPicker.days = dayChip.chosen
                            ? dayPicker.days.filter(d => d !== dayChip.modelData)
                            : dayPicker.days.concat([dayChip.modelData])
                    }
                }
            }
        }

        Note { text: "Days: " + Alarms.daysLabel(dayPicker.days) + "." }

        SettingsTextField {
            id: alarmLabel
            settings: root.settings
            title: "Alarm label"
            icon: "text"
            placeholder: "Wake up"
            maximumLength: 60
            draft: true
            value: ""
        }

        SettingsDropdown {
            id: alarmTone
            settings: root.settings
            title: "Alarm tone"
            icon: "sound"
            options: root.toneOptions("alarm", false, "").filter(o => o.value !== "file")
            value: chosenTone
            property string chosenTone: ""
            onValueEdited: v => {
                chosenTone = v
                root.preview(v, "alarm")
            }
        }

        property string alarmProblem: ""

        Row {
            spacing: 10

            SettingsButton {
                objectName: "addAlarm"
                settings: root.settings
                label: "Add alarm"
                icon: "clock"
                prominent: true
                enabled: !!root.alarms
                onClicked: {
                    const problem = root.alarms.save({ time: alarmTime.typedText, days: dayPicker.days, label: alarmLabel.typedText, tone: alarmTone.chosenTone })
                    parent.parent.alarmProblem = problem
                    if (problem === "") {
                        alarmTime.clear()
                        alarmLabel.clear()
                        dayPicker.days = []
                    }
                }
            }
        }

        Note {
            visible: parent.alarmProblem !== ""
            text: parent.alarmProblem
            color: root.colors.error
        }

        SettingsSection {
            settings: root.settings
            heading: "When an alarm rings"
            icon: "sound"
        }

        SettingsSlider {
            settings: root.settings
            title: "Grow louder over"
            icon: "sound"
            description: "It starts at a fifth of the volume. 0: full volume at once."
            value: root.hasPrefs ? root.preferences.alarmRiseSeconds : 30
            minimum: 0
            maximum: 120
            stepSize: 5
            unit: " s"
            onValueEdited: v => root.preferences.alarmRiseSeconds = Math.round(v)
        }

        SettingsSlider {
            settings: root.settings
            title: "Snooze for"
            icon: "moon"
            value: root.hasPrefs ? root.preferences.alarmSnoozeMinutes : 9
            minimum: 1
            maximum: 60
            unit: " min"
            onValueEdited: v => root.preferences.alarmSnoozeMinutes = Math.round(v)
        }

        SettingsSlider {
            settings: root.settings
            title: "Stop ringing after"
            icon: "timer"
            description: "Also for timers and when nobody answers."
            value: root.hasPrefs ? root.preferences.alarmRingMinutes : 10
            minimum: 1
            maximum: 60
            unit: " min"
            onValueEdited: v => root.preferences.alarmRingMinutes = Math.round(v)
        }
    }

    // =================================
    // QUIET
    // =================================

    SettingsTabPane {
        tab: "quiet"

        Note { text: "Alarms, timers and reminders always ring." }

        SettingsToggle {
            settings: root.settings
            title: "Quiet in Do Not Disturb"
            icon: "dnd"
            description: "While Do Not Disturb is on, other sounds stay quiet."
            value: !root.hasPrefs || root.preferences.soundDndMutes !== false
            onValueEdited: on => root.preferences.soundDndMutes = on
        }

        SettingsToggle {
            settings: root.settings
            title: "Quiet while an app is full screen"
            icon: "display"
            description: "Games and films stay undisturbed."
            value: !root.hasPrefs || root.preferences.soundQuietFullscreen !== false
            onValueEdited: on => root.preferences.soundQuietFullscreen = on
        }

        SettingsToggle {
            settings: root.settings
            title: "Quiet hours"
            icon: "moon"
            description: "Every day between the two times below."
            value: root.hasPrefs && root.preferences.soundQuietHours === true
            onValueEdited: on => root.preferences.soundQuietHours = on
        }

        property string fromProblem: ""
        property string toProblem: ""

        SettingsTextField {
            settings: root.settings
            enabled: root.hasPrefs && root.preferences.soundQuietHours === true
            title: "Quiet from"
            icon: "clock"
            description: "24-hour time, e.g. 22:00."
            placeholder: "22:00"
            maximumLength: 5
            value: root.hasPrefs ? root.preferences.soundQuietFrom : "22:00"
            problem: parent.fromProblem
            onValueEdited: v => {
                const t = Alarms.cleanTime(v)
                parent.fromProblem = t === "" ? "Write the time as HH:MM, for example 22:00." : ""
                if (t !== "") root.preferences.soundQuietFrom = t
            }
        }

        SettingsTextField {
            settings: root.settings
            enabled: root.hasPrefs && root.preferences.soundQuietHours === true
            title: "Quiet until"
            icon: "clock"
            description: "If this is earlier than From, the quiet crosses midnight."
            placeholder: "07:00"
            maximumLength: 5
            value: root.hasPrefs ? root.preferences.soundQuietTo : "07:00"
            problem: parent.toProblem
            onValueEdited: v => {
                const t = Alarms.cleanTime(v)
                parent.toProblem = t === "" ? "Write the time as HH:MM, for example 07:00." : ""
                if (t !== "") root.preferences.soundQuietTo = t
            }
        }
    }
}
