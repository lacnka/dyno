import QtQuick
import "../data/TypingTest.js" as TypingTest

// Settings > Keyboard > Test & practice: press keys to see them light up.
//   * a held key is filled with the accent colour;
//   * a key pressed once keeps a thin accent outline ("tested");
//   * the last key's name, Qt key code and held modifiers are written below.
// Click the picture first so it has the keyboard. No timer runs: everything
// changes only on a key press or release.
Column {
    id: root

    required property var settings

    // Draws its own boxes; search skips it.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 10

    property var held: ({})
    property var tested: ({})
    property int testedCount: 0
    property string lastName: ""
    property int lastCode: -1
    property string lastMods: ""

    readonly property int keyCount: TypingTest.testerKeyCount()

    function press(key, text, modifiers, autoRepeat) {
        const id = TypingTest.keyId(key)

        root.lastName = TypingTest.keyName(key, text)
        root.lastCode = Number(key)

        const mods = []
        if (modifiers & Qt.ControlModifier) mods.push("Ctrl")
        if (modifiers & Qt.ShiftModifier) mods.push("Shift")
        if (modifiers & Qt.AltModifier) mods.push("Alt")
        if (modifiers & Qt.MetaModifier) mods.push("Super")
        root.lastMods = mods.join(" + ")

        if (id === "" || autoRepeat)
            return

        const held = Object.assign({}, root.held)
        held[id] = true
        root.held = held

        if (root.tested[id] !== true) {
            const tested = Object.assign({}, root.tested)
            tested[id] = true
            root.tested = tested
            root.testedCount = Object.keys(tested).length
        }
    }

    function release(key, autoRepeat) {
        const id = TypingTest.keyId(key)

        if (id === "" || autoRepeat || root.held[id] !== true)
            return

        const held = Object.assign({}, root.held)
        delete held[id]
        root.held = held
    }

    function reset() {
        root.held = ({})
        root.tested = ({})
        root.testedCount = 0
        root.lastName = ""
        root.lastCode = -1
        root.lastMods = ""
    }

    Rectangle {
        id: pad

        objectName: "keyTesterPad"

        width: parent.width
        height: keys.height + 28
        radius: 18

        color: root.colors.surfaceContainer
        border.width: 1
        border.color: pad.activeFocus ? root.colors.accent : root.colors.outlineVariant

        activeFocusOnTab: true

        // Escape is a key to test here, not the way out of Settings (R75).
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape

        Keys.onPressed: event => {
            root.press(event.key, event.text, event.modifiers, event.isAutoRepeat)
            // Shift+Tab is the way out for someone without a pointer.
            event.accepted = event.key !== Qt.Key_Backtab
        }
        Keys.onReleased: event => {
            root.release(event.key, event.isAutoRepeat)
            event.accepted = true
        }

        // Keys still held when the focus leaves would stay lit.
        onActiveFocusChanged: if (!activeFocus) root.held = ({})

        TapHandler {
            onTapped: pad.forceActiveFocus()
        }

        Column {
            id: keys

            x: 14
            y: 14
            width: parent.width - 28
            spacing: 5

            Repeater {
                model: TypingTest.TESTER_ROWS

                delegate: Row {
                    id: keyRow

                    required property var modelData

                    readonly property real units: keyRow.modelData.reduce((sum, k) => sum + k[2], 0)
                    readonly property real unit: (keys.width - (keyRow.modelData.length - 1) * 5) / keyRow.units

                    spacing: 5

                    Repeater {
                        model: keyRow.modelData

                        delegate: Rectangle {
                            id: cap

                            required property var modelData

                            readonly property bool down: root.held[cap.modelData[0]] === true
                            readonly property bool done: root.tested[cap.modelData[0]] === true

                            width: keyRow.unit * cap.modelData[2]
                            height: 30
                            // Concentric with the pad (keys sit 14 px in); every cap matches.
                            radius: root.settings.rowRadius(pad.radius, keys.x)

                            color: cap.down ? root.colors.accent
                                : cap.done ? root.colors.accentContainer
                                : root.colors.surfaceContainerHigh
                            border.width: cap.done && !cap.down ? 1 : 0
                            border.color: root.colors.accent

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 4
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: cap.modelData[1]

                                color: cap.down ? root.colors.textOnAccent
                                    : cap.done ? root.colors.textOnAccentContainer
                                    : root.colors.text

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(10)
                                font.weight: root.settings.mediumFontWeight
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: !pad.activeFocus

            anchors.centerIn: parent
            width: hint.implicitWidth + 32
            height: hint.implicitHeight + 16
            radius: height / 2

            color: root.colors.accent

            Text {
                id: hint

                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: "Click here, then press keys"

                color: root.colors.textOnAccent

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(13)
                font.weight: root.settings.mediumFontWeight
            }
        }
    }

    Row {
        width: parent.width
        spacing: 12

        Text {
            objectName: "keyTesterLast"

            width: parent.width - testedLabel.width - 12
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.lastCode < 0 ? "No key pressed yet."
                : "Last key: " + root.lastName + (root.lastMods !== "" ? " with " + root.lastMods : "")
                  + "  ·  code " + root.lastCode

            color: root.colors.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            id: testedLabel

            textFormat: Text.PlainText
            text: root.testedCount + " of " + root.keyCount + " keys tested"

            color: root.colors.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
            font.features: { "tnum": 1 }
        }
    }
}
