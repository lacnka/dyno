import QtQuick
import "../data/Keybindings.js" as Keybindings

// The field of one shortcut: click it and press the keys, or type e.g.
// SUPER+SHIFT+space and press Enter. Shortcuts for windows also take a mouse
// button or the wheel.
//
// It always shows the stored shortcut (a Binding, restored whenever the field
// is not being edited). It used to be set by assignment after a capture, which
// silently removed the binding: Clear, Clear all and Use suggested then left
// stale text in the fields.
Rectangle {
    id: root

    required property var settings
    required property var keybindingsManager

    // One of Keybindings.js, or of WindowShortcuts.js.
    required property var action

    readonly property string current: root.keybindingsManager.bindings[root.action.id] || ""

    // A shortcut for a window can use a mouse button or the wheel.
    readonly property bool takesMouse: root.action.window === true && root.action.numbers !== true

    // Set apart from the card it stands on.
    property color fill: root.settings.popupColors.common.surfaceContainer

    readonly property alias input: input

    function take(spec) {
        input.edited = false
        root.keybindingsManager.setBinding(root.action.id, spec)
        input.focus = false
    }

    width: 190
    height: 30
    radius: height / 2

    color: root.fill

    border.width: input.activeFocus ? 2 : 1
    border.color:
        input.activeFocus
        ? root.settings.popupColors.common.accent
        : root.settings.popupColors.common.outlineVariant

    TextInput {
        id: input

        // Padding and not margins: a click on the round ends counts too.
        anchors.fill: parent
        leftPadding: 12
        rightPadding: 12

        verticalAlignment: TextInput.AlignVCenter

        // Set by the Binding below, never by assignment.
        property bool edited: false

        maximumLength: 40
        selectByMouse: true
        clip: true

        color: shownKey.visible ? "transparent" : root.settings.popupColors.common.text
        selectionColor: root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight

        // The field shows the stored shortcut unless the user is
        // typing in it (a focused field that was not typed in still
        // follows Clear, Clear all and Use suggested).
        Binding {
            target: input
            property: "text"
            value: root.current
            when: !input.edited
        }

        onTextEdited: input.edited = true

        // Listening pauses Hyprland's shortcuts (see
        // KeybindingsManager.beginCapture).
        onActiveFocusChanged: {
            if (input.activeFocus)
                root.keybindingsManager.beginCapture(root.action.id)
            else if (root.keybindingsManager.captureId === root.action.id)
                root.keybindingsManager.endCapture()
        }

        Component.onDestruction: {
            if (root.keybindingsManager.captureId === root.action.id)
                root.keybindingsManager.endCapture()
        }

        // Escape in Hyprland, the watchdog or a reload ended it.
        Connections {
            target: root.keybindingsManager

            function onCaptureEnded() {
                if (!input.activeFocus)
                    return

                input.edited = false
                input.focus = false
            }
        }

        // A modifier combination is captured as pressed. One
        // combination ends the capture; the field then shows what
        // was stored (or the old shortcut when it was refused, with
        // the reason in the status line).
        Keys.onPressed: event => {
            const spec = Keybindings.specFromQtKey(event.key, event.modifiers, event.nativeScanCode)

            // Only a combination with SUPER, CTRL or ALT, Print or
            // a media key is a capture. Everything else is typing
            // (a "+" arrives as Shift+"=", a capital letter as
            // Shift+letter).
            if (spec === "" || !Keybindings.usable(spec))
                return

            event.accepted = true
            root.take(spec)
        }

        // Escape cancels editing this field; it must not reach the
        // window-wide Escape shortcut that closes Settings.
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape)
                event.accepted = true
        }

        Keys.onEscapePressed: {
            input.edited = false
            input.focus = false
        }

        // Typed text is committed with Enter or on focus loss, and
        // only when it was really typed (a capture is not a typing).
        onEditingFinished: {
            if (!input.edited)
                return

            root.take(input.text)
        }

        // "XF86AudioMute" by its name, while nobody types.
        Text {
            id: shownKey

            anchors.fill: parent
            anchors.leftMargin: input.leftPadding
            anchors.rightMargin: input.rightPadding

            visible: !input.activeFocus && !input.edited && text !== input.text

            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            elide: Text.ElideRight

            text: Keybindings.shownSpec(root.current)
            color: root.settings.popupColors.common.text
            font: input.font
        }

        Text {
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.leftMargin: input.leftPadding
            anchors.rightMargin: input.rightPadding

            visible: input.text.length === 0 && !input.activeFocus

            verticalAlignment: Text.AlignVCenter

            text: "Not set"

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.leftMargin: input.leftPadding
            anchors.rightMargin: input.rightPadding

            visible: input.text.length === 0 && input.activeFocus

            verticalAlignment: Text.AlignVCenter

            text: root.action.mouse ? "Press a mouse button…" : root.action.numbers ? "Press any number…" : "Press keys…"

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }
    }

    // A mouse button or the wheel with SUPER, CTRL or ALT held, while the
    // field listens. Without them the press goes on to the text below.
    MouseArea {
        anchors.fill: parent

        enabled: root.takesMouse && input.activeFocus
        visible: enabled
        cursorShape: Qt.IBeamCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton

        function heard(spec) {
            if (spec === "" || !Keybindings.hasCommandModifier(spec))
                return false

            root.take(spec)
            return true
        }

        onPressed: mouse => mouse.accepted = heard(Keybindings.specFromQtButton(mouse.button, mouse.modifiers))
        onWheel: wheel => wheel.accepted = heard(Keybindings.specFromQtWheel(wheel.angleDelta.y, wheel.modifiers))
    }
}
