import QtQuick
import "../layout"
import "../pill"
import "../data/Alarms.js" as Alarms

// The timer, stopwatch and alarm as their own small pill, right of the
// resting island (the waveform and notification pills go right of it).
// Shown while a timer or stopwatch runs, an alarm is snoozed, or something
// rings; then it widens with Snooze and Stop. A click on the rest of it
// opens the Calendar popup, where the timer and stopwatch live. Its one
// timer ticks once a second only while it is shown and counting.
SidePill {
    id: root

    // AlarmManager (may be null in tests of other parts).
    property var alarms: null

    signal activated()

    readonly property bool ringing: !!root.alarms && root.alarms.ringing !== null
    readonly property bool counting: !!root.alarms
        && (root.alarms.timer !== null || root.alarms.stopwatchRunning || root.alarms.snoozed !== null)

    wanted: root.ringing || root.counting
    pointerShape: Qt.PointingHandCursor

    // What rings can be stopped with the Island open as well (R75).
    shownNow: root.ringing || (root.counting && root.systemTrayReady && !root.moduleOpen && !root.tucked)

    // What it shows: "ring", "timer", "stopwatch", "snooze" or "".
    readonly property string mode: root.ringing ? "ring"
        : !root.alarms ? ""
        : root.alarms.timer !== null ? "timer"
        : root.alarms.stopwatchRunning ? "stopwatch"
        : root.alarms.snoozed !== null ? "snooze" : ""

    // The clock the faces read; moved by the tick below.
    property real now: Date.now()

    readonly property string faceText: {
        const t = root.now
        if (!root.alarms) return ""
        switch (root.mode) {
        case "ring": return root.alarms.ringing.label
        case "timer": return Alarms.timerText(Alarms.timerRemaining(root.alarms.timer, t))
        case "stopwatch": return Alarms.timerText(Alarms.stopwatchElapsed(root.alarms.stopwatch, t))
        case "snooze": return Alarms.timerText(Math.max(0, root.alarms.snoozed.at - t))
        default: return ""
        }
    }

    readonly property real padding: Math.round(root.height * 0.3)
    readonly property real gap: Math.round(root.height * 0.22)
    readonly property real buttonHeight: root.height - 8

    // With buttons the last one sits as far from the end as from the top
    // and bottom (concentric with the capsule).
    readonly property real endPadding: root.ringing ? (root.height - root.buttonHeight) / 2 : root.padding

    width: Math.round(row.implicitWidth + root.padding + root.endPadding)

    Timer {
        interval: 1000
        repeat: true
        running: root.shownNow && root.mode !== "ring"
            && (root.mode !== "timer" || (root.alarms && root.alarms.timerRunning))
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            // A timer or snooze that ran out while the computer slept rings now, not a whole sleep late (R67).
            if (root.alarms && root.alarms.catchUp)
                root.alarms.catchUp()
        }
    }

    Row {
        id: row

        x: root.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.gap

        AdaptiveIcon {

            anchors.verticalCenter: parent.verticalCenter
            width: root.settings.notificationCentreIconSize
            height: width
            settings: root.settings
            source: root.settings.iconUrl(root.mode === "timer" || root.mode === "stopwatch" ? "settings/timer" : "settings/clock")
            tintColor: root.ringing || (root.mode === "timer" && root.alarms && !root.alarms.timerRunning)
                ? root.settings.pillColors.activeColor
                : root.settings.islandColors.common.accent

            // A gentle sway while something rings (none under reduced motion).
            SequentialAnimation on rotation {
                running: root.ringing && root.shownNow && root.settings.motion.global.motionEnabled
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 12; duration: 140; easing.type: Easing.OutCubic }
                NumberAnimation { to: -12; duration: 280; easing.type: Easing.InOutCubic }
                NumberAnimation { to: 0; duration: 140; easing.type: Easing.InCubic }
                PauseAnimation { duration: 700 }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.faceText
            textFormat: Text.PlainText
            elide: Text.ElideRight
            width: Math.min(implicitWidth, root.ringing ? 140 : 90)
            color: root.settings.idleColors.clockColor
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dateFontSize
            font.weight: root.settings.mediumFontWeight
            font.features: { "tnum": 1 }
        }

        Repeater {
            model: root.ringing ? [
                { id: "snooze", text: root.alarms.ringing.kind === "timer" ? "+1 min" : "Snooze" },
                { id: "stop", text: "Stop" }
            ] : []

            delegate: Rectangle {
                id: button

                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                height: root.buttonHeight
                width: label.implicitWidth + height
                radius: height / 2
                color: modelData.id === "stop"
                    ? root.settings.pillColors.activeColor
                    : Qt.rgba(root.settings.idleColors.clockColor.r, root.settings.idleColors.clockColor.g,
                              root.settings.idleColors.clockColor.b, buttonTap.pressed ? 0.24 : buttonHover.hovered ? 0.18 : 0.12)
                opacity: modelData.id === "stop" && buttonTap.pressed ? 0.8 : 1

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: button.modelData.text
                    textFormat: Text.PlainText
                    color: button.modelData.id === "stop"
                        ? root.settings.idleColors.surfaceColor
                        : root.settings.idleColors.clockColor
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.dateFontSize - 1
                    font.weight: Font.DemiBold
                }

                HoverHandler { id: buttonHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: buttonTap
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        if (button.modelData.id === "stop")
                            root.alarms.dismiss()
                        else
                            root.alarms.snooze()
                    }
                }
            }
        }
    }

    // A click outside the buttons opens the Calendar popup.
    TapHandler {
        enabled: root.enabled && !root.ringing
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.activated()
    }

    Behavior on width {
        enabled: root.settings.motion.global.motionEnabled && root.shownNow
        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
    }
}
