import QtQuick

// A small picture to click with a name and a few words under it: one look out
// of several (StyleTile, GlassLookTile). What is put into it is drawn on the
// picture, which is `pictureWidth` wide and `pictureHeight` high.
Rectangle {
    id: root

    required property var settings
    required property string name
    property string words: ""
    property bool selected: false

    // Room beside the name for a mark.
    property real nameInset: 0

    default property alias pictureData: picture.data
    readonly property alias pictureItem: picture

    readonly property bool hovered: area.containsMouse || root.activeFocus
    readonly property var colors: root.settings.popupColors.common

    signal picked()

    height: 144
    radius: 12
    color: root.hovered ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover) : root.colors.surfaceContainerHigh
    border.width: root.selected || root.activeFocus ? 2 : 0
    border.color: root.colors.accent

    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: root.name
    Accessible.description: root.words
    Accessible.checked: root.selected

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.picked()
            event.accepted = true
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }

    Item {
        id: picture

        x: 8
        y: 8
        width: parent.width - 16
        height: 78
    }

    Text {
        x: 10
        y: 91
        width: parent.width - 20 - root.nameInset
        textFormat: Text.PlainText
        text: root.name
        elide: Text.ElideRight
        color: root.colors.text
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        x: 10
        y: 107
        width: parent.width - 20
        textFormat: Text.PlainText
        text: root.words
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideRight
        lineHeight: 0.9
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(8)
    }
}
