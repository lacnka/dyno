import QtQuick

import "../theme/ColorMath.js" as ColorMath
import "../layout/TabLines.js" as TabLines

// The tabs of a Settings page, as one rounded segmented row centred under the
// page title. Tabs that do not fit one line stand on two or more lines of
// about the same length, so every tab can be seen (R70).
Item {
    id: root

    required property var settings

    // [{ id, label }]
    property var tabs: []
    property string current: ""

    signal picked(string id)

    // Drawn from the bar's own colour: the shared hover colour is almost the
    // same as this bar in many themes, so it did not show.
    // Same result as ColorMath.hoverOn(), for any colour value.
    readonly property color inkColor: root.settings.popupColors.common.text
    readonly property color hoverColor: Qt.tint(
        root.settings.popupColors.common.surfaceContainerHigh,
        Qt.rgba(root.inkColor.r, root.inkColor.g, root.inkColor.b, ColorMath.HOVER_TINT))

    readonly property int lineHeight: 26
    readonly property int gap: 2

    // The tab is being changed with the arrows: the ring goes along.
    property bool byKeys: false

    // How wide the words of each tab are; read again when the tabs or the font
    // change.
    property var words: []

    // Beside them, left and right together.
    readonly property real padding: TabLines.padding(root.words, root.gap, root.room, 28, 16)
    readonly property var widths: root.words.map(w => w + root.padding)

    function measure() {
        const found = []
        for (let i = 0; i < tabItems.count; ++i) {
            const item = tabItems.itemAt(i)
            found.push(item ? item.wordsWidth : 0)
        }
        root.words = found
    }

    readonly property real room: Math.max(0, root.width - 8)
    readonly property int lines: Math.max(1, TabLines.lines(root.widths, root.gap, root.room).length)

    implicitHeight: root.lines * root.lineHeight + (root.lines - 1) * root.gap + 8

    Rectangle {
        id: track

        anchors.horizontalCenter: parent.horizontalCenter
        height: root.implicitHeight
        width: flow.width + 8

        radius: (root.lineHeight + 8) / 2
        color: root.settings.popupColors.common.surfaceContainerHigh

        Flow {
            id: flow

            x: 4
            y: 4
            width: TabLines.balanced(root.widths, root.gap, root.room)
            spacing: root.gap

            Repeater {
                id: tabItems

                model: root.tabs

                Rectangle {
                    id: tab

                    required property var modelData
                    required property int index

                    readonly property bool selected: modelData.id === root.current
                    // Read by the Settings tests and search.
                    readonly property string label: modelData.label

                    // As wide as the bold words of the open tab need, so that
                    // opening a tab never moves the others.
                    readonly property real wordsWidth: Math.ceil(boldName.advanceWidth)
                    onWordsWidthChanged: Qt.callLater(root.measure)

                    implicitWidth: tab.wordsWidth + root.padding
                    width: implicitWidth
                    height: root.lineHeight
                    radius: height / 2

                    color: tab.selected
                        ? root.settings.popupColors.common.accentContainer
                        // Fades from a clear copy of the hover colour, not from
                        // transparent black (that dipped darker on the way).
                        : tabHover.hovered ? root.hoverColor
                        : Qt.rgba(root.hoverColor.r, root.hoverColor.g, root.hoverColor.b, 0)

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }

                    Text {
                        id: name

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: tab.modelData.label

                        color: tab.selected
                            ? root.settings.popupColors.common.textOnAccentContainer
                            : root.settings.popupColors.common.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: tab.selected ? Font.DemiBold : Font.Normal
                    }

                    TextMetrics {
                        id: boldName

                        text: tab.modelData.label
                        font.family: name.font.family
                        font.pixelSize: name.font.pixelSize
                        font.weight: Font.DemiBold
                    }

                    // The open tab is the one stop of the bar; the arrows go on from it.
                    KeyFocus {
                        id: tabKeys

                        settings: root.settings
                        role: Accessible.PageTab
                        words: tab.label
                        gap: 2
                        activeFocusOnTab: tab.selected
                        onStepped: by => {
                            const next = root.tabs[(tab.index + by + root.tabs.length) % root.tabs.length]

                            root.byKeys = true
                            root.picked(next.id)
                            root.byKeys = false
                        }

                        readonly property bool open: tab.selected
                        onOpenChanged: if (tabKeys.open && root.byKeys) Qt.callLater(tabKeys.forceActiveFocus)
                    }

                    HoverHandler {
                        id: tabHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked(tab.modelData.id)
                    }
                }
            }
        }
    }

    onTabsChanged: root.measure()
    Component.onCompleted: root.measure()
}
