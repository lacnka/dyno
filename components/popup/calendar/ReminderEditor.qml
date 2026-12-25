import QtQuick
import "../../layout"
import "../../data/ReminderModel.js" as Reminders
import "../../theme"

// The add / edit form of a reminder, shown over the Calendar popup (R55).
// Laid out like a phone's: Cancel and Add in the header, grouped cards
// below. Enter saves, the time field takes Up and Down (5 minutes).
Item {
    id: root

    required property var settings

    // ReminderManager.
    property var reminders: null

    property var locale: Qt.locale()

    signal closed()

    // ---- the form ------------------------------------------------------------
    property string reminderId: ""
    property string title: ""
    property string notes: ""
    property date day: new Date()
    property string time: "09:00"
    property bool allDay: false
    property string repeat: "none"
    property int early: 0
    property string colour: "accent"
    property string error: ""

    readonly property bool editing: root.reminderId !== ""

    readonly property var colours: root.settings.islandColors.common
    readonly property bool dark: root.settings.isDarkAppearance

    readonly property var repeatChoices: [
        { id: "none", label: "Never" }, { id: "daily", label: "Daily" }, { id: "weekly", label: "Weekly" },
        { id: "monthly", label: "Monthly" }, { id: "yearly", label: "Yearly" }
    ]
    readonly property var earlyChoices: [
        { id: 0, label: "At time" }, { id: 5, label: "5 min" }, { id: 15, label: "15 min" }, { id: 60, label: "1 hour" }
    ]

    function open(form) {
        const p = String(form.at || "").match(/^(\d{4})-(\d{2})-(\d{2})T(\d{2}:\d{2})$/)
        root.reminderId = form.id || ""
        root.title = form.title || ""
        root.notes = form.notes || ""
        root.day = p ? new Date(Number(p[1]), Number(p[2]) - 1, Number(p[3])) : new Date()
        root.time = p ? p[4] : "09:00"
        root.allDay = form.allDay === true
        root.repeat = form.repeat || "none"
        root.early = Number(form.early) || 0
        root.colour = form.colour || "accent"
        root.error = ""
        titleField.text = root.title
        notesField.text = root.notes
        timeField.text = root.time
        titleField.forceActiveFocus()
    }

    function pad(n) { return (n < 10 ? "0" : "") + n }

    // "7:5", "0705" and "7.05" are read as 07:05; anything else stays as typed
    // so the model can refuse it in words.
    function normalisedTime(text) {
        const t = String(text).trim().replace(".", ":")
        let m = t.match(/^(\d{1,2}):(\d{1,2})$/) || t.match(/^(\d{2})(\d{2})$/)
        if (!m)
            return t
        return root.pad(Number(m[1])) + ":" + root.pad(Number(m[2]))
    }

    function stepTime(minutes) {
        const t = root.normalisedTime(timeField.text).match(/^(\d{2}):(\d{2})$/)
        const now = t ? Number(t[1]) * 60 + Number(t[2]) : 9 * 60
        const next = ((Math.round(now / 5) * 5 + minutes) % 1440 + 1440) % 1440
        timeField.text = root.pad(Math.floor(next / 60)) + ":" + root.pad(next % 60)
    }

    function shiftDay(days) {
        root.day = new Date(root.day.getFullYear(), root.day.getMonth(), root.day.getDate() + days)
    }

    function save() {
        if (!root.reminders)
            return
        root.title = titleField.text
        root.notes = notesField.text
        root.time = root.normalisedTime(timeField.text)
        timeField.text = root.time
        const at = root.day.getFullYear() + "-" + root.pad(root.day.getMonth() + 1) + "-" + root.pad(root.day.getDate())
            + "T" + (root.allDay ? "09:00" : root.time)
        const form = {
            title: root.title, notes: root.notes, at: at, allDay: root.allDay,
            repeat: root.repeat, early: root.early, colour: root.colour
        }
        form["id"] = root.reminderId
        root.error = root.reminders.save(form)
        if (root.error === "")
            root.closed()
    }

    function remove() {
        if (root.reminders && root.editing)
            root.reminders.remove(root.reminderId)
        root.closed()
    }

    // Swallows clicks so nothing under the form reacts.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    // ---- small building blocks ----------------------------------------------

    component Card: SmoothRectangle {
        width: parent.width
        radius: 12
        smoothness: root.settings.cornerSmoothness
        color: root.colours.surfaceContainerHigh
    }

    component Divider: Rectangle {
        x: 12
        width: parent.width - 12
        height: 1
        color: root.colours.outlineVariant
        opacity: 0.6
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: root.colours.text
        font.family: root.settings.fontFamily
        font.pixelSize: 13
        verticalAlignment: Text.AlignVCenter
    }

    component Field: TextInput {
        property string placeholder: ""

        color: root.colours.text
        selectionColor: root.colours.accent
        selectedTextColor: root.colours.textOnAccent
        font.family: root.settings.fontFamily
        font.pixelSize: 13
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        clip: true
        activeFocusOnTab: true

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            visible: parent.text === "" && !parent.inputMethodComposing
            text: parent.placeholder
            color: root.colours.secondaryText
            font: parent.font
        }
    }

    component Chip: Rectangle {
        id: chip

        property string label: ""
        property bool selected: false
        signal picked()

        height: 28
        width: Math.max(44, chipText.implicitWidth + 18)
        radius: height / 2
        color: chip.selected ? root.colours.accent
            : chipHover.hovered ? root.colours.hover : "transparent"
        border.width: chip.selected ? 0 : 1
        border.color: root.colours.outlineVariant

        Text {
            id: chipText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: chip.label
            color: chip.selected ? root.colours.textOnAccent : root.colours.text
            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: chip.selected ? Font.DemiBold : Font.Normal
        }

        HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.picked() }
    }

    component TextButton: Text {
        id: button

        property bool enabledLook: true
        property bool strong: false
        signal pressed()

        textFormat: Text.PlainText
        color: root.colours.accent
        opacity: button.enabledLook ? (buttonHover.hovered ? 0.75 : 1) : 0.4
        font.family: root.settings.fontFamily
        font.pixelSize: 14
        font.weight: button.strong ? Font.DemiBold : Font.Normal

        HoverHandler { id: buttonHover; cursorShape: button.enabledLook ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler { onTapped: if (button.enabledLook) button.pressed() }
    }

    // ---- the form itself ----------------------------------------------------

    Column {
        anchors.fill: parent
        spacing: 10

        // Header: Cancel · New Reminder · Add
        Item {
            width: parent.width
            height: 32

            TextButton {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Cancel"
                onPressed: root.closed()
            }

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: root.editing ? "Edit Reminder" : "New Reminder"
                color: root.colours.text
                font.family: root.settings.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            TextButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                objectName: "reminderSave"
                text: root.editing ? "Save" : "Add"
                strong: true
                enabledLook: titleField.text.trim() !== ""
                onPressed: root.save()
            }
        }

        // Title and notes.
        Card {
            height: 81

            Column {
                anchors.fill: parent

                Field {
                    id: titleField
                    objectName: "reminderTitle"
                    x: 12
                    width: parent.width - 24
                    height: 40
                    placeholder: "Title"
                    font.weight: Font.Medium
                    maximumLength: 120
                    onTextEdited: root.title = text
                    onAccepted: root.save()
                    KeyNavigation.tab: notesField
                }

                Divider {}

                Field {
                    id: notesField
                    x: 12
                    width: parent.width - 24
                    height: 40
                    placeholder: "Notes"
                    maximumLength: 500
                    onAccepted: root.save()
                    KeyNavigation.tab: timeField
                }
            }
        }

        // Date, all day, time.
        Card {
            height: root.allDay ? 81 : 122

            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            clip: true

            Column {
                anchors.fill: parent

                Item {
                    width: parent.width
                    height: 40

                    Label { x: 12; height: parent.height; text: "Date" }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Repeater {
                            model: [-1, 1]

                            Rectangle {
                                id: dayStep
                                required property int modelData
                                required property int index

                                width: 28
                                height: 28
                                radius: 14
                                color: dayStepHover.hovered ? root.colours.hover : "transparent"

                                AdaptiveIcon {
                                    settings: root.settings
                                    tintColor: root.colours.text
                                    anchors.centerIn: parent
                                    width: 12
                                    height: 12
                                    source: root.settings.controlCentreAssetIconSource("chevron-right")
                                    rotation: dayStep.modelData < 0 ? 180 : 0
                                }

                                HoverHandler { id: dayStepHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: root.shiftDay(dayStep.modelData) }
                            }
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 72
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: root.locale.toString(root.day, "ddd d MMM yyyy")
                        color: root.colours.accent
                        font.family: root.settings.fontFamily
                        font.pixelSize: 13
                        font.features: { "tnum": 1 }
                    }
                }

                Divider {}

                Item {
                    width: parent.width
                    height: 40

                    Label { x: 12; height: parent.height; text: "All day" }

                    Rectangle {

                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        height: 24
                        radius: 12
                        color: root.allDay ? root.colours.success : root.colours.outlineVariant

                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 20
                            height: 20
                            radius: 10
                            y: 2
                            x: root.allDay ? parent.width - width - 2 : 2
                            color: "#ffffff"

                            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.allDay = !root.allDay }
                    }
                }

                Divider { visible: !root.allDay }

                Item {
                    width: parent.width
                    height: 40
                    visible: !root.allDay

                    Label { x: 12; height: parent.height; text: "Time" }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 64
                        height: 28
                        radius: 8
                        color: root.colours.hover

                        Field {
                            id: timeField
                            objectName: "reminderTime"
                            anchors.fill: parent
                            horizontalAlignment: TextInput.AlignHCenter
                            font.features: { "tnum": 1 }
                            maximumLength: 5
                            inputMethodHints: Qt.ImhTime
                            onAccepted: root.save()
                            onEditingFinished: text = root.normalisedTime(text)
                            Keys.onUpPressed: root.stepTime(5)
                            Keys.onDownPressed: root.stepTime(-5)
                            KeyNavigation.tab: titleField
                        }

                        WheelHandler {
                            onWheel: event => root.stepTime(event.angleDelta.y > 0 ? 5 : -5)
                        }
                    }
                }
            }
        }

        // Repeat and alert.
        Card {
            height: 116

            Column {
                x: 12
                y: 8
                width: parent.width - 24
                spacing: 6

                Label { text: "Repeat"; color: root.colours.secondaryText; font.pixelSize: 11 }

                Row {
                    spacing: 4
                    Repeater {
                        model: root.repeatChoices
                        Chip {
                            required property var modelData
                            label: modelData.label
                            selected: root.repeat === modelData.id
                            onPicked: root.repeat = modelData.id
                        }
                    }
                }

                Label { text: "Alert"; color: root.colours.secondaryText; font.pixelSize: 11 }

                Row {
                    spacing: 4
                    Repeater {
                        model: root.earlyChoices
                        Chip {
                            required property var modelData
                            label: modelData.label
                            selected: root.early === modelData.id
                            onPicked: root.early = modelData.id
                        }
                    }
                }
            }
        }

        // Colour.
        Item {
            width: parent.width
            height: 26

            Row {
                anchors.centerIn: parent
                spacing: 12

                Repeater {
                    model: Reminders.COLOURS

                    Rectangle {
                        id: swatch

                        required property string modelData

                        readonly property color value: Reminders.colourValue(swatch.modelData, root.dark) || root.colours.accent

                        width: 22
                        height: 22
                        radius: 11
                        color: swatch.value
                        border.width: root.colour === swatch.modelData ? 2 : 0
                        border.color: root.settings.islandColors.calendar.surface

                        // A ring outside the chosen one.
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + 6
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: swatch.value
                            visible: root.colour === swatch.modelData
                        }

                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.colour = swatch.modelData }
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: root.error !== ""
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            text: root.error
            color: root.colours.error
            font.family: root.settings.fontFamily
            font.pixelSize: 12
        }

        Card {
            visible: root.editing
            height: 40

            TextButton {
                anchors.centerIn: parent
                text: "Delete Reminder"
                color: root.colours.error
                onPressed: root.remove()
            }
        }
    }
}
