import QtQuick
import "../data/TimeDate.js" as TimeDate

// Finds a time zone by city, country region or name ("jakarta", "new york",
// "europe"). Each result has one button (Use, Add...). The list of zones is
// asked for when the field is first used.
Column {
    id: root

    required property var settings

    // A row title, so Settings search can scroll here.
    property string title: ""
    property string placeholder: "Search a city: Jakarta, Tokyo, New York…"

    // Every zone the system knows (TimeDate.parseZones), and the zones that
    // already have the button's effect (shown as done).
    property var zones: []
    property var done: []
    property string actionLabel: "Use"
    property string doneLabel: "In use"
    property bool busy: false
    property bool full: false

    signal focused()
    signal picked(string zone)

    readonly property var colors: settings.popupColors.common
    readonly property alias query: searchField.text
    readonly property var hits: TimeDate.searchZones(root.zones, searchField.text, 8)

    // For tests.
    readonly property alias searchField: searchField

    width: parent ? parent.width : 560
    spacing: 8
    // The same air above and below as the other rows of a card.
    topPadding: 8
    bottomPadding: 8

    Text {
        visible: root.title !== ""
        width: parent.width
        textFormat: Text.PlainText
        text: root.title
        color: root.colors.text
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: Font.Medium
    }

    SettingsSearchField {
        id: searchField

        width: parent.width
        settings: root.settings
        placeholder: root.placeholder

        onTextChanged: if (searchField.text !== "") root.focused()
        onActivated: {
            if (root.hits.length > 0 && root.done.indexOf(root.hits[0]) < 0 && !root.full)
                root.picked(root.hits[0])
        }
    }

    Repeater {
        model: root.hits

        Rectangle {
            id: hitRow

            required property string modelData

            readonly property bool isDone: root.done.indexOf(modelData) >= 0

            width: root.width
            height: 44
            radius: 10

            color: hitArea.containsMouse ? root.colors.hover : "transparent"

            MouseArea {
                id: hitArea
                anchors.fill: parent
                hoverEnabled: true
            }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: useButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: TimeDate.city(hitRow.modelData)
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(12)
                    font.weight: root.settings.normalFontWeight
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: [TimeDate.region(hitRow.modelData), hitRow.modelData].filter(t => t !== "").join(" · ")
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }
            }

            SettingsButton {
                id: useButton

                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: hitRow.isDone ? root.doneLabel : root.actionLabel
                icon: hitRow.isDone ? "check" : ""
                prominent: !hitRow.isDone
                enabled: !hitRow.isDone && !root.busy && !root.full

                onClicked: root.picked(hitRow.modelData)
            }
        }
    }

    SettingsHint {
        settings: root.settings
        visible: searchField.text.trim() !== "" && root.hits.length === 0
        text: root.zones.length === 0 ? "Reading the list of time zones…"
            : "No time zone matches “" + searchField.text + "”. Try a big city nearby, in English."
    }
}
