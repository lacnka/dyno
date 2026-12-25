import QtQuick
import "../layout"
import "../popup"

// A row that folds a group of settings away (like a GNOME expander row): an
// icon, a title, a short summary and an arrow. A click opens it and the
// settings slide out under the row; a click closes it again. With
// `maxContentHeight` set, long content scrolls inside it and dissolves at the
// edges instead of making the page very long.
//
// Search opens it by itself when a result lies inside (SettingsWindow).
Item {
    id: root

    required property var settings
    required property string title

    property string description: ""
    property string icon: ""

    property bool expanded: false

    // For a list in which one row at a time is open: the owner binds
    // `expanded` and changes what it is bound to when `toggled` says so.
    property bool ownerDecides: false

    signal toggled(bool open)

    function setExpanded(open) {
        if (!root.ownerDecides)
            root.expanded = open

        root.toggled(open)
    }

    // 0 = as tall as the content.
    property real maxContentHeight: 0

    default property alias content: contentColumn.data

    // Something small before the arrow, for example a colour swatch.
    property alias headerExtra: extraRow.data

    // Marks this item for the Settings window's search.
    readonly property bool isSettingsExpander: true

    readonly property var colors: settings.popupColors.common

    readonly property real naturalContentHeight: contentColumn.implicitHeight
    readonly property real shownContentHeight:
        root.maxContentHeight > 0
        ? Math.min(root.naturalContentHeight, root.maxContentHeight)
        : root.naturalContentHeight

    // 0 closed, 1 open.
    property real openness: root.expanded ? 1 : 0

    Behavior on openness {
        enabled: root.settings.motion.global.motionEnabled
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    // For tests.
    readonly property alias header: header
    readonly property alias contentFlick: contentFlick

    width: parent ? parent.width : 360
    implicitHeight: header.height + (root.shownContentHeight + 12) * root.openness
    height: implicitHeight

    clip: true

    Item {
        id: header

        // Dimmed while it cannot be opened, like the other Settings controls.
        opacity: root.enabled ? 1 : 0.45

        width: parent.width
        height: Math.max(48, headerText.implicitHeight + 16)

        SettingsRowIcon {
            id: iconTile

            settings: root.settings
            icon: root.icon

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        Column {
            id: headerText

            anchors.left: iconTile.visible ? iconTile.right : parent.left
            anchors.leftMargin: iconTile.visible ? 12 : 0
            anchors.right: extraRow.width > 0 ? extraRow.left : arrow.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            spacing: 4

            Text {
                width: parent.width

                textFormat: Text.PlainText
                text: root.title

                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium

                elide: Text.ElideRight
            }

            SettingsHint {
                settings: root.settings
                size: 10
                visible: root.description !== ""
                text: root.description
            }
        }

        Row {
            id: extraRow

            anchors.right: arrow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            spacing: 6
        }

        Rectangle {
            id: arrow

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            width: 28
            height: 28
            radius: 14

            color: headerArea.containsMouse ? root.colors.hover : "transparent"

            AdaptiveIcon {
                anchors.centerIn: parent

                width: 14
                height: 14

                settings: root.settings
                source: root.settings.settingsIconSource("chevron-down")
                tintColor: root.colors.secondaryText

                rotation: 180 * root.openness
            }
        }

        MouseArea {
            id: headerArea

            // Under what is in the header: a switch there takes its own clicks.
            z: -1
            anchors.fill: parent

            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: root.setExpanded(!root.expanded)
        }
    }

    Flickable {
        id: contentFlick

        y: header.height + 6
        width: parent.width
        height: root.shownContentHeight

        // Scrolls only when the content is taller than the room it has.
        interactive: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        contentWidth: width
        contentHeight: contentColumn.implicitHeight

        // Stays visible (only transparent and clipped away) while closed, so
        // the window's search still finds the settings inside; it opens the
        // expander before it scrolls there.
        opacity: root.openness
        enabled: root.expanded

        layer.enabled: contentEdgeMask.active
        layer.effect: contentEdgeMask.effect

        Column {
            id: contentColumn

            width: contentFlick.width
            spacing: 12
        }
    }

    ScrollEdgeMask {
        id: contentEdgeMask

        view: contentFlick

        fadeSize: 28
        strength: root.settings.inputPopupEdgeFadeStrength
    }
}
