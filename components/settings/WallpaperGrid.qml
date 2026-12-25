import QtQuick
import QtQuick.Effects
import "../layout"
import "../data/Wallpaper.js" as Wallpaper

// Small pictures of a folder's wallpapers; click one to use it. Only
// `pageSize` thumbnails are made at a time ("Show more" adds the next ones),
// each decoded small, in the background, and not cached, so a big folder
// costs little.
Rectangle {
    id: root

    required property var settings

    property var images: []
    property string current: ""
    property int pageSize: 18
    property int shownCount: pageSize
    // For the window's search (the page names it).
    property string title: ""

    signal picked(string path)

    readonly property bool boxedByItself: true
    readonly property var colors: settings.popupColors.common
    readonly property real cellWidth: Math.floor((root.width - 16 - 2 * 10) / 3)
    readonly property real cellHeight: Math.round(root.cellWidth * 0.62)

    onImagesChanged: root.shownCount = root.pageSize

    width: parent ? parent.width : 400
    height: grid.height + (more.visible ? more.height + 10 : 0) + 16
    radius: 14
    color: root.colors.surfaceContainer
    border.width: 1
    border.color: root.colors.outlineVariant

    Flow {
        id: grid

        x: 8
        y: 8
        width: parent.width - 16
        spacing: 10

        Repeater {
            model: root.images.slice(0, root.shownCount)

            delegate: Rectangle {
                id: cell

                required property string modelData

                readonly property bool isCurrent: modelData === root.current

                // The picture's inset inside the cell (room for the accent ring).
                readonly property real pictureInset: cell.isCurrent ? 3 : 0

                width: root.cellWidth
                height: root.cellHeight
                // Concentric with the box: its radius less the grid's 8 px inset.
                radius: root.settings.nestedRadius(root.radius, grid.x)
                color: root.colors.surfaceContainerHigh
                border.width: cell.isCurrent ? 2 : 0
                border.color: root.colors.accent

                Accessible.role: Accessible.Button
                Accessible.name: Wallpaper.fileName(cell.modelData)

                Image {
                    id: picture

                    anchors.fill: parent
                    anchors.margins: cell.pictureInset
                    visible: false
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(Math.round(root.cellWidth * 1.5), Math.round(root.cellHeight * 1.5))
                    source: Wallpaper.fileUrl(cell.modelData)
                }

                // Rounded mask, so the picture's square corners do not poke
                // out of the cell (same technique as CoverArtwork).
                Item {
                    id: pictureMask

                    anchors.fill: picture
                    visible: false
                    layer.enabled: true
                    layer.smooth: true

                    Rectangle {
                        anchors.fill: parent
                        radius: root.settings.rowRadius(cell.radius, cell.pictureInset)
                    }
                }

                MultiEffect {
                    anchors.fill: picture
                    visible: picture.status === Image.Ready
                    source: picture
                    maskEnabled: true
                    // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    maskSource: pictureMask
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: area.containsMouse && !cell.isCurrent ? 2 : 0
                    border.color: root.colors.outline
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(cell.modelData)
                }
            }
        }
    }

    SettingsButton {
        id: more

        anchors.top: grid.bottom
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.images.length > root.shownCount

        settings: root.settings
        label: "Show more (" + (root.images.length - root.shownCount) + ")"

        onClicked: root.shownCount += root.pageSize
    }
}
