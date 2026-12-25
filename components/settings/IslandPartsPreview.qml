import QtQuick
import "../layout"
import "../windows"

// A small live picture of the resting Island and the pills beside it, for
// Settings > Island. Each part slides in or out as it is turned on or off,
// so the effect of a switch is seen before the page is closed. Drawn with
// plain shapes, in the Island's own colours.
Rectangle {
    id: root

    required property var settings
    required property var preferences

    readonly property var colors: settings.popupColors.common
    readonly property real unit: 26
    readonly property real wsAir: Math.round(root.unit / 6)
    readonly property real wsDot: root.wsAir

    readonly property bool trayOn: root.preferences.systemTrayEnabled
    readonly property bool workspacesOn: root.preferences.workspacePillEnabled
    readonly property bool windowsOn: root.preferences.windowPillEnabled
        && (root.preferences.windowPillState || root.preferences.windowPillLayout || root.preferences.windowPillMinimised)
    readonly property bool privacyOn: root.preferences.privacyDotsEnabled
    readonly property bool chargeOn: root.preferences.chargeIndicatorEnabled
    readonly property bool waveformOn: root.preferences.waveformPillEnabled && root.preferences.idleMediaMiniEnabled
    readonly property bool coverOn: root.preferences.idleMediaMiniEnabled

    readonly property color surface: root.settings.idleColors.surfaceColor
    readonly property color ink: root.settings.idleColors.clockColor
    readonly property color accent: root.colors.accent

    // Draws its own box: the page puts no card around it.
    readonly property bool boxedByItself: true

    width: parent ? parent.width : 400
    height: 92
    radius: 18

    // The shared backdrop (R56) paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    // One part: as wide as its content plus the gap while on, 0 while off.
    component Part: Item {
        id: part

        property bool on: true
        property real naturalWidth: 0
        default property alias content: holder.data

        height: root.unit
        width: part.on ? part.naturalWidth + 8 : 0
        clip: true

        Item {
            id: holder

            width: part.naturalWidth
            height: parent.height
            opacity: part.on ? 1 : 0
            scale: part.on ? 1 : 0.6

            Behavior on opacity {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            Behavior on scale {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }
        }

        Behavior on width {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }
    }

    component Capsule: Rectangle {
        height: root.unit
        radius: height / 2
        color: root.surface
    }

    Row {
        id: row

        // The trailing gap of the last part is not part of the picture.
        x: (root.width - (row.width - 8)) / 2
        y: (root.height - root.unit) / 2

        Part {
            on: root.trayOn
            naturalWidth: 46

            Capsule {
                width: 46

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: 2
                        delegate: Rectangle { width: 10; height: 10; radius: 3; color: root.ink; opacity: 0.75 }
                    }
                }
            }
        }

        Part {
            on: root.workspacesOn
            naturalWidth: wsRow.width + root.wsAir + (root.unit - root.wsDot) / 2

            // The same rule as the real pill (R59), at this picture's height:
            // one unit of air (a sixth of the height) around the circle and
            // between items, both end items centred on the round ends.
            Capsule {
                width: wsRow.width + root.wsAir + (root.unit - root.wsDot) / 2

                Row {
                    id: wsRow

                    x: root.wsAir
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.wsAir

                    Rectangle {
                        width: root.unit - root.wsAir * 2; height: width; radius: width / 2
                        color: root.accent

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: "3"
                            color: root.colors.textOnAccent
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(10)
                            font.weight: Font.DemiBold
                        }
                    }

                    Repeater {
                        model: 2
                        delegate: Rectangle {
                            width: root.wsDot; height: width; radius: width / 2
                            color: root.ink; opacity: 0.5
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }

        Part {
            on: root.windowsOn
            naturalWidth: windowRow.width + 16

            Capsule {
                width: windowRow.width + 16

                Row {
                    id: windowRow

                    anchors.centerIn: parent
                    spacing: 6

                    WindowGlyph {
                        visible: root.preferences.windowPillState
                        kind: "floating"
                        color: root.ink
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        visible: root.preferences.windowPillLayout
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: "Dwindle"
                        color: root.ink
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(9)
                        font.weight: Font.Medium
                    }

                    Repeater {
                        model: root.preferences.windowPillMinimised ? 2 : 0
                        delegate: Rectangle { width: 12; height: 12; radius: 4; color: index === 0 ? "#4facfe" : "#ff9a3c"; anchors.verticalCenter: parent.verticalCenter; required property int index }
                    }
                }
            }
        }

        // The Island itself: cover, privacy dot, logo, clock, charging bolt.
        Item {
            height: root.unit
            width: island.width + 8

            Capsule {
                id: island

                width: islandRow.width + 20

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }

                Row {
                    id: islandRow

                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        visible: root.coverOn
                        width: 16; height: 16; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#ff6a3d" }
                            GradientStop { position: 1; color: "#7a2bd6" }
                        }
                    }

                    Rectangle {
                        visible: root.privacyOn
                        width: 6; height: 6; radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#ff453a"
                    }

                    Rectangle {
                        width: 11; height: 11; radius: 5.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: "transparent"
                        border.width: 2
                        border.color: root.ink
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: "12.59"
                        color: root.ink
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }

                    AdaptiveIcon {
                        visible: root.chargeOn
                        width: 11; height: 11
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        source: root.settings.iconUrl("settings/bolt")
                        tintColor: "#34c759"
                    }
                }
            }
        }

        Part {
            on: root.waveformOn
            naturalWidth: 40

            Capsule {
                width: 40

                // Still bars: a waveform that moved here would make the
                // Settings page lay itself out again on every frame.
                Row {
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: [5, 9, 12, 8, 4]

                        delegate: Rectangle {
                            required property int modelData
                            width: 2
                            height: modelData
                            radius: 1
                            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                            color: root.accent
                        }
                    }
                }
            }
        }

        Part {
            on: true
            naturalWidth: root.unit

            Capsule {
                width: root.unit

                Rectangle {
                    anchors.centerIn: parent
                    width: 9; height: 9; radius: 4.5
                    color: root.accent
                }
            }
        }
    }
}
