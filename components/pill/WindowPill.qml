import QtQuick
import "../layout"
import "../windows"
import "../data/WindowActions.js" as WindowActions

// The pill about windows, left of the resting island (R71): how the active
// window stands, the layout of the workspace, a mark while Gaming or Power
// saver counts, and the minimised windows as app icons (the first three, dots
// for the rest; all of them while the pointer is over the pill). A click on a
// part changes it, a click on an app brings its window back.
SidePill {
    id: root

    // WindowManager.
    property var manager: null
    // WindowModeManager.
    property var modeManager: null

    property bool shown: false
    property bool stateShown: true
    property bool layoutShown: true
    property bool modeShown: true
    property bool minimisedShown: true

    // What WindowMenuLayer opens: the kind, the window, and the part under
    // which the menu hangs.
    signal menuRequested(string kind, string address, var item)
    signal restoreRequested(string address)

    readonly property var client: root.stateShown && root.manager ? root.manager.active : null
    readonly property string layout: root.layoutShown && root.manager ? root.manager.layout : ""
    readonly property var modes: root.modeShown && root.modeManager ? root.modeManager.active : []
    readonly property var minimised: root.minimisedShown && root.manager ? root.manager.minimised : []

    wanted: root.shown && (root.client !== null || root.layout !== "" || root.modes.length > 0 || root.minimised.length > 0)

    // It stays open for a moment after the pointer left, so that its edge does
    // not run away from under it.
    property bool opened: false
    onPointerHoveredChanged: {
        if (root.pointerHovered) {
            closing.stop()
            root.opened = true
        } else {
            closing.restart()
        }
    }

    Timer {
        id: closing

        interval: 350
        onTriggered: root.opened = false
    }

    readonly property var items: root.opened ? WindowActions.openItems(root.minimised) : WindowActions.closedItems(root.minimised)

    // One unit of air around everything, as in the workspace pill.
    readonly property real air: Math.round(root.height / 6)
    readonly property real cell: root.height - root.air * 2
    readonly property real picture: Math.round(root.cell * 0.8)

    readonly property color ink: root.settings.pillColors.moduleIconColor

    width: root.wanted ? row.implicitWidth + root.air * 2 : 0

    Behavior on width {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    // One part: as high as the pill, lit up under the pointer.
    component Part: Item {
        id: part

        property string words: ""
        default property alias content: holder.data

        signal picked()

        width: root.cell + 4
        height: root.height

        Accessible.role: Accessible.Button
        Accessible.name: part.words
        Accessible.onPressAction: part.picked()

        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: root.cell
            radius: height / 2
            color: root.ink
            opacity: partTap.pressed ? 0.24 : partHover.hovered ? 0.14 : 0

            Behavior on opacity {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 120 }
            }
        }

        Item {
            id: holder

            anchors.fill: parent
        }

        HoverHandler {
            id: partHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: partTap

            onTapped: part.picked()
        }
    }

    // While the pill grows or shrinks its parts do not stand outside it.
    Item {
        anchors.fill: parent
        clip: true

        Row {
            id: row

            x: root.air
            height: root.height

            Part {
                id: statePart

                objectName: "statePart"
                visible: root.client !== null
                words: root.client ? WindowActions.modeLabel(root.client.state) + (root.client.pinned ? ", always on top" : "") : ""
                onPicked: root.menuRequested("window", root.client.address, statePart)

                WindowGlyph {
                    anchors.centerIn: parent
                    kind: root.client ? root.client.state : "tiled"
                    color: root.ink
                }

                // Always on top.
                Rectangle {
                    visible: root.client !== null && root.client.pinned
                    x: parent.width / 2 + 6
                    y: parent.height / 2 - 9
                    width: 5
                    height: 5
                    radius: 2.5
                    color: root.settings.pillColors.activeColor
                }
            }

            Part {
                id: layoutPart

                objectName: "layoutPart"
                visible: root.layout !== ""
                words: "Layout: " + WindowActions.layoutLabel(root.layout)
                width: layoutName.implicitWidth + 12
                onPicked: root.menuRequested("layout", "", layoutPart)

                Text {
                    id: layoutName

                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: WindowActions.layoutLabel(root.layout)
                    color: root.ink
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: Font.Medium
                }
            }

            Repeater {
                model: root.modes

                Part {
                    id: modePart

                    required property var modelData

                    objectName: "modePart-" + modelData.id
                    words: modelData.label + ": " + modelData.why
                    onPicked: root.menuRequested("mode", "", modePart)

                    AdaptiveIcon {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        settings: root.settings
                        source: root.settings.settingsIconSource(modePart.modelData.id === "gaming" ? "play" : "battery")
                        tintColor: root.settings.pillColors.activeColor
                    }
                }
            }

            // The minimised windows.
            Item {
                visible: root.minimised.length > 0 && (root.client !== null || root.layout !== "" || root.modes.length > 0)
                width: 9
                height: root.height

                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: Math.round(root.height * 0.4)
                    color: root.ink
                    opacity: 0.3
                }
            }

            Repeater {
                model: root.items

                Part {
                    id: appPart

                    required property var modelData

                    objectName: modelData.dot ? "hiddenDot" : "hiddenApp"
                    words: "Bring back " + (modelData.title || modelData.app)
                    width: modelData.dot ? 6 + root.air : root.cell + 4
                    onPicked: root.restoreRequested(modelData.address)

                    Rectangle {
                        visible: appPart.modelData.dot
                        anchors.centerIn: parent
                        width: 6
                        height: 6
                        radius: 3
                        color: root.ink
                        opacity: 0.45
                    }

                    // Without an icon for the app: its first letter.
                    Text {
                        visible: !appPart.modelData.dot && picture.status !== Image.Ready && picture.status !== Image.Loading
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: String(appPart.modelData.app || "?").charAt(0).toUpperCase()
                        color: root.ink
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(12)
                        font.weight: Font.DemiBold
                    }

                    Image {
                        id: picture

                        visible: !appPart.modelData.dot
                        anchors.centerIn: parent
                        width: root.picture
                        height: root.picture
                        source: appPart.modelData.dot ? "" : root.settings.windowIconUrl(appPart.modelData.app)
                        sourceSize: Qt.size(48, 48)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                        mipmap: true
                    }
                }
            }
        }
    }
}
