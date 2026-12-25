import QtQuick
import "../data/WindowShortcuts.js" as WindowShortcuts

// The Shortcuts tab of Settings > Windows (R70): keys, mouse buttons and the
// wheel for what windows do (WindowShortcuts.js), in groups that fold out.
// KeybindingsManager keeps them together with the shell's own shortcuts, so a
// key that is in use somewhere is always found.
Column {
    id: root

    required property var settings
    required property var keybindingsManager

    readonly property var bindings: root.keybindingsManager.bindings
    readonly property bool anySet: WindowShortcuts.ACTIONS.some(a => root.bindings[a.id] !== undefined)

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 14

    Component.onCompleted: root.keybindingsManager.readForeign()

    // One action: its name, what is to say about it, and its field. A question
    // or a refusal stands right under the field it is about.
    component ShortcutRow: Item {
        id: row

        required property var modelData

        readonly property string why: root.keybindingsManager.skippedWhy[row.modelData.id] || ""
        readonly property bool asked: root.keybindingsManager.pending !== null && root.keybindingsManager.pending.id === row.modelData.id
        readonly property bool listening: root.keybindingsManager.captureId === row.modelData.id
        readonly property bool refused: root.keybindingsManager.statusIsError && root.keybindingsManager.statusId === row.modelData.id

        // For search and tests.
        readonly property string label: row.modelData.label
        readonly property alias field: field

        width: parent ? parent.width : 400
        height: Math.max(44, words.implicitHeight + 14)

        Column {
            id: words

            anchors.left: parent.left
            anchors.right: field.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            spacing: 3

            Text {
                width: parent.width

                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                text: row.modelData.label

                color: root.settings.popupColors.common.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight
            }

            SettingsHint {
                settings: root.settings
                size: 10
                visible: text !== "" && !notice.visible
                text: row.modelData.help || ""
            }

            SettingsHint {
                id: notice

                settings: root.settings
                size: 10
                visible: text !== ""
                text: row.asked ? root.keybindingsManager.pending.question
                    : row.listening ? (root.keybindingsManager.captureProblem || "Escape cancels.")
                    : row.refused ? root.keybindingsManager.status
                    : row.why !== "" ? row.why + "."
                    : ""
                color: row.refused || row.listening && root.keybindingsManager.captureProblem !== ""
                    ? root.settings.popupColors.common.error
                    : row.asked || row.listening ? root.settings.popupColors.common.accent
                    : root.settings.popupColors.common.secondaryText
            }

            Row {
                visible: row.asked
                spacing: 8

                SettingsButton {
                    settings: root.settings
                    label: "Use it anyway"
                    prominent: true
                    onClicked: root.keybindingsManager.confirmPending()
                }

                SettingsButton {
                    settings: root.settings
                    label: "Cancel"
                    onClicked: root.keybindingsManager.cancelPending()
                }
            }
        }

        ShortcutField {
            id: field

            anchors.right: parent.right
            anchors.rightMargin: 36
            anchors.verticalCenter: parent.verticalCenter

            width: Math.min(190, row.width * 0.45)
            settings: root.settings
            keybindingsManager: root.keybindingsManager
            action: row.modelData
            fill: root.settings.popupColors.common.surfaceContainerHigh
        }

        SettingsIconButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            visible: field.current !== ""
            settings: root.settings
            icon: "trash"
            label: "Remove this shortcut"
            onClicked: root.keybindingsManager.setBinding(row.modelData.id, "")
        }
    }

    SettingsTabIntro {
        settings: root.settings
        text: (root.settings.hyprlandOurs ? "" : "Nothing is set until you choose it, and the shortcuts in your hyprland.lua keep working. ")
            + "Click a field and press the keys, or type them, for example SUPER+SHIFT+left. They need Super, Ctrl or Alt."
    }

    Flow {
        id: buttons

        readonly property bool boxedByItself: true

        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Use suggested shortcuts"
            prominent: true
            onClicked: root.keybindingsManager.useSuggested("windows")
        }

        SettingsButton {
            settings: root.settings
            label: "Remove all"
            danger: true
            visible: root.anySet
            onClicked: root.keybindingsManager.clearAll("windows")
        }

        SettingsButton {
            settings: root.settings
            label: "Try again"
            visible: root.keybindingsManager.needsResync === true
            onClicked: root.keybindingsManager.retry()
        }
    }

    // What is about all of them, or about Hyprland; what is about one stands
    // in its row.
    SettingsHint {
        settings: root.settings
        visible: text !== ""
        text: ["", "windows"].indexOf(root.keybindingsManager.statusId) >= 0 ? root.keybindingsManager.status : ""
        color: root.keybindingsManager.statusIsError ? root.settings.popupColors.common.error : root.settings.popupColors.common.accent
    }

    Column {
        width: parent.width

        Repeater {
            model: WindowShortcuts.GROUPS

            SettingsExpander {
                id: group

                required property var modelData

                readonly property var actions: WindowShortcuts.inGroup(group.modelData.id)
                readonly property int filled: group.actions.filter(a => root.bindings[a.id] !== undefined).length

                settings: root.settings
                title: group.modelData.title
                icon: group.modelData.icon
                description: group.filled === 0 ? group.actions.length + " shortcuts, none set" : group.filled + " of " + group.actions.length + " set"

                NestedRows {
                    settings: root.settings
                    spacing: 2

                    SettingsHint {
                        settings: root.settings
                        size: 10
                        text: group.modelData.about
                        bottomPadding: 4
                    }

                    // The rows are only made once the group was opened.
                    Repeater {
                        model: group.expanded || group.openness > 0 ? group.actions : []

                        ShortcutRow {}
                    }
                }
            }
        }
    }
}
