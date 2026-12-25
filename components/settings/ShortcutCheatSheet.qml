import QtQuick
import "../data/Keybindings.js" as Keybindings

// Settings > Keyboard > Shortcuts: every shortcut on one sheet.
//   * DynoShell's own shortcuts (accent) and the ones in your Hyprland config
//     (grey), each row also says where it comes from;
//   * hold Super, Shift, Ctrl or Alt over the sheet (or tap the chips) to see
//     only the shortcuts that use them.
// Reads what KeybindingsManager already knows; nothing runs in the background.
Column {
    id: root

    required property var settings
    property var keybindingsManager: null

    // Draws its own boxes; search skips it.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 10

    readonly property var modifierNames: ["SUPER", "SHIFT", "CTRL", "ALT"]

    // Held on the keyboard, and picked by tapping a chip.
    property var heldMods: []
    property var pickedMods: []
    readonly property var activeMods: {
        const out = []
        for (const m of root.modifierNames)
            if (root.heldMods.indexOf(m) >= 0 || root.pickedMods.indexOf(m) >= 0)
                out.push(m)
        return out
    }

    readonly property var sheet: root.keybindingsManager === null ? []
        : Keybindings.cheatSheet(root.keybindingsManager.bindings, root.keybindingsManager.foreign)
    readonly property var shown: Keybindings.cheatFilter(root.sheet, root.activeMods)

    function modName(m) {
        return m === "SUPER" ? "Super" : m === "SHIFT" ? "Shift" : m === "CTRL" ? "Ctrl" : "Alt"
    }

    function togglePicked(m) {
        const list = root.pickedMods.slice()
        const at = list.indexOf(m)
        if (at >= 0)
            list.splice(at, 1)
        else
            list.push(m)
        root.pickedMods = list
    }

    // The modifier a modifier key stands for ("" for other keys).
    function modOfKey(key) {
        if (key === Qt.Key_Meta || key === Qt.Key_Super_L || key === Qt.Key_Super_R) return "SUPER"
        if (key === Qt.Key_Shift) return "SHIFT"
        if (key === Qt.Key_Control) return "CTRL"
        if (key === Qt.Key_Alt || key === Qt.Key_AltGr) return "ALT"
        return ""
    }

    function keyChanged(key, modifiers, pressed) {
        const list = Keybindings.modsFromQt(modifiers)
        const own = root.modOfKey(key)

        if (own !== "") {
            const at = list.indexOf(own)
            if (pressed && at < 0)
                list.push(own)
            if (!pressed && at >= 0)
                list.splice(at, 1)
        }
        root.heldMods = list
    }

    Rectangle {
        id: sheetBox

        objectName: "cheatSheet"

        width: parent.width
        height: content.height + 28
        radius: 18

        color: root.colors.surfaceContainer
        border.width: 1
        border.color: sheetBox.activeFocus ? root.colors.accent : root.colors.outlineVariant

        activeFocusOnTab: true

        Keys.onPressed: event => {
            root.keyChanged(event.key, event.modifiers, true)
            event.accepted = root.modOfKey(event.key) !== ""
        }
        Keys.onReleased: event => {
            root.keyChanged(event.key, event.modifiers, false)
            event.accepted = root.modOfKey(event.key) !== ""
        }
        onActiveFocusChanged: if (!activeFocus) root.heldMods = []

        TapHandler {
            onTapped: sheetBox.forceActiveFocus()
        }

        Column {
            id: content

            x: 14
            y: 14
            width: parent.width - 28
            spacing: 10

            // Modifier chips and the legend.
            Item {
                width: parent.width
                height: 28

                Row {
                    spacing: 6

                    Repeater {
                        model: root.modifierNames

                        delegate: Rectangle {
                            id: chip

                            required property string modelData
                            readonly property bool on: root.activeMods.indexOf(chip.modelData) >= 0

                            objectName: "cheatMod" + chip.modelData

                            width: chipText.implicitWidth + 22
                            height: 28
                            // Concentric with the sheet (chips sit 14 px in).
                            radius: root.settings.rowRadius(sheetBox.radius, content.x)

                            color: chip.on ? root.colors.accent : root.colors.surfaceContainerHigh
                            border.width: 1
                            border.color: chip.on ? root.colors.accent : root.colors.outlineVariant

                            Text {
                                id: chipText

                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: root.modName(chip.modelData)

                                color: chip.on ? root.colors.textOnAccent : root.colors.text

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(11)
                                font.weight: root.settings.mediumFontWeight
                            }

                            TapHandler {
                                onTapped: root.togglePicked(chip.modelData)
                            }
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14

                    Repeater {
                        model: [
                            { label: "DynoShell", own: true },
                            { label: "Your Hyprland config", own: false }
                        ]

                        delegate: Row {
                            id: legendItem

                            required property var modelData

                            spacing: 6

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 10
                                height: 10
                                radius: 3
                                color: legendItem.modelData.own ? root.colors.accent : root.colors.outline
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: legendItem.modelData.label

                                color: root.colors.secondaryText

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(10)
                                font.weight: root.settings.normalFontWeight
                            }
                        }
                    }
                }
            }

            SettingsHint {
                settings: root.settings
                objectName: "cheatSummary"
                text: root.sheet.length === 0 ? "No shortcuts known yet."
                    : root.activeMods.length === 0
                      ? root.sheet.length + " shortcuts. Click the sheet and hold a modifier key, or tap one above, to see only the shortcuts that use it."
                      : root.shown.length + " of " + root.sheet.length + " shortcuts use "
                        + root.activeMods.map(m => root.modName(m)).join(" + ") + "."
            }

            Repeater {
                model: root.shown

                delegate: Row {
                    id: entry

                    required property var modelData
                    readonly property bool own: entry.modelData.source === "dynoshell"

                    width: content.width
                    height: 30
                    spacing: 10

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4
                        height: 22
                        radius: 2
                        color: entry.own ? root.colors.accent : root.colors.outline
                    }

                    Row {
                        id: combo

                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, content.width * 0.42)
                        spacing: 4
                        clip: true

                        Repeater {
                            model: entry.modelData.mods.concat([entry.modelData.key])

                            delegate: Rectangle {
                                id: keyCap

                                required property string modelData

                                width: Math.max(26, capText.implicitWidth + 14)
                                height: 24
                                radius: 6

                                color: root.colors.surfaceContainerHigh
                                border.width: 1
                                border.color: root.activeMods.indexOf(keyCap.modelData) >= 0
                                    ? root.colors.accent : root.colors.outlineVariant

                                Text {
                                    id: capText

                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: root.modifierNames.indexOf(keyCap.modelData) >= 0
                                        ? root.modName(keyCap.modelData) : keyCap.modelData

                                    color: root.colors.text

                                    font.family: root.settings.fontFamily
                                    font.pixelSize: root.settings.textSize(10)
                                    font.weight: root.settings.mediumFontWeight
                                }
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: content.width - 14 - combo.width - sourceText.implicitWidth - 30
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: entry.modelData.label

                        color: root.colors.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(12)
                        font.weight: root.settings.normalFontWeight
                    }

                    Text {
                        id: sourceText

                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: entry.own ? "DynoShell" : "Hyprland"

                        color: root.colors.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(10)
                        font.weight: root.settings.normalFontWeight
                    }
                }
            }
        }
    }
}
