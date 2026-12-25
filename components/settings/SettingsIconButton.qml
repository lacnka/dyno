import QtQuick
import "../layout"

// A small round button with only an icon (a Settings icon name). `label`
// says what it does: it is the button's accessible name and shows as a hint
// while the pointer rests on it.
Item {
    id: root

    required property var settings
    required property string icon
    required property string label

    property bool danger: false

    signal clicked()

    readonly property var colors: settings.popupColors.common
    // Typed, so its r/g/b can be read for the translucent hover.
    readonly property color errorColor: colors.error

    width: 30
    height: 30

    opacity: enabled ? 1 : 0.35

    activeFocusOnTab: enabled

    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Rectangle {
        anchors.fill: parent
        radius: width / 2

        color: area.pressed
            ? root.colors.pressed
            : area.containsMouse || root.activeFocus
              ? (root.danger ? Qt.rgba(root.errorColor.r, root.errorColor.g, root.errorColor.b, 0.16) : root.colors.hover)
              // A clear copy of the hover colour (R57): fading from
              // transparent black dipped darker on the way.
              : Qt.rgba(root.colors.hover.r, root.colors.hover.g, root.colors.hover.b, 0)

        border.width: root.activeFocus ? 1 : 0
        border.color: root.colors.accent

        Behavior on color {
            enabled: root.settings.motion.global.motionEnabled
            ColorAnimation { duration: 120 }
        }
    }

    AdaptiveIcon {
        anchors.centerIn: parent

        width: 15
        height: 15

        settings: root.settings
        source: root.settings.settingsIconSource(root.icon)
        // The text colour, a little softer: the secondary colour is too
        // faint for a thin icon on a light surface.
        tintColor: root.danger && (area.containsMouse || root.activeFocus)
            ? root.colors.error
            : root.colors.text
        opacity: root.danger && (area.containsMouse || root.activeFocus) ? 1 : 0.78
    }

    MouseArea {
        id: area

        anchors.fill: parent

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.clicked()
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked()
            event.accepted = true
        }
    }

    // The hint, after a short rest of the pointer.
    Rectangle {
        id: hint

        anchors.bottom: parent.top
        anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter

        width: hintText.implicitWidth + 14
        height: 22
        radius: 7
        z: 10

        color: root.colors.surfaceContainerHigh
        border.width: 1
        border.color: root.colors.outlineVariant

        opacity: hintTimer.shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 120 }
        }

        Text {
            id: hintText

            anchors.centerIn: parent

            textFormat: Text.PlainText
            text: root.label

            color: root.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }
    }

    Timer {
        id: hintTimer

        property bool shown: false

        interval: 600
        running: area.containsMouse
        onTriggered: shown = true
        onRunningChanged: if (!running) shown = false
    }
}
