import QtQuick
import "../layout"
import "../theme"
import "../popup"

// Pick one value from a list that would be too long to show in full: a row
// with the title on the left and a field with the current choice on the
// right. A click opens the list under the field (above it when there is no
// room); a long list scrolls and dissolves at its edges. Up and Down on the
// field change the value without opening it. In the open list Up/Down,
// Page Up/Down, Home/End and typing the first letters move the keyboard
// cursor (the list scrolls just enough to show it, at once), Enter picks and
// Escape closes. Hovering only highlights a row: it never moves the cursor or
// scrolls the list, and the wheel never leaks out of the list (it used to
// close the list at the top or bottom).
//
// options: [{ value, label, icon (optional: a Settings icon name such as
// "sun", or a full url), tint (optional bool: tint the icon with the text
// colour; Settings icons are tinted unless it is false) }]
Item {
    id: root

    required property var settings
    required property string title
    required property var options
    required property string value

    property string description: ""

    // Optional Settings icon name, shown in a tile before the title.
    property string icon: ""

    // Shown in the field while no option is chosen.
    property string placeholder: "Choose"

    property real maxListHeight: 300
    readonly property real rowHeight: 36

    signal valueEdited(string nextValue)

    readonly property int currentIndex: {
        for (let i = 0; i < root.options.length; ++i) {
            if (String(root.options[i].value) === String(root.value))
                return i
        }
        return -1
    }

    readonly property var currentOption: root.currentIndex >= 0 ? root.options[root.currentIndex] : null

    // The open list (created on the window's content item, so the scrolling
    // page cannot clip it), or null.
    property Item listItem: null
    readonly property bool open: root.listItem !== null

    // For tests.
    readonly property alias field: field

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 360
    // The air below the content (its tallest part is centred), for a row
    // that stacks the dropdown under something else.
    readonly property real bottomAir:
        (height - Math.max(field.height, textColumn.implicitHeight,
                           iconTile.visible ? iconTile.height : 0)) / 2

    implicitHeight: Math.max(48, textColumn.implicitHeight + 16)
    height: implicitHeight

    opacity: enabled ? 1 : 0.45

    // A Settings icon name or a full url, as a url.
    function iconUrl(option) {
        if (!option || !option.icon)
            return ""

        const icon = String(option.icon)

        return root.isIconName(icon) ? root.settings.settingsIconSource(icon) : icon
    }

    function isIconName(icon) {
        return icon.indexOf("/") < 0 && icon.indexOf(":") < 0
    }

    function iconTinted(option) {
        if (!option || !option.icon)
            return false

        return option.tint === undefined
            ? root.isIconName(String(option.icon))
            : option.tint === true
    }

    function pick(index) {
        if (index < 0 || index >= root.options.length)
            return

        const next = String(root.options[index].value)
        root.closeList()

        if (next !== String(root.value))
            root.valueEdited(next)
    }

    function openList() {
        if (root.open || !root.enabled)
            return

        const host = root.Window.contentItem
        if (!host)
            return

        root.listItem = listComponent.createObject(host)
    }

    function closeList() {
        if (!root.listItem)
            return

        root.listItem.destroy()
        root.listItem = null
        field.forceActiveFocus()
    }

    Component.onDestruction: {
        if (root.listItem)
            root.listItem.destroy()
    }

    // Close when the page goes away under the list.
    onVisibleChanged: if (!visible) root.closeList()

    SettingsRowIcon {
        id: iconTile

        settings: root.settings
        icon: root.icon

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
    }

    Column {
        id: textColumn

        anchors.left: iconTile.visible ? iconTile.right : parent.left
        anchors.leftMargin: iconTile.visible ? 12 : 0
        anchors.right: field.left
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

    // =================================
    // FIELD
    // =================================

    Rectangle {
        id: field

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        width: Math.min(240, Math.max(150, fieldLabel.implicitWidth + (fieldIcon.visible ? 26 : 0) + 52))
        height: 34
        radius: 10

        activeFocusOnTab: true

        color: fieldArea.containsMouse || root.open ? root.colors.hover : root.colors.surfaceContainerHigh

        border.width: root.open || field.activeFocus ? 1 : 0
        border.color: root.colors.accent

        AdaptiveIcon {
            id: fieldIcon

            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter

            width: 16
            height: 16

            visible: root.currentOption !== null && !!root.currentOption.icon

            settings: root.settings
            source: visible ? root.iconUrl(root.currentOption) : ""
            tintEnabled: visible && root.iconTinted(root.currentOption)
            tintColor: root.colors.text
        }

        Text {
            id: fieldLabel

            anchors.left: fieldIcon.visible ? fieldIcon.right : parent.left
            anchors.leftMargin: fieldIcon.visible ? 8 : 12
            anchors.right: chevron.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter

            textFormat: Text.PlainText
            text: root.currentOption ? root.currentOption.label : root.placeholder

            color: root.currentOption ? root.colors.text : root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: Font.Medium

            elide: Text.ElideRight
        }

        AdaptiveIcon {
            id: chevron

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter

            width: 14
            height: 14

            settings: root.settings
            source: root.settings.settingsIconSource("chevron-down")
            tintColor: root.colors.secondaryText

            rotation: root.open ? 180 : 0

            Behavior on rotation {
                enabled: root.settings.motion.global.motionEnabled
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
        }

        MouseArea {
            id: fieldArea

            anchors.fill: parent

            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: root.open ? root.closeList() : root.openList()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.openList()
                event.accepted = true
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                const step = event.key === Qt.Key_Down ? 1 : -1
                const next = Math.max(0, Math.min(root.options.length - 1, root.currentIndex + step))
                if (next !== root.currentIndex)
                    root.valueEdited(String(root.options[next].value))
                event.accepted = true
            }
        }
    }

    // =================================
    // LIST
    // =================================

    Component {
        id: listComponent

        Item {
            id: overlay

            anchors.fill: parent
            z: 10000

            // Where the field is in the window, read once when the list opens.
            readonly property point fieldTop: field.mapToItem(overlay.parent, 0, 0)

            readonly property real cardHeight: Math.min(root.maxListHeight, root.options.length * root.rowHeight + 12)

            readonly property bool above:
                overlay.fieldTop.y + field.height + 6 + overlay.cardHeight > overlay.height - 8
                && overlay.fieldTop.y - 6 - overlay.cardHeight > 8

            readonly property alias listView: list
            readonly property alias edgeMask: listEdgeMask

            // A click or a scroll outside the list closes it.
            MouseArea {
                anchors.fill: parent

                onPressed: root.closeList()
                onWheel: wheel => {
                    wheel.accepted = true
                    root.closeList()
                }
            }

            GlobalShadow {
                anchors.fill: card
                z: -1
                shadowSettings: root.settings.shadowSettings
                cornerRadius: card.radius
            }

            Rectangle {
                id: card

                x: Math.max(8, Math.min(overlay.width - width - 8,
                                        overlay.fieldTop.x + field.width - width))
                y: overlay.above
                    ? overlay.fieldTop.y - 6 - height
                    : overlay.fieldTop.y + field.height + 6

                width: Math.max(field.width, 200)
                height: overlay.cardHeight
                radius: 14

                color: root.colors.surface
                border.width: 1
                border.color: root.colors.outlineVariant
                antialiasing: true

                // Wheel and clicks on the card stay in the card: at the top or
                // bottom of the list the wheel used to fall through to the
                // close-on-outside layer and close the list.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onWheel: wheel => wheel.accepted = true
                }

                opacity: 0
                scale: 0.97
                transformOrigin: overlay.above ? Item.Bottom : Item.Top

                Component.onCompleted: {
                    opacity = 1
                    scale = 1
                }

                Behavior on opacity {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                }

                Behavior on scale {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }

                ListView {
                    id: list

                    anchors.fill: parent
                    anchors.margins: 6

                    clip: true
                    focus: true
                    boundsBehavior: Flickable.StopAtBounds

                    // The keyboard cursor is our own: ListView's currentIndex
                    // scrolls the view by itself (slowly) whenever it changes.
                    keyNavigationEnabled: false
                    highlightFollowsCurrentItem: false
                    currentIndex: -1

                    property int cursor: Math.max(0, root.currentIndex)

                    // True after a key press, false once the mouse moves: only
                    // then does the cursor row show as highlighted.
                    property bool keyboardActive: false

                    // Letters typed in a row ("ge" -> Gentoo), reset after a pause.
                    property string typed: ""

                    // Where the pointer last really moved to, in window coordinates.
                    property point pointerAt: Qt.point(-1, -1)

                    // The list dissolves at the edge it can scroll towards.
                    layer.enabled: listEdgeMask.active
                    layer.effect: listEdgeMask.effect

                    model: root.options

                    Component.onCompleted: {
                        Qt.callLater(() => list.positionViewAtIndex(list.cursor, ListView.Center))
                        forceActiveFocus()
                    }

                    function moveCursor(index) {
                        const next = Math.max(0, Math.min(root.options.length - 1, index))
                        list.cursor = next
                        list.keyboardActive = true
                        list.positionViewAtIndex(next, ListView.Contain)
                    }

                    function rowsPerPage() {
                        return Math.max(1, Math.floor(list.height / root.rowHeight) - 1)
                    }

                    // Next option (after the cursor, wrapping) whose label starts
                    // with the typed letters; -1 if none.
                    function findTyped(text) {
                        const want = text.toLowerCase()
                        const n = root.options.length
                        const start = want.length > 1 ? list.cursor : list.cursor + 1

                        for (let k = 0; k < n; ++k) {
                            const i = (start + k) % n
                            if (String(root.options[i].label).toLowerCase().indexOf(want) === 0)
                                return i
                        }

                        return -1
                    }

                    Timer {
                        id: typedReset
                        interval: 800
                        onTriggered: list.typed = ""
                    }

                    // Escape closes the list, not the Settings window.
                    Keys.onShortcutOverride: event => {
                        event.accepted = event.key === Qt.Key_Escape
                    }

                    Keys.onPressed: event => {
                        const key = event.key

                        if (key === Qt.Key_Escape) {
                            root.closeList()
                        } else if (key === Qt.Key_Return || key === Qt.Key_Enter
                                   || (key === Qt.Key_Space && list.typed === "")) {
                            root.pick(list.cursor)
                        } else if (key === Qt.Key_Down) {
                            list.moveCursor(list.cursor + 1)
                        } else if (key === Qt.Key_Up) {
                            list.moveCursor(list.cursor - 1)
                        } else if (key === Qt.Key_PageDown) {
                            list.moveCursor(list.cursor + list.rowsPerPage())
                        } else if (key === Qt.Key_PageUp) {
                            list.moveCursor(list.cursor - list.rowsPerPage())
                        } else if (key === Qt.Key_Home) {
                            list.moveCursor(0)
                        } else if (key === Qt.Key_End) {
                            list.moveCursor(root.options.length - 1)
                        } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
                            root.closeList()
                        } else if (event.text.length === 1 && event.text.trim() !== ""
                                   && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                            list.typed += event.text
                            typedReset.restart()

                            const found = list.findTyped(list.typed)
                            if (found >= 0)
                                list.moveCursor(found)
                        } else {
                            return
                        }

                        event.accepted = true
                    }

                    delegate: Rectangle {
                        id: row

                        required property var modelData
                        required property int index

                        readonly property bool selected: row.index === root.currentIndex
                        readonly property bool highlighted:
                            list.keyboardActive ? row.index === list.cursor : rowArea.containsMouse

                        width: list.width
                        height: root.rowHeight
                        // Concentric with the list card (list inset 6).
                        radius: root.settings.rowRadius(card.radius, list.anchors.margins)

                        color: row.selected
                            ? root.colors.accentContainer
                            : row.highlighted
                              ? root.colors.hover
                              : "transparent"

                        // The keyboard cursor on the chosen row still shows.
                        border.width: row.selected && row.highlighted && list.keyboardActive ? 1 : 0
                        border.color: root.colors.accent

                        AdaptiveIcon {
                            id: rowIcon

                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter

                            width: 18
                            height: 18

                            visible: !!row.modelData.icon

                            settings: root.settings
                            source: visible ? root.iconUrl(row.modelData) : ""
                            tintEnabled: root.iconTinted(row.modelData)
                            tintColor: row.selected ? root.colors.textOnAccentContainer : root.colors.text
                        }

                        Text {
                            anchors.left: rowIcon.visible ? rowIcon.right : parent.left
                            anchors.leftMargin: rowIcon.visible ? 10 : 12
                            anchors.right: checkMark.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            textFormat: Text.PlainText
                            text: row.modelData.label

                            color: row.selected ? root.colors.textOnAccentContainer : root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(11)
                            font.weight: row.selected ? Font.DemiBold : Font.Normal

                            elide: Text.ElideRight
                        }

                        AdaptiveIcon {
                            id: checkMark

                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter

                            width: 14
                            height: 14

                            visible: row.selected

                            settings: root.settings
                            source: root.settings.settingsIconSource("check")
                            tintColor: root.colors.textOnAccentContainer
                        }

                        MouseArea {
                            id: rowArea

                            anchors.fill: parent

                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            // A real mouse move hands the highlight back to the
                            // pointer (and the cursor follows it for Enter), without
                            // scrolling the list.
                            // Rows sliding under a resting pointer (after a key
                            // or the wheel scrolled the list) also report a
                            // move; only a change of the pointer's own place counts.
                            onPositionChanged: mouse => {
                                const at = rowArea.mapToItem(null, mouse.x, mouse.y)
                                if (Math.abs(at.x - list.pointerAt.x) < 0.5 && Math.abs(at.y - list.pointerAt.y) < 0.5)
                                    return

                                list.pointerAt = at
                                list.keyboardActive = false
                                list.cursor = row.index
                            }
                            onClicked: root.pick(row.index)
                        }
                    }
                }

                ScrollEdgeMask {
                    id: listEdgeMask

                    view: list

                    fadeSize: 28
                    strength: root.settings.inputPopupEdgeFadeStrength
                }
            }
        }
    }
}
