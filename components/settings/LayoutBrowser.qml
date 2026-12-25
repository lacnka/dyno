import QtQuick
import "../data/XkbRegistry.js" as XkbRegistry

// Finds a keyboard layout among every layout and variant the system knows
// (the XKB rules file): type a language, a country or a name ("arabic",
// "dvorak", "german no dead keys"). Each result can be shown in the
// keyboard picture first, then added.
Column {
    id: root

    required property var settings

    // XkbRegistry.entries(...) of the system's layouts.
    property var entries: []
    // The layouts already in the list (specs).
    property var configured: []
    // The result shown in the picture now.
    property string previewSpec: ""
    property bool busy: false

    signal previewRequested(string spec, string label)
    signal addRequested(string spec)

    readonly property var colors: settings.popupColors.common
    readonly property alias query: searchField.text

    property int limit: 8
    readonly property var allHits: XkbRegistry.search(root.entries, searchField.text, 400)
    readonly property var hits: root.allHits.slice(0, root.limit)

    // For tests.
    readonly property alias searchField: searchField

    width: parent ? parent.width : 560
    spacing: 8
    // The same air above and below as the other rows of a card.
    topPadding: 8
    bottomPadding: 8

    onQueryChanged: root.limit = 8

    SettingsSearchField {
        id: searchField

        width: parent.width
        settings: root.settings
        placeholder: "Search layouts: arabic, dvorak, german no dead keys…"

        onActivated: {
            if (root.hits.length > 0)
                root.previewRequested(root.hits[0].spec, root.hits[0].label)
        }
    }

    Repeater {
        model: root.hits

        Rectangle {
            id: hitRow

            required property var modelData

            readonly property bool added: root.configured.indexOf(modelData.spec) >= 0
            readonly property bool previewing: root.previewSpec === modelData.spec

            width: root.width
            height: 44
            radius: 10

            color: hitRow.previewing ? root.colors.accentContainer
                : hitArea.containsMouse ? root.colors.hover : "transparent"

            // No fade (R57): a list swept by the pointer left a trail of
            // half-lit rows; the highlight follows the pointer at once.

            MouseArea {
                id: hitArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: root.previewRequested(hitRow.modelData.spec, hitRow.modelData.label)
            }

            Rectangle {
                id: codeBadge

                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 24
                radius: 7
                color: root.colors.surfaceContainerHigh

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: hitRow.modelData.layout.slice(0, 3).toUpperCase()
                    color: root.colors.accent
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: Font.DemiBold
                }
            }

            Column {
                anchors.left: codeBadge.right
                anchors.leftMargin: 10
                anchors.right: addButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: hitRow.modelData.label
                    color: hitRow.previewing ? root.colors.textOnAccentContainer : root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(12)
                    font.weight: root.settings.normalFontWeight
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: [hitRow.modelData.languages.join(", "), hitRow.modelData.spec,
                           hitRow.modelData.variant === "" ? "" : "variant"].filter(t => t !== "").join(" · ")
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }
            }

            SettingsButton {
                id: addButton

                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: hitRow.added ? "Added" : "Add"
                icon: hitRow.added ? "check" : ""
                prominent: !hitRow.added
                enabled: !hitRow.added && !root.busy

                onClicked: root.addRequested(hitRow.modelData.spec)
            }
        }
    }

    SettingsHint {
        settings: root.settings
        visible: root.hits.length === 0
        text: "No layout matches “" + searchField.text + "”. Try the language in English (for example “Japanese”) or a country."
    }

    SettingsPill {
        visible: root.allHits.length > root.hits.length
        settings: root.settings
        label: "Show more (" + (root.allHits.length - root.hits.length) + " more)"
        icon: "chevron-down"

        onClicked: root.limit += 12
    }
}
