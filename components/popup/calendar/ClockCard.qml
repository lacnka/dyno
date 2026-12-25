import QtQuick
import "../../data/Alarms.js" as Alarms
import "../../theme"

// The timer or the stopwatch, in the Calendar popup's card (R63). The
// state lives in AlarmManager, so both keep going when the popup closes
// (the Island's clock pill shows them). The face ticks only while shown:
// once a second for the timer, ten times for the stopwatch while it runs.
Item {
    id: root

    required property var settings
    // AlarmManager.
    property var alarms: null
    // "timer" or "stopwatch".
    property string mode: "timer"
    // Shown and the popup open.
    property bool active: false
    // The card's corner, for the buttons inside it.
    property real outerRadius: 16

    readonly property var colours: root.settings.islandColors.common
    // The accent and its text colour come as a readable pair.
    readonly property color accent: root.colours.accent

    property real now: Date.now()

    // A tint of the text colour: buttons and the progress track stand out on the card.
    function ink(alpha) { return Qt.rgba(root.colours.text.r, root.colours.text.g, root.colours.text.b, alpha) }

    Timer {
        interval: root.mode === "stopwatch" ? 100 : 1000
        repeat: true
        triggeredOnStart: true
        running: root.active && !!root.alarms
            && (root.mode === "timer" ? root.alarms.timerRunning : root.alarms.stopwatchRunning)
        onTriggered: root.now = Date.now()
    }
    onModeChanged: root.now = Date.now()
    onActiveChanged: root.now = Date.now()

    readonly property var presets: [1, 3, 5, 10, 15, 25, 30, 60]

    // A small rounded button.
    component CardButton: SmoothRectangle {
        id: button

        property string text: ""
        property bool primary: false
        signal clicked()

        height: 28
        width: Math.max(64, buttonLabel.implicitWidth + 24)
        radius: root.settings.rowRadius(root.outerRadius, 8)
        smoothness: root.settings.cornerSmoothness
        color: button.primary
            ? (buttonTap.pressed ? Qt.darker(root.accent, 1.15) : root.accent)
            : root.ink(buttonTap.pressed ? 0.22 : buttonHover.hovered ? 0.16 : 0.10)

        Text {
            id: buttonLabel
            anchors.centerIn: parent
            text: button.text
            textFormat: Text.PlainText
            color: button.primary ? root.colours.textOnAccent : root.colours.text
            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        HoverHandler { id: buttonHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: buttonTap; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: button.clicked() }
    }

    // ---------------------------------------------------------------- timer: presets

    Grid {

        objectName: "timerPresets"
        visible: root.mode === "timer" && !!root.alarms && root.alarms.timer === null
        anchors.centerIn: parent
        columns: 4
        spacing: 8

        Repeater {
            model: root.presets

            CardButton {
                required property int modelData
                width: (root.width - 28 - 3 * 8) / 4
                text: modelData === 60 ? "1 h" : modelData + " min"
                onClicked: root.alarms.startTimer(modelData * 60000, "")
            }
        }
    }

    // ---------------------------------------------------------------- timer: running

    Column {
        objectName: "timerFace"
        visible: root.mode === "timer" && !!root.alarms && root.alarms.timer !== null
        anchors.centerIn: parent
        width: root.width - 28
        spacing: 8

        readonly property real remaining: root.alarms && root.alarms.timer ? Alarms.timerRemaining(root.alarms.timer, root.now) : 0

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Alarms.timerText(parent.remaining)
            textFormat: Text.PlainText
            color: root.alarms && root.alarms.timerRunning ? root.colours.text : root.colours.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 30
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }

        // How much is gone.
        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: root.ink(0.12)

            Rectangle {
                height: parent.height
                radius: 2
                color: root.accent
                width: parent.width * (root.alarms && root.alarms.timer ? Alarms.timerProgress(root.alarms.timer, root.now) : 0)
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            CardButton {
                primary: true
                text: root.alarms && root.alarms.timerRunning ? "Pause" : "Resume"
                visible: !(root.alarms && root.alarms.ringing && root.alarms.ringing.kind === "timer")
                onClicked: root.alarms.timerRunning ? root.alarms.pauseTimer() : root.alarms.resumeTimer()
            }
            CardButton { text: "+1 min"; onClicked: root.alarms.addToTimer(60000) }
            CardButton { text: "Cancel"; onClicked: root.alarms.cancelTimer() }
        }
    }

    // ---------------------------------------------------------------- stopwatch

    Column {
        objectName: "stopwatchFace"
        visible: root.mode === "stopwatch"
        anchors.centerIn: parent
        width: root.width - 28
        spacing: 6

        readonly property var sw: root.alarms ? root.alarms.stopwatch : null

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Alarms.stopwatchText(parent.sw ? Alarms.stopwatchElapsed(parent.sw, root.now) : 0)
            textFormat: Text.PlainText
            color: root.colours.text
            font.family: root.settings.fontFamily
            font.pixelSize: 30
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }

        // The last two laps, newest first.
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !!parent.sw && parent.sw.laps.length > 0
            textFormat: Text.PlainText
            text: {
                const sw = parent.sw
                if (!sw || sw.laps.length === 0) return ""
                const n = sw.laps.length
                const parts = []
                for (let i = n - 1; i >= Math.max(0, n - 2); i--)
                    parts.push("Lap " + Alarms.lapNumber(sw, i) + "  " + Alarms.stopwatchText(sw.laps[i]))
                return parts.join("     ")
            }
            color: root.colours.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 11
            font.features: { "tnum": 1 }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            CardButton {
                primary: true
                text: root.alarms && root.alarms.stopwatchRunning ? "Pause" : (parent.parent.sw ? "Resume" : "Start")
                onClicked: root.alarms.stopwatchRunning ? root.alarms.pauseStopwatch() : root.alarms.startStopwatch()
            }
            CardButton {
                text: root.alarms && root.alarms.stopwatchRunning ? "Lap" : "Reset"
                enabled: !!parent.parent.sw
                opacity: enabled ? 1 : 0.5
                onClicked: root.alarms.stopwatchRunning ? root.alarms.lap() : root.alarms.resetStopwatch()
            }
        }
    }
}
