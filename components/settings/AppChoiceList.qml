import QtQuick
import Quickshell
import "../data/NewWindows.js" as NewWindows

// Every app with a choice of its own (R71): a search box and a row per app,
// the ones with a choice first, then the open ones. A few at a time, so a tab
// opens at once however many apps are installed.
//
// The order is made when the list or the search changes, not when a choice is
// made: a row does not run away from under the pointer.
Column {
    id: root

    required property var settings

    // Classes of the open windows.
    property var openClasses: []
    // Apps that have a choice, as texts ("Code|code").
    property var named: []
    // [{ value, label }], and the choice an app has ("" or a value).
    property var choices: []
    property var choiceFor: app => ""
    // The value that is no choice of its own.
    property string usual: ""
    property string placeholder: "Search apps"

    signal picked(string app, string value)

    readonly property int few: 6
    property bool everything: false

    property var apps: []
    readonly property var shown: search.text !== "" ? root.apps.slice(0, 60) : root.everything ? root.apps : root.apps.slice(0, Math.max(root.few, root.apps.filter(a => a.mode !== "").length))

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 10

    function sort() {
        root.apps = root.visible ? NewWindows.chosenList([...DesktopEntries.applications.values], root.openClasses, root.named, app => root.choiceFor(app) === root.usual ? "" : root.choiceFor(app), search.text) : root.apps
    }

    readonly property string openText: root.openClasses.join("\n")
    // An app that opens or closes waits while the pointer is on the list: the
    // row under it would become another one (R75).
    property bool waiting: false
    onOpenTextChanged: {
        if (pointer.hovered)
            root.waiting = true
        else
            root.sort()
    }

    HoverHandler {
        id: pointer

        onHoveredChanged: {
            if (pointer.hovered || !root.waiting)
                return
            root.waiting = false
            root.sort()
        }
    }

    onVisibleChanged: root.sort()
    Component.onCompleted: root.sort()

    SettingsSearchField {
        id: search

        objectName: "appSearch"
        readonly property bool boxedByItself: true

        width: parent.width
        settings: root.settings
        placeholder: root.placeholder
        onTextChanged: root.sort()
    }

    Column {
        visible: root.shown.length > 0
        width: parent.width

        Repeater {
            // By number: only what a row shows changes.
            model: root.shown.length

            Item {
                id: row

                required property int index

                readonly property var app: root.shown[row.index] || ({ app: "", name: "", icon: "", open: false })
                // One card around the rows (SettingsBoxedLists).
                readonly property string title: row.app.name
                readonly property var dropdown: dropdown

                width: root.width
                implicitHeight: dropdown.implicitHeight
                height: implicitHeight

                Image {
                    id: picture

                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    source: row.app.icon !== "" ? root.settings.appIconUrl(row.app.icon, "application-x-executable") : ""
                    sourceSize: Qt.size(56, 56)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    mipmap: true
                }

                SettingsRowIcon {
                    visible: picture.status !== Image.Ready
                    anchors.verticalCenter: parent.verticalCenter
                    settings: root.settings
                    icon: "apps"
                }

                SettingsDropdown {
                    id: dropdown

                    x: 40
                    width: parent.width - 40
                    settings: root.settings
                    title: row.app.name
                    description: row.app.open ? "Open now" : ""
                    options: root.choices
                    value: root.choiceFor(row.app.app)
                    onValueEdited: next => root.picked(row.app.app, next)
                }
            }
        }
    }

    Text {
        readonly property bool boxedByItself: true

        visible: root.shown.length === 0
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: search.text !== "" ? "No app with that name." : "No apps found."
        color: root.settings.popupColors.common.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
    }

    SettingsButton {
        visible: search.text === "" && (root.everything ? root.apps.length > root.few : root.apps.length > root.shown.length)
        settings: root.settings
        label: root.everything ? "Show fewer" : "Show all " + root.apps.length + " apps"
        icon: "apps"
        onClicked: root.everything = !root.everything
    }
}
