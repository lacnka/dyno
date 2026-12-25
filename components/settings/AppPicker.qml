import QtQuick
import Quickshell
import "../data/InstalledApps.js" as InstalledApps
import "../data/SystemShortcuts.js" as SystemShortcuts

// Picks an installed app, or a command that is typed (1.4.0): behind "Add an
// app" on the Keyboard page and in Hyprland > Startup apps.
Rectangle {
    id: root

    required property var settings
    property string placeholder: "Search apps"

    // { name, command, terminal, icon }
    signal picked(var app)
    signal cancelled()

    // Draws its own box (SettingsBoxedLists).
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property int few: 6
    readonly property var apps: root.visible ? InstalledApps.list([...DesktopEntries.applications.values], search.text) : []
    readonly property var shown: root.apps.slice(0, root.few)

    // For tests.
    readonly property alias search: search
    readonly property alias rows: rows
    readonly property alias command: command

    function pick(app) {
        root.picked(app)
        search.clear()
        command.clear()
    }

    function typed() {
        const text = command.text.trim()

        if (text !== "")
            root.pick({ name: SystemShortcuts.programOf(text), command: text, terminal: false, icon: "" })
    }

    width: parent ? parent.width : 400
    height: content.implicitHeight + 24
    radius: 14
    color: root.settings.popupColors.common.surfaceContainerHigh

    onVisibleChanged: if (visible) search.focusField()

    Column {
        id: content

        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8

        SettingsSearchField {
            id: search

            width: parent.width
            settings: root.settings
            placeholder: root.placeholder
            onActivated: if (root.shown.length > 0) root.pick(root.shown[0])
        }

        Column {
            width: parent.width

            Repeater {
                id: rows

                model: root.shown

                Rectangle {
                    id: row

                    required property var modelData

                    width: content.width
                    height: 40
                    radius: 10
                    color: hover.hovered || row.activeFocus ? root.settings.popupColors.common.hover : "transparent"

                    activeFocusOnTab: true
                    Keys.onReturnPressed: root.pick(row.modelData)
                    Keys.onSpacePressed: root.pick(row.modelData)

                    Image {
                        id: picture

                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        source: row.modelData.icon !== "" ? root.settings.appIconUrl(row.modelData.icon, "application-x-executable") : ""
                        sourceSize: Qt.size(52, 52)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                        mipmap: true
                    }

                    SettingsRowIcon {
                        visible: picture.status !== Image.Ready
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        icon: "apps"
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 46
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter

                        textFormat: Text.PlainText
                        text: row.modelData.name
                        elide: Text.ElideRight
                        color: root.settings.popupColors.common.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(12)
                        font.weight: root.settings.normalFontWeight
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.pick(row.modelData)
                    }
                }
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: root.apps.length === 0 ? (search.text !== "" ? "No app with that name. You can type its command below." : "No apps found. You can type a command below.")
                : root.apps.length > root.few ? (root.apps.length - root.few) + " more. Type a few letters to find one." : ""
            visible: text !== ""
        }

        Row {
            width: parent.width
            spacing: 8

            SettingsSearchField {
                id: command

                width: parent.width - add.width - cancel.width - 16
                settings: root.settings
                icon: "text"
                maximumLength: 400
                placeholder: "Or type a command"
                onActivated: root.typed()
            }

            SettingsButton {
                id: add

                height: command.height
                settings: root.settings
                label: "Add"
                enabled: command.text.trim() !== ""
                onClicked: root.typed()
            }

            SettingsButton {
                id: cancel

                height: command.height
                settings: root.settings
                label: "Cancel"
                onClicked: root.cancelled()
            }
        }
    }
}
