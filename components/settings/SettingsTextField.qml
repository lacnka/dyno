import QtQuick
import "../layout"

// Single-line text preference. The value is committed on Enter or when the
// field loses focus (not per keystroke), so dependent services refresh once.
// A page that checks what was typed sets `problem`; it is shown in red under
// the field and the typed text stays so the user can correct it.
Item {
    id: root

    required property var settings
    required property string title
    required property string value

    property string description: ""
    property string placeholder: ""
    property int maximumLength: 64
    property string problem: ""

    // Optional Settings icon name, shown small before the title.
    property string icon: ""

    // A draft field (a name for something the page creates) stores nothing
    // by itself: the page reads `typedText`, acts on Enter (`accepted`) or
    // its own button, then calls clear().
    property bool draft: false
    readonly property alias typedText: input.text

    // The cursor is in it.
    readonly property alias editing: input.activeFocus

    signal valueEdited(string nextValue)
    // Each letter: for a page whose button waits for a usable text. (Without it
    // the button came alive only after a click elsewhere; R75.)
    signal textTyped(string text)
    signal accepted()

    function clear() {
        input.text = root.value
    }

    // Dimmed while it takes no typing, like the other Settings controls (R67: it looked usable).
    opacity: enabled ? 1 : 0.45

    // The same 8 px of air above and below as every other settings row.
    readonly property real inset: 8

    width: parent ? parent.width : 360
    height:
        2 * inset
        + 28
        + (descriptionText.visible ? descriptionText.implicitHeight + 4 : 0)
        + 38
        + (problemText.visible ? problemText.implicitHeight + 6 : 0)

    AdaptiveIcon {
        id: titleIcon

        anchors.verticalCenter: titleText.verticalCenter

        width: 15
        height: 15
        visible: root.icon !== ""

        settings: root.settings
        source: visible ? root.settings.settingsIconSource(root.icon) : ""
        tintColor: root.settings.popupColors.common.accent
    }

    Text {
        textFormat: Text.PlainText
        id: titleText

        y: root.inset

        x: titleIcon.visible ? titleIcon.width + 8 : 0

        width: root.width - x

        text: root.title
        elide: Text.ElideRight

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(12)
        font.weight: Font.Medium
    }

    SettingsHint {
        settings: root.settings
        size: 10
        id: descriptionText
        anchors.top: titleText.bottom
        anchors.topMargin: 4
        visible: root.description.length > 0
        text: root.description
    }

    SettingsHint {
        settings: root.settings
        size: 10
        id: problemText
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.inset
        visible: root.problem !== ""
        text: root.problem
        color: root.settings.popupColors.common.error
    }

    Rectangle {
        anchors.bottom: problemText.visible ? problemText.top : parent.bottom
        anchors.bottomMargin: problemText.visible ? 6 : root.inset

        width: parent.width
        height: 34

        radius: 10

        color: root.settings.popupColors.common.surfaceContainerHigh

        border.width: input.activeFocus || root.problem !== "" ? 1 : 0
        border.color:
            root.problem !== ""
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accentContainer

        TextInput {
            id: input

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12

            verticalAlignment: TextInput.AlignVCenter

            text: root.value
            maximumLength: root.maximumLength
            clip: true
            selectByMouse: true

            color: root.settings.popupColors.common.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)

            function commit() {
                if (root.draft)
                    return

                const next = text.trim()

                // Also sent when the text did not change but a problem is
                // shown, so the page can clear it.
                if (next !== root.value || root.problem !== "")
                    root.valueEdited(next)

                // Show what was stored (trimmed, or tidied by the page),
                // unless the page refused the text.
                if (root.problem === "" && text !== root.value)
                    text = root.value
            }

            onTextEdited: root.textTyped(text)
            onEditingFinished: commit()
            onAccepted: root.accepted()

            // Typing breaks the declarative binding; re-sync when the
            // stored value changes from elsewhere (reset, import).
            Connections {
                target: root

                function onValueChanged() {
                    if (input.text !== root.value)
                        input.text = root.value
                }
            }

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0 && !input.activeFocus

                text: root.placeholder

                color: root.settings.popupColors.common.secondaryText
                font: input.font
            }
        }
    }
}
