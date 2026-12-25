import QtQuick
import "../data/WindowPlaces.js" as WindowPlaces

// One workspace, screen or scratchpad, or a window on its own, in Settings >
// Windows (R70): a row that folds out into the settings of its own
// (WindowPlaces.js). They are built when it is first opened.
SettingsExpander {
    id: root

    // "workspace:3", "screen:DP-1", "special:*", ... and what is chosen there.
    required property string at
    required property var chosen
    // InputOptionsManager.
    required property var manager

    // What there is now, said while nothing is chosen.
    property string about: ""

    signal placeEdited(var next)

    readonly property bool hasChoices: Object.keys(root.chosen).length > 0

    icon: ({ workspace: "windows", screen: "display", special: "layers", alone: "focus" })[WindowPlaces.kindOf(root.at)] || "windows"
    title: WindowPlaces.titleOf(root.at, root.chosen)
    description: WindowPlaces.summaryOf(root.at, root.chosen) || root.about || "As everywhere"

    Loader {
        id: editor

        width: parent.width
        active: root.expanded || editor.item !== null

        sourceComponent: NestedRows {
            width: editor.width
            settings: root.settings
            spacing: 4

            Repeater {
                model: WindowPlaces.groupsOf(root.at)

                OptionGroup {
                    id: group

                    required property var modelData

                    settings: root.settings
                    manager: root.manager
                    title: modelData.heading
                    icon: modelData.icon
                    plainRows: WindowPlaces.rowsOf(root.at, modelData.id, false).map(o => WindowPlaces.rowFor(o, root.manager.openScreens))
                    foldedRows: WindowPlaces.rowsOf(root.at, modelData.id, true)
                    chosenValues: root.chosen
                    shownValues: WindowPlaces.shown(root.at, root.chosen, root.manager.effective)
                    usable: option => WindowPlaces.usable(root.at, root.chosen, option.key, root.manager.effective)
                    undoWords: "As everywhere"
                    // Straight to the most used rows.
                    expanded: modelData.id === "space"
                    onEdited: (key, next) => root.placeEdited(WindowPlaces.withPart(root.at, root.chosen, key, next, root.manager.effective))
                }
            }

            SettingsButton {
                settings: root.settings
                label: "As everywhere again"
                icon: "reset"
                danger: true
                enabled: root.hasChoices
                onClicked: root.placeEdited({})
            }
        }
    }
}
