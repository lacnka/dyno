import QtQuick
import "../data/PointerTools.js" as PointerTools

// Settings > Mouse & Touchpad > Test: try the mouse or touchpad here.
//   * the mouse picture lights each button while it is held (left, middle,
//     right, back, forward) and counts the presses;
//   * a second left click says whether it was quick enough for a
//     double-click;
//   * the wheel (or two fingers) fills the scroll meter;
//   * the pointer leaves a short fading trail inside the box.
// Nothing runs while the pointer is outside the box: the only timer fades
// the trail and stops once it is gone.
Column {
    id: root

    required property var settings

    // Draws its own boxes; search skips it.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 12

    property var held: ({})
    property var counts: ({ left: 0, middle: 0, right: 0, back: 0, forward: 0 })
    property real lastLeftPress: -1
    property string clickVerdict: ""
    property int clickGap: -1
    property real scrollTotal: 0
    property int scrollUp: 0
    property int scrollDown: 0
    property var trail: []

    readonly property int doubleClickLimit: Qt.styleHints.mouseDoubleClickInterval

    function buttonName(button) {
        if (button === Qt.LeftButton) return "left"
        if (button === Qt.MiddleButton) return "middle"
        if (button === Qt.RightButton) return "right"
        if (button === Qt.BackButton) return "back"
        if (button === Qt.ForwardButton) return "forward"
        return ""
    }

    function press(button, now) {
        const name = root.buttonName(button)

        if (name === "")
            return

        const held = Object.assign({}, root.held)
        held[name] = true
        root.held = held

        const counts = Object.assign({}, root.counts)
        counts[name]++
        root.counts = counts

        if (name === "left") {
            if (root.lastLeftPress >= 0 && now - root.lastLeftPress <= 2000) {
                root.clickGap = Math.round(now - root.lastLeftPress)
                root.clickVerdict = PointerTools.doubleClickVerdict(root.clickGap, root.doubleClickLimit)
                root.lastLeftPress = -1
            } else {
                root.lastLeftPress = now
            }
        }
    }

    function release(button) {
        const name = root.buttonName(button)

        if (name === "")
            return

        const held = Object.assign({}, root.held)
        delete held[name]
        root.held = held
    }

    function wheel(deltaY) {
        const n = PointerTools.wheelNotches(deltaY)

        root.scrollTotal += n

        if (n > 0) root.scrollUp++
        else if (n < 0) root.scrollDown++

        scrollRest.restart()
    }

    function reset() {
        root.held = ({})
        root.counts = ({ left: 0, middle: 0, right: 0, back: 0, forward: 0 })
        root.lastLeftPress = -1
        root.clickVerdict = ""
        root.clickGap = -1
        root.scrollTotal = 0
        root.scrollUp = 0
        root.scrollDown = 0
        root.trail = []
    }

    // The meter empties a moment after the last turn of the wheel.
    Timer {
        id: scrollRest
        interval: 1600
        onTriggered: root.scrollTotal = 0
    }

    // Fades the trail; runs only while there is one.
    Timer {
        interval: 60
        repeat: true
        running: root.trail.length > 0
        onTriggered: root.trail = PointerTools.trailAfter(root.trail, Date.now(), 600)
    }

    Row {
        width: parent.width
        spacing: 12

        // The mouse, lit by the buttons held.
        PointerStage {
            id: stage

            settings: root.settings
            width: 128
            height: 150
            mode: "mouse"
            showScreen: false
            pressed: root.held
            wheelTicks: root.scrollTotal
        }

        // The box to try things in.
        Rectangle {
            id: box

            width: parent.width - stage.width - 12
            height: 150
            radius: 18
            clip: true

            color: root.colors.surfaceContainer
            border.width: 1
            border.color: area.containsMouse ? root.colors.accent : root.colors.outlineVariant

            Repeater {
                model: root.trail

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    readonly property real life: (index + 1) / Math.max(1, root.trail.length)

                    width: 4 + 8 * life
                    height: width
                    radius: width / 2
                    x: modelData.x - width / 2
                    y: modelData.y - height / 2
                    color: root.colors.accent
                    opacity: 0.15 + 0.6 * life
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 32
                visible: root.trail.length === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: "Move, click and scroll here"
                color: root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight
            }

            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.AllButtons

                onPositionChanged: mouse => root.trail = PointerTools.trailWith(root.trail, mouse.x, mouse.y, Date.now(), 600, 20)
                onPressed: mouse => root.press(mouse.button, Date.now())
                onReleased: mouse => root.release(mouse.button)
                onCanceled: root.held = ({})
                onExited: root.held = ({})
                onWheel: wheel => root.wheel(wheel.angleDelta.y)
            }
        }
    }

    // Counts of each button.
    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: [
                { id: "left", label: "Left" }, { id: "middle", label: "Middle" }, { id: "right", label: "Right" },
                { id: "back", label: "Back" }, { id: "forward", label: "Forward" }
            ]

            delegate: Rectangle {
                required property var modelData

                readonly property bool on: root.held[modelData.id] === true

                width: chip.implicitWidth + 20
                height: 26
                radius: 13
                color: on ? root.colors.accent : root.colors.surfaceContainerHigh

                Behavior on color {
                    enabled: root.settings.motion.global.motionEnabled
                    ColorAnimation { duration: 120 }
                }

                Text {
                    id: chip
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: modelData.label + "  " + root.counts[modelData.id]
                    color: parent.on ? root.colors.textOnAccent : root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.normalFontWeight
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    // Double-click and scroll results.
    Row {
        width: parent.width
        spacing: 12

        Rectangle {
            width: (parent.width - 12) / 2
            height: 74
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Column {
                x: 14
                y: 12
                width: parent.width - 28
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    text: "Double-click"
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(12)
                    font.weight: Font.DemiBold
                }

                SettingsHint {
                    settings: root.settings
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: root.clickVerdict === ""
                        ? "Click twice in the box. Limit: " + root.doubleClickLimit + " ms."
                        : root.clickVerdict + " · " + root.clickGap + " ms"
                    color: root.clickVerdict.indexOf("Two single") === 0 ? root.colors.warning
                        : root.clickVerdict !== "" ? root.colors.success : root.colors.secondaryText
                }
            }
        }

        Rectangle {
            width: (parent.width - 12) / 2
            height: 74
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Column {
                x: 14
                y: 12
                width: parent.width - 28
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: "Scroll  ↑ " + root.scrollUp + "   ↓ " + root.scrollDown
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(12)
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }

                // The meter: fills with each notch, in the direction scrolled.
                Rectangle {
                    width: parent.width
                    height: 10
                    radius: 5
                    color: root.colors.surfaceContainerHigh

                    Rectangle {
                        height: parent.height
                        radius: 5
                        width: parent.width * PointerTools.meterLevel(root.scrollTotal, 10)
                        x: root.scrollTotal < 0 ? parent.width - width : 0
                        color: root.scrollTotal < 0 ? root.colors.warning : root.colors.accent

                        Behavior on width {
                            enabled: root.settings.motion.global.motionEnabled
                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                        }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    text: root.scrollTotal === 0 ? "Turn the wheel or slide two fingers"
                        : (root.scrollTotal > 0 ? "Up " : "Down ") + Math.abs(Math.round(root.scrollTotal * 10) / 10) + " notches"
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
