
import Quickshell
import QtQuick
import QtQuick.Controls
import "../animations/containers"
import "../layout"
import "../data/TimeDate.js" as TimeDate
import "../data/ReminderModel.js" as Reminders
import "../theme/Oklch.js" as Oklch
import "calendar"
import "../theme"

Item {
    id: root

    required property var settings

    // Live parent geometry from the shared Island surface.
    property real sharedSurfaceParentRadius: settings.calendarPopupRadius

    property real sharedSurfaceSideInset: settings.calendarPopupOuterInset

    property bool active: false

    // TimeDateManager (the world clocks' offsets), or null.
    property var timeDate: null

    // ReminderManager (the reminders of this calendar), or null.
    property var reminders: null
    // AlarmManager (the timer and stopwatch), or null.
    property var alarms: null

    // What the card under the calendar shows: "reminders", "timer" or "stopwatch".
    property string cardMode: "reminders"
    function showCard(mode) { root.cardMode = root.cardMode === mode ? "reminders" : mode }

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    implicitWidth: settings.calendarPopupWidth
    implicitHeight: settings.calendarPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // CALENDAR STATE
    // =================================

    readonly property var calendarLocale: Qt.locale(settings.calendarLocaleName)

    // The grid starts on the day chosen in Settings > Date & Time.
    readonly property var gridLocale: Qt.locale(settings.calendarGridLocaleName)

    readonly property real weekColumnWidth: settings.calendarWeekNumbers ? 26 : 0

    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    property date selectedDate: systemClock.date

    property int displayedMonth: systemClock.date.getMonth()

    property int displayedYear: systemClock.date.getFullYear()

    // =================================
    // CALENDAR FUNCTIONS
    // =================================

    function selectDate(date) {
        selectedDate = date
        displayedMonth = date.getMonth()
        displayedYear = date.getFullYear()
    }

    function changeMonth(offset) {
        const nextDate = new Date(displayedYear, displayedMonth + offset, 1)

        displayedMonth = nextDate.getMonth()
        displayedYear = nextDate.getFullYear()
    }

    // ---- reminders -----------------------------------------------------------

    readonly property var colours: root.settings.islandColors.common
    readonly property bool dark: root.settings.isDarkAppearance

    // Today's number in the accent, made readable on the popup (4.5:1).
    readonly property color todayInk:
        Oklch.readable(root.settings.popupColors.calendar.accent, root.settings.popupColors.calendar.surface, 4.5)

    // Read only while the popup is open.
    readonly property var dayDots:
        root.active && root.reminders ? root.reminders.dots(root.displayedYear, root.displayedMonth) : ({})
    readonly property var dayItems: root.active && root.reminders ? root.reminders.forDay(root.selectedDate) : []

    readonly property bool editing: editorLoader.active

    // The open ReminderEditor, or null.
    readonly property var editor: editorLoader.item

    function reminderColour(name) {
        return Reminders.colourValue(name, root.dark) || root.settings.islandColors.calendar.accent
    }

    function addReminder() {
        if (!root.reminders)
            return
        root.openEditor(Reminders.newForm(root.selectedDate, root.reminders.now()))
    }

    function openEditor(form) {
        editorLoader.form = form
        editorLoader.active = true
    }

    function closeEditor() {
        editorLoader.active = false
    }

    function dayTitle(date) {
        const label = TimeDate.nearDayLabel(systemClock.date, date)
        return label !== ""
            ? label + ", " + root.calendarLocale.toString(date, "d MMMM")
            : root.calendarLocale.toString(date, "dddd, d MMMM")
    }

    // ---- world clocks: one timer, only while the clocks are on screen -------

    readonly property bool clocksShown: root.settings.calendarWorldClockZones.length > 0
    property date tick: new Date()

    Timer {
        id: secondTimer

        running: root.active && root.clocksShown && !root.editing
        repeat: true
        triggeredOnStart: true
        interval: 1000

        // Stays on the second boundary so every hand moves together.
        onTriggered: {
            const now = new Date()
            root.tick = now
            secondTimer.interval = 1000 - now.getMilliseconds() + 8
        }
    }

    function goToday() {
        selectDate(systemClock.date)
    }

    // Each opening starts on today: a month browsed earlier (or the day the
    // popup was first opened, once the bindings above were broken) stayed
    // shown before (R53).
    onActiveChanged: {
        if (root.active)
            root.goToday()
        else
            root.closeEditor()
    }

    Gradient {
        id: chosenGradient
        GradientStop { position: 0; color: hero.tones.top }
        GradientStop { position: 1; color: hero.tones.bottom }
    }

    function isSameDate(first, second) {
        return first.getFullYear() === second.getFullYear()
            && first.getMonth() === second.getMonth()
            && first.getDate() === second.getDate()
    }

    // =================================
    // MAIN SURFACE
    // =================================

    // Calendar popup surface.
        SmoothRectangle {
            anchors.fill: parent

            radius: root.sharedSurfaceRadius
            smoothness: root.settings.cornerSmoothness

            color: root.settings.islandColors.calendar.surface

            border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

            border.color: root.settings.islandColors.common.outline
        }

    // =================================
    // CALENDAR CONTENT
    // =================================

    MotionReveal {

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        Item {
            anchors.fill: parent
            anchors.margins: root.settings.calendarContentPadding

        Column {

            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            opacity: root.editing ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            // ---------------------------------
            // HEADER: TIME, DATE, WEEK, ADD
            // ---------------------------------

            PopupHero {
                id: hero

                width: parent.width
                height: root.settings.calendarHeroHeight

                accent: root.settings.islandColors.calendar.accent
                // Concentric with the popup: its corner minus the gap to it.
                radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.calendarContentPadding)
                smoothness: root.settings.cornerSmoothness

                readonly property real pad: 16

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: hero.pad
                    anchors.right: addButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 1

                    Text {
                        textFormat: Text.PlainText
                        text: Qt.formatDateTime(systemClock.date, root.settings.clockFormat)

                        color: hero.ink

                        font.family: root.settings.fontFamily
                        font.pixelSize: 34
                        font.weight: Font.DemiBold
                        font.letterSpacing: -0.7
                        font.features: { "tnum": 1 }
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        text: root.calendarLocale.toString(systemClock.date, "dddd, d MMMM yyyy")

                        color: hero.ink
                        opacity: 0.94

                        font.family: root.settings.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        text: "Week " + TimeDate.isoWeek(systemClock.date)
                            + " · Day " + TimeDate.dayOfYear(systemClock.date)
                            + " of " + TimeDate.daysInYear(systemClock.date.getFullYear())

                        color: hero.inkSoft

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.features: { "tnum": 1 }
                    }
                }

                // New reminder on the chosen day.
                Rectangle {
                    id: addButton

                    anchors.right: parent.right
                    anchors.rightMargin: hero.pad
                    anchors.verticalCenter: parent.verticalCenter

                    objectName: "calendarAddReminder"
                    visible: root.reminders !== null
                    width: 38
                    height: 38
                    radius: 19

                    color: hero.chip
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, addHover.hovered ? 0.5 : 0.28)
                    scale: addTap.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    Rectangle { anchors.centerIn: parent; width: 15; height: 2; radius: 1; color: hero.ink }
                    Rectangle { anchors.centerIn: parent; width: 2; height: 15; radius: 1; color: hero.ink }

                    HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: addTap; onTapped: root.addReminder() }
                }
            }

            // ---------------------------------
            // MONTH NAVIGATION
            // ---------------------------------

            Item {
                width: parent.width
                height: 34

                Text {
                    textFormat: Text.PlainText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter

                    text: root.calendarLocale.toString(
                        new Date(root.displayedYear, root.displayedMonth, 1),
                        "MMMM yyyy"
                    )

                    color: root.settings.islandColors.calendar.text

                    font.family: root.settings.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.Medium
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 4

                    IconButton {
                        width: 34
                        height: 34
                        radius: width / 2
                        settings: root.settings
                        hoverColor: root.settings.islandColors.common.hover
                        icon.tintColor: root.settings.islandColors.common.text
                        icon.width: 14
                        icon.height: 14
                        icon.source: root.settings.controlCentreAssetIconSource("chevron-right")
                        icon.rotation: 180
                        onTapped: root.changeMonth(-1)
                    }

                    IconButton {
                        width: 34
                        height: 34
                        radius: width / 2
                        settings: root.settings
                        hoverColor: root.settings.islandColors.common.hover
                        icon.tintColor: root.settings.islandColors.common.text
                        icon.width: 14
                        icon.height: 14
                        icon.source: root.settings.controlCentreAssetIconSource("chevron-right")
                        onTapped: root.changeMonth(1)
                    }
                }
            }

            // ---------------------------------
            // DAY NAMES
            // ---------------------------------

            DayOfWeekRow {
                x: root.weekColumnWidth
                width: parent.width - root.weekColumnWidth
                height: 24

                locale: root.gridLocale

                delegate: Text {
                    required property string shortName

                    text: shortName

                    color: root.settings.islandColors.calendar.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // ---------------------------------
            // MONTH GRID
            // ---------------------------------

            Row {
                width: parent.width
                height: monthGrid.height

            // Week numbers (ISO), when chosen.
            WeekNumberColumn {
                visible: root.settings.calendarWeekNumbers

                width: root.weekColumnWidth
                height: monthGrid.height

                month: root.displayedMonth
                year: root.displayedYear
                locale: root.gridLocale

                delegate: Text {
                    required property int index

                    // The ISO week of the row's Monday, so it matches the header's week (R67).
                    text: TimeDate.rowWeek(root.displayedYear, root.displayedMonth, index,
                        root.gridLocale.firstDayOfWeek)
                    textFormat: Text.PlainText

                    color: root.settings.islandColors.calendar.secondaryText
                    opacity: 0.7

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            MonthGrid {
                id: monthGrid

                width: parent.width - root.weekColumnWidth

                height: root.settings.calendarCellSize * 6

                month: root.displayedMonth
                year: root.displayedYear

                locale: root.gridLocale

                delegate: Item {
                    id: dayDelegate

                    required property var model

                    // From the live clock: MonthGrid works out its own "today" only when the month changes, so
                    // after midnight the old day kept the mark (R67).
                    readonly property bool isToday: root.isSameDate(dayDelegate.model.date, systemClock.date)

                    // The chosen day wears the header's gradient; today,
                    // when not chosen, an accent ring.
                    Rectangle {
                        readonly property bool chosen: root.isSameDate(dayDelegate.model.date, root.selectedDate)

                        width: root.settings.calendarCellSize - 2
                        height: width

                        radius: width / 2

                        anchors.centerIn: parent

                        color: "transparent"
                        gradient: chosen ? chosenGradient : null
                        border.width: !chosen && dayDelegate.isToday ? 1.5 : 0
                        border.color: root.settings.islandColors.calendar.accent
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: (root.dayDots[dayDelegate.model.day] || []).length > 0
                            && dayDelegate.model.month === monthGrid.month ? -2 : 0

                        text: dayDelegate.model.day

                        color: root.isSameDate(dayDelegate.model.date, root.selectedDate)
                        ? hero.ink
                        : dayDelegate.isToday
                        ? root.todayInk
                        : root.settings.islandColors.calendar.text

                        opacity:
                            dayDelegate.model.month === monthGrid.month
                            && dayDelegate.model.year === monthGrid.year
                            ? 1.0
                            : 0.35

                        font.family: root.settings.fontFamily
                        font.pixelSize: 13
                        font.weight: dayDelegate.isToday ? Font.DemiBold : Font.Normal
                        font.features: { "tnum": 1 }

                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    // Up to three reminder dots under the day number.
                    Row {
                        id: dots

                        readonly property bool inMonth: dayDelegate.model.month === monthGrid.month
                            && dayDelegate.model.year === monthGrid.year
                        readonly property var names: inMonth ? (root.dayDots[dayDelegate.model.day] || []) : []

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 10
                        spacing: 2

                        Repeater {
                            model: dots.names

                            Rectangle {
                                required property string modelData

                                width: 4
                                height: 4
                                radius: 2
                                color: root.isSameDate(dayDelegate.model.date, root.selectedDate)
                                    ? hero.ink
                                    : root.reminderColour(modelData)
                            }
                        }
                    }
                }

                onClicked: (date) => root.selectDate(date)
            }
            }

            // ---------------------------------
            // THE CHOSEN DAY AND ITS REMINDERS
            // ---------------------------------

            Item {
                width: parent.width
                height: 22

                Text {
                    anchors.left: parent.left
                    anchors.right: cardSwitch.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: root.dayTitle(root.selectedDate)

                    color: root.settings.islandColors.calendar.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                // Timer and stopwatch, in the card below (again: back to reminders).
                Row {
                    id: cardSwitch

                    anchors.right: todayLink.visible ? todayLink.left : parent.right
                    anchors.rightMargin: todayLink.visible ? 10 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    visible: root.alarms !== null

                    Repeater {
                        model: [
                            { mode: "timer", label: "Timer", busy: !!root.alarms && root.alarms.timer !== null },
                            { mode: "stopwatch", label: "Stopwatch", busy: !!root.alarms && root.alarms.stopwatchRunning }
                        ]

                        Rectangle {
                            id: switchChip

                            required property var modelData
                            readonly property bool chosen: root.cardMode === modelData.mode

                            objectName: "cardSwitch-" + modelData.mode
                            height: 22
                            width: switchLabel.implicitWidth + 16
                            radius: height / 2
                            color: chosen ? root.colours.accent
                                : switchHover.hovered ? root.colours.hover : "transparent"

                            Text {
                                id: switchLabel
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                // A running one shows a dot.
                                text: (switchChip.modelData.busy && !switchChip.chosen ? "• " : "") + switchChip.modelData.label
                                color: switchChip.chosen ? root.colours.textOnAccent : root.settings.islandColors.calendar.accent
                                font.family: root.settings.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            HoverHandler { id: switchHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.showCard(switchChip.modelData.mode) }
                        }
                    }
                }

                Text {
                    id: todayLink

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.isSameDate(root.selectedDate, systemClock.date)
                        || root.displayedMonth !== systemClock.date.getMonth()
                        || root.displayedYear !== systemClock.date.getFullYear()

                    textFormat: Text.PlainText
                    text: "Today"

                    color: root.settings.islandColors.calendar.accent
                    opacity: todayHover.hovered ? 0.75 : 1
                    font.family: root.settings.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium

                    HoverHandler {
                        id: todayHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.goToday()
                    }
                }
            }

            SmoothRectangle {
                id: reminderCard

                width: parent.width
                height: root.settings.calendarReminderListHeight
                // Same inset from the popup edge as the hero, so the same radius.
                radius: hero.radius
                smoothness: root.settings.cornerSmoothness
                color: root.colours.surfaceContainerHigh
                clip: true

                // Empty, unavailable or a problem: one calm line.
                Text {
                    anchors.fill: parent
                    anchors.margins: 14
                    visible: root.cardMode === "reminders"
                        && (root.dayItems.length === 0 || (root.reminders && root.reminders.problem !== ""))
                    z: 1

                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: !root.reminders ? "Reminders are not available."
                        : root.reminders.problem !== "" ? root.reminders.problem
                        : "No reminders. Press + to add one."
                    color: root.reminders && root.reminders.problem !== "" ? root.colours.error : root.colours.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: 12
                }

                ListView {
                    id: reminderList
                    objectName: "reminderList"

                    anchors.fill: parent
                    anchors.topMargin: 3
                    anchors.bottomMargin: 3
                    visible: root.cardMode === "reminders" && !(root.reminders && root.reminders.problem !== "")
                    readonly property ListPlace place: ListPlace {
                        view: reminderList
                        items: root.dayItems
                        subject: root.selectedDate.toDateString()
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    // Dissolves at the edge with more reminders (R58).
                    layer.enabled: reminderEdgeMask.active
                    layer.effect: reminderEdgeMask.effect

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index

                        readonly property var reminder: modelData.reminder
                        readonly property bool oneOff: reminder.repeat === "none"
                        readonly property color mark: root.reminderColour(reminder.colour)

                        width: ListView.view.width
                        height: 38

                        SmoothRectangle {
                            anchors.fill: parent
                            anchors.leftMargin: 4
                            anchors.rightMargin: 4
                            radius: root.settings.rowRadius(reminderCard.radius, 4)
                            smoothness: root.settings.cornerSmoothness
                            color: rowHover.hovered ? root.colours.hover : "transparent"
                        }

                        // Done ring for one-off reminders; a dot for repeating ones.
                        Rectangle {
                            id: ring

                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            radius: 9
                            color: row.reminder.done || !row.oneOff ? row.mark : "transparent"
                            border.width: row.oneOff ? 1.5 : 0
                            border.color: row.mark
                            scale: row.oneOff ? 1 : 0.55

                            Item {
                                visible: row.reminder.done
                                anchors.centerIn: parent
                                width: 10
                                height: 10
                                rotation: 45

                                Rectangle { x: 5; y: 0; width: 2; height: 9; radius: 1; color: root.colours.textOnAccent }
                                Rectangle { x: 1; y: 7; width: 6; height: 2; radius: 1; color: root.colours.textOnAccent }
                            }

                            HoverHandler { cursorShape: row.oneOff ? Qt.PointingHandCursor : Qt.ArrowCursor }
                            TapHandler {
                                enabled: row.oneOff
                                onTapped: root.reminders.setDone(row.reminder.id, !row.reminder.done)
                            }
                        }

                        Column {
                            anchors.left: ring.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                width: parent.width
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                text: row.reminder.title
                                color: row.reminder.done ? root.colours.secondaryText : root.colours.text
                                font.family: root.settings.fontFamily
                                font.pixelSize: 13
                                font.strikeout: row.reminder.done
                            }

                            Text {
                                width: parent.width
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                text: Reminders.whenLabel(row.reminder, row.modelData.time, root.settings.clockFormat)
                                    + (row.reminder.notes !== "" ? " · " + row.reminder.notes.split("\n")[0] : "")
                                color: root.colours.secondaryText
                                font.family: root.settings.fontFamily
                                font.pixelSize: 11
                                font.features: { "tnum": 1 }
                            }
                        }

                        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            // The ring marks it as done, and opens nothing (R75).
                            onTapped: eventPoint => {
                                if (!row.oneOff || !ring.contains(ring.mapFromItem(row, eventPoint.position)))
                                    root.openEditor(Reminders.formOf(row.reminder))
                            }
                        }
                    }
                }

                ClockCard {
                    anchors.fill: parent
                    visible: root.cardMode !== "reminders"
                    settings: root.settings
                    alarms: root.alarms
                    mode: root.cardMode === "stopwatch" ? "stopwatch" : "timer"
                    active: root.active && visible
                    outerRadius: reminderCard.radius
                }

                ScrollEdgeMask {
                    id: reminderEdgeMask

                    view: reminderList
                    fadeSize: 24
                    strength: root.settings.inputPopupEdgeFadeStrength
                }
            }

            // ---------------------------------
            // WORLD CLOCKS
            // ---------------------------------

            Row {
                id: clockRow

                width: parent.width
                visible: root.clocksShown
                topPadding: 4

                readonly property int count: root.settings.calendarWorldClockZones.length

                Repeater {
                    model: root.settings.calendarWorldClockZones

                    Item {
                        id: worldClock

                        required property string modelData

                        readonly property var offset: root.timeDate ? root.timeDate.offsets[modelData] : undefined
                        readonly property bool known: offset !== undefined && isFinite(offset)
                        readonly property date there: known ? TimeDate.zoneDate(root.tick, offset) : root.tick
                        readonly property string day: known ? TimeDate.dayLabel(root.tick, there) : ""

                        width: clockRow.width / Math.max(1, clockRow.count)
                        height: root.settings.calendarWorldClockHeight - clockRow.topPadding

                        AnalogClock {
                            id: face

                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 56
                            height: 56
                            time: worldClock.there
                            known: worldClock.known
                        }

                        Text {
                            id: cityName

                            anchors.top: face.bottom
                            anchors.topMargin: 6
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 4

                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            text: TimeDate.city(worldClock.modelData)
                            color: root.colours.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.top: cityName.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 4

                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            text: !worldClock.known || !root.timeDate ? "…"
                                : (worldClock.day !== "Today" ? worldClock.day + " " : "")
                                  + TimeDate.differenceLabel(worldClock.offset, root.timeDate.localOffset)
                                      .replace(" h", "h").replace(" min", "m")
                            color: root.colours.secondaryText
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }

        // ---------------------------------
        // REMINDER FORM (over the calendar)
        // ---------------------------------

        Loader {
            id: editorLoader

            property var form: ({})

            anchors.fill: parent
            active: false

            sourceComponent: ReminderEditor {
                objectName: "reminderEditor"
                settings: root.settings
                reminders: root.reminders
                locale: root.calendarLocale

                opacity: 0
                Component.onCompleted: {
                    open(editorLoader.form)
                    opacity = 1
                }
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                onClosed: root.closeEditor()
            }
        }
        }
    }
}
