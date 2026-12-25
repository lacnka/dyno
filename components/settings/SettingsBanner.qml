import QtQuick
import "../layout"

// A notice between cards: something is wrong (or worth knowing) and, when
// there is one, the button that fixes it. `tone` is "warning", "error" or
// "info". It draws its own box, so the page's boxed lists leave it alone.
Rectangle {
    id: root

    required property var settings

    property string heading: ""
    property string detail: ""
    property string tone: "warning"
    property string icon: "warning"
    // The fix: empty means no button.
    property string actionLabel: ""
    // A second, plain button ("Revert"); empty means none.
    property string secondaryLabel: ""
    property bool busy: false

    readonly property bool boxedByItself: true

    signal actionClicked()
    signal secondaryClicked()

    readonly property var colors: settings.popupColors.common
    readonly property color toneColor: root.tone === "error" ? root.colors.error
        : root.tone === "info" ? root.colors.accent
        : root.colors.warning

    width: parent ? parent.width : 400
    implicitHeight: content.implicitHeight + 24
    height: implicitHeight
    radius: 14

    color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.12)
    border.width: 1
    border.color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.45)

    Accessible.role: Accessible.AlertMessage
    Accessible.name: root.heading
    Accessible.description: root.detail

    AdaptiveIcon {
        id: bannerIcon

        x: 14
        y: 14
        width: 18
        height: 18

        settings: root.settings
        source: root.settings.settingsIconSource(root.icon)
        tintColor: root.toneColor
        tintEnabled: true
    }

    Column {
        id: content

        anchors.left: bannerIcon.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 12
        spacing: 6

        Text {
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: root.heading
            color: root.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(13)
            font.weight: Font.DemiBold
        }

        SettingsHint {
            settings: root.settings
            visible: root.detail !== ""
            text: root.detail
            lineHeight: 1.15
        }

        Item {
            width: parent.width
            height: buttons.visible ? buttons.height + 4 : 0
            visible: root.actionLabel !== "" || root.secondaryLabel !== ""

            Row {
                id: buttons

                y: 4
                spacing: 8
                visible: parent.visible

                SettingsButton {
                    visible: root.actionLabel !== ""
                    settings: root.settings
                    label: root.busy ? "Working…" : root.actionLabel
                    prominent: true
                    enabled: !root.busy

                    onClicked: root.actionClicked()
                }

                SettingsButton {
                    visible: root.secondaryLabel !== ""
                    settings: root.settings
                    label: root.secondaryLabel
                    enabled: !root.busy

                    onClicked: root.secondaryClicked()
                }
            }
        }
    }
}
