import QtQuick
import "../layout"
import "SettingsCatalog.js" as Catalog

// Left where an option used to be: "Reduced motion has moved to
// Accessibility". A click opens the option in its new place, so nobody has
// to search for it (R53, one home per option). Search finds the option in
// its new home only.
Item {
    id: root

    required property var settings

    // What moved (shown, not searched: `name`, not `title`).
    required property string name
    // Where it lives now: a page id and, for a page with tabs, the tab, and
    // the title of the item there (empty: the page's top).
    required property string page
    property string tab: ""
    property string target: ""
    // "is set in" for a pointer to a related option that did not move.
    property string verb: "has moved to"

    readonly property var pageInfo: Catalog.page(root.page)
    readonly property string pageLabel: root.pageInfo ? root.pageInfo.label : root.page

    width: parent ? parent.width : 400
    implicitHeight: 44
    height: implicitHeight

    readonly property var colors: root.settings.popupColors.common

    // Draws its own outlined box between the cards, not a row inside one.
    readonly property bool boxedByItself: true

    // The Settings window gives its page loader a goTo(page, title, tab).
    function open() {
        for (let p = root.parent; p; p = p.parent) {
            if (typeof p.goTo === "function") {
                p.goTo(root.page, root.target, root.tab)
                return
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: hover.hovered ? root.colors.accentContainer : "transparent"
        border.width: 1
        border.color: Qt.rgba(root.colors.secondaryText.r, root.colors.secondaryText.g, root.colors.secondaryText.b, 0.25)
    }

    AdaptiveIcon {
        id: icon

        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16

        settings: root.settings
        source: root.settings.settingsIconSource(root.pageInfo ? root.pageInfo.icon : "arrow-right")
        tintColor: root.colors.secondaryText
    }

    Text {
        anchors.left: icon.right
        anchors.leftMargin: 10
        anchors.right: arrow.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: root.name + " " + root.verb + " " + root.pageLabel
        color: root.colors.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: root.settings.normalFontWeight
    }

    AdaptiveIcon {
        id: arrow

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14

        settings: root.settings
        source: root.settings.settingsIconSource("arrow-right")
        tintColor: root.colors.accent
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.open()
    }
}
