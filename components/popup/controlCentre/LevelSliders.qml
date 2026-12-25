import QtQuick
import "../../layout"
import "../../theme"

// Output volume and screen brightness. A row is dimmed and ignores input when
// its tool (wpctl / brightnessctl) did not answer.
Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceRadius: settings.controlCentreRadius

    height: settings.controlCentreLevelsHeight

    readonly property int rowHeight: 34
    readonly property int minimumBrightness: 5

    SmoothRectangle {
        anchors.fill: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )
        smoothness: root.settings.cornerSmoothness

        color: root.settings.islandColors.controlCentre.card

        antialiasing: true
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10

        spacing: 6

        // =================================
        // VOLUME
        // =================================

        LevelRow {
            iconName: root.manager.volumeMuted || root.manager.volumeLevel === 0
                ? "volume-muted"
                : "volume"

            level: root.manager.volumeLevel
            available: root.manager.volumeAvailable
            dimmed: root.manager.volumeMuted

            onLevelRequested: percent => root.manager.setVolume(percent)
            onIconTapped: root.manager.toggleMute()
        }

        // =================================
        // BRIGHTNESS
        // =================================

        LevelRow {
            iconName: "brightness"

            level: root.manager.brightnessLevel
            available: root.manager.brightnessAvailable
            minimum: root.minimumBrightness

            onLevelRequested: percent => root.manager.setBrightness(percent)
        }
    }

    component LevelRow: Item {
        id: row

        required property string iconName
        required property int level

        property bool available: true
        property bool dimmed: false
        property int minimum: 0

        signal levelRequested(int percent)
        signal iconTapped()

        width: parent.width
        height: root.rowHeight

        opacity: row.available ? 1 : 0.45

        Item {
            id: iconButton

            width: row.height
            height: row.height

            SwapIcon {
                anchors.centerIn: parent

                settings: root.settings

                width: 18
                height: 18

                icon: root.settings.controlCentreAssetIconSource(row.iconName)

                tintColor: root.settings.islandColors.controlCentre.text
            }

            TapHandler {
                enabled: row.available

                onTapped: row.iconTapped()
            }
        }

        Item {
            id: track

            anchors.left: iconButton.right
            anchors.leftMargin: 4
            anchors.right: percentText.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            height: row.height

            // While dragging, the bar follows the pointer directly (no wait
            // for wpctl / brightnessctl to answer). Otherwise it follows the
            // reported level and eases towards changes made elsewhere.
            property real dragRatio: 0
            property real settledRatio: Math.max(0, Math.min(1, row.level / 100))

            readonly property real ratio: drag.pressed ? dragRatio : settledRatio

            Behavior on settledRatio {
                enabled: !drag.pressed && root.settings.motion.global.motionEnabled

                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            // Last percentage sent; avoids a command per pixel.
            property int lastRequested: -1

            property real trackHeight: drag.pressed ? 8 : 6
            property real thumbSize: drag.pressed ? 18 : 14

            Behavior on trackHeight {
                NumberAnimation { duration: 90 }
            }

            Behavior on thumbSize {
                NumberAnimation { duration: 90 }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter

                width: parent.width
                height: track.trackHeight
                radius: height / 2

                color: root.settings.islandColors.controlCentre.mediaProgressTrack

                Rectangle {
                    width: parent.width * track.ratio
                    height: parent.height
                    radius: parent.radius

                    color: root.settings.islandColors.controlCentre.accent

                    opacity: row.dimmed ? 0.4 : 1
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter

                x: Math.max(0, Math.min(parent.width - width, parent.width * track.ratio - width / 2))

                width: track.thumbSize
                height: track.thumbSize
                radius: width / 2

                color: root.settings.islandColors.controlCentre.accent
            }

            MouseArea {
                id: drag
                objectName: "levelArea"

                anchors.fill: parent

                enabled: row.available

                cursorShape: Qt.PointingHandCursor

                preventStealing: true

                function request(position) {
                    const ratio = Math.max(0, Math.min(1, position / width))
                    const percent = Math.max(row.minimum, Math.round(ratio * 100))

                    // Bar and thumb never go below the allowed minimum.
                    track.dragRatio = percent / 100

                    if (percent === track.lastRequested)
                        return

                    track.lastRequested = percent
                    row.levelRequested(percent)
                }

                onPressed: mouse => request(mouse.x)

                onPositionChanged: mouse => {
                    if (pressed)
                        request(mouse.x)
                }

                onReleased: track.lastRequested = -1
                onCanceled: track.lastRequested = -1

                // Mouse wheel: 2 % per notch (120). A touchpad sends many small
                // steps, which are added up (R75).
                property real wheelRest: 0

                onWheel: wheel => {
                    // A sideways scroll (touchpad) changes nothing: before,
                    // a zero vertical delta counted as "down" (R53).
                    if (wheel.angleDelta.y === 0)
                        return

                    if (wheelRest * wheel.angleDelta.y < 0)
                        wheelRest = 0
                    wheelRest += wheel.angleDelta.y

                    const steps = Math.trunc(wheelRest / 60)
                    if (steps === 0)
                        return

                    wheelRest -= steps * 60
                    row.levelRequested(Math.max(row.minimum, Math.min(100, row.level + steps)))
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            id: percentText

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            width: 34

            horizontalAlignment: Text.AlignRight

            text: row.available ? row.level + "%" : "n/a"

            color: root.settings.islandColors.controlCentre.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }
    }
}
