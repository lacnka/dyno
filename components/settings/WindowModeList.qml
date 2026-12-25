import QtQuick
import "../data/WindowModes.js" as WindowModes

// The Automatic tab of Settings > Windows (R70): when Gaming and Power saver
// turn effects off, and which ones (WindowModes.js).
Column {
    id: root

    required property var settings
    // InputOptionsManager; its modeManager knows what is on now.
    required property var manager

    readonly property var modes: root.manager && root.manager.values.modes || ({})
    readonly property var modeManager: root.manager ? root.manager.modeManager : null

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 14

    // One row of a mode.
    component ModeRow: OptionRow {
        id: row

        required property string mode
        required property var modelData

        settings: root.settings
        option: row.modelData
        now: WindowModes.shown(root.modes, row.mode)[row.modelData.key]
        changed: root.modes[row.mode] !== undefined && root.modes[row.mode][row.modelData.key] !== undefined
        usable: WindowModes.usable(root.modes, row.mode, row.modelData)
        note: row.modelData.help || ""
        undoWords: "Back to the default"
        onEdited: next => root.manager.setBlock("modes", WindowModes.withPart(root.modes, row.mode, row.modelData.key, next))
        onUndone: root.manager.setBlock("modes", WindowModes.withPart(root.modes, row.mode, row.modelData.key, undefined))
    }

    SettingsTabIntro {
        settings: root.settings
        text: "Effects can go off by themselves while they are in the way, and come back afterwards. Your settings stay as they are."
    }

    Repeater {
        model: WindowModes.MODES

        Column {
            id: card

            required property var modelData
            readonly property string why: root.modeManager ? root.modeManager.reason(modelData.id) : ""

            readonly property bool holdsSettingsRows: true

            width: root.width
            spacing: 14

            SettingsSection {
                settings: root.settings
                heading: card.modelData.label
                icon: card.modelData.icon
                description: card.modelData.about
            }

            Column {
                width: parent.width

                SettingsToggle {
                    // In line with the switches below, which leave room for a button.
                    width: parent.width - 36
                    settings: root.settings
                    title: card.modelData.label + " now"
                    icon: "power"
                    description: card.why !== "" ? "On. " + card.why : "Off. Turns it on until you turn it off or DynoShell restarts."
                    enabled: root.modeManager !== null
                    value: root.modeManager !== null && root.modeManager.forced[card.modelData.id] === true
                    onValueEdited: next => root.modeManager.force(card.modelData.id, next)
                }

                Repeater {
                    model: card.modelData.when

                    ModeRow {
                        mode: card.modelData.id
                    }
                }

                SettingsExpander {
                    settings: root.settings
                    title: "What " + card.modelData.label + " does"
                    icon: "bolt"
                    description: {
                        const now = WindowModes.shown(root.modes, card.modelData.id)
                        const names = WindowModes.EFFECTS.filter(o => now[o.key]).map(o => o.title)
                        return names.length > 0 ? names.map((n, i) => i === 0 ? n : n.charAt(0).toLowerCase() + n.slice(1)).join(", ") : "Nothing yet"
                    }

                    NestedRows {
                        settings: root.settings
                        spacing: 4

                        Repeater {
                            model: WindowModes.EFFECTS

                            ModeRow {
                                mode: card.modelData.id
                            }
                        }
                    }
                }
            }
        }
    }
}
