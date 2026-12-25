import QtQuick
import "../layout"
import "../theme"

// One line of the window menu (R71): an icon, what it does, a tick while it is
// so, or an arrow when it folds out.
Item {
    id: root

    required property var settings

    property string icon: ""
    property string iconSource: root.icon === "" ? "" : root.settings.settingsIconSource(root.icon)
    property string text: ""
    // A line under it.
    property string note: ""
    property bool checked: false
    property bool folds: false
    property bool open: false
    property bool danger: false
    // Reached with the arrow keys.
    property bool current: false

    signal clicked()
    signal pointed()

    height: root.note === "" ? 32 : words.height + 12 + below.height

    Accessible.role: Accessible.MenuItem
    Accessible.name: root.text
    Accessible.checkable: root.checked
    Accessible.checked: root.checked
    Accessible.onPressAction: root.clicked()

    readonly property color ink: root.danger ? root.settings.islandColors.common.error : root.settings.islandColors.common.text

    SmoothRectangle {
        anchors.fill: parent
        radius: 10
        smoothness: root.settings.cornerSmoothness
        color: area.pressed ? root.settings.islandColors.common.pressed : area.containsMouse || root.current ? root.settings.islandColors.common.hover : "transparent"
    }

    AdaptiveIcon {
        x: 10
        width: 15
        height: 15
        anchors.verticalCenter: parent.verticalCenter
        settings: root.settings
        source: root.iconSource
        tintColor: root.ink
        opacity: 0.85
    }

    Text {
        id: words

        x: root.iconSource === "" ? 12 : 34
        width: parent.width - x - 30
        y: root.note === "" ? (parent.height - height) / 2 : 5

        textFormat: Text.PlainText
        text: root.text
        elide: Text.ElideRight
        color: root.ink
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
    }

    Text {
        id: below

        x: words.x
        y: words.y + words.height + 1
        width: words.width
        visible: root.note !== ""

        textFormat: Text.PlainText
        text: root.note
        wrapMode: Text.WordWrap
        color: root.settings.islandColors.common.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(10)
    }

    AdaptiveIcon {
        x: parent.width - width - 10
        width: 13
        height: 13
        anchors.verticalCenter: parent.verticalCenter
        visible: root.folds || root.checked
        rotation: root.folds && root.open ? 180 : 0
        settings: root.settings
        source: root.settings.settingsIconSource(root.folds ? "chevron-down" : "check")
        tintColor: root.folds ? root.settings.islandColors.common.secondaryText : root.settings.islandColors.common.accent

        Behavior on rotation {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.pointed()
        onClicked: root.clicked()
    }
}
