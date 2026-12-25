import QtQuick
import "../data/WindowRules.js" as WindowRules

// One rule of Settings > Windows (R70): a row with what it finds, what it does
// and a switch. It folds out into the rows of WindowRules.js: which windows,
// then the effects in groups. The rows are built when a group is first opened.
SettingsExpander {
    id: root

    // "window" or "layer".
    required property string kind
    required property var rule
    // InputOptionsManager.
    required property var manager

    // Where it stands in the list, for the arrows.
    property int place: 0
    property int count: 1

    signal ruleEdited(var next)
    signal moveRequested(int by)
    signal copyRequested()
    signal removeRequested()

    readonly property int found: WindowRules.countOpen(root.kind, root.rule, root.kind === "layer" ? root.manager.openLayers : root.manager.openApps)

    function change(part, key, value) {
        root.ruleEdited(WindowRules.withPart(root.kind, root.rule, part, key, value))
    }

    icon: root.kind === "layer" ? "popups" : "windows"
    title: WindowRules.titleOf(root.rule)
    description: (root.rule.off ? "Off. " : "") + (Object.keys(root.rule.match).length === 0
        ? (root.kind === "layer" ? "Say which panel first." : "Say which windows first.")
        : WindowRules.summaryOf(root.kind, root.rule))

    headerExtra: SwitchButton {
        settings: root.settings
        words: root.title
        value: root.rule.off !== true
        onValueEdited: next => root.ruleEdited(WindowRules.cleanRule(root.kind, Object.assign({}, root.rule, { off: !next })))
    }

    component Group: OptionGroup {
        id: group

        // "match" or "set".
        required property string part

        settings: root.settings
        manager: root.manager
        chosenValues: root.rule[group.part]
        shownValues: WindowRules.shownPart(group.part === "match" ? WindowRules.tables(root.kind).matches : WindowRules.tables(root.kind).effects, root.rule[group.part])
        usable: option => group.part === "match" || WindowRules.usable(root.kind, root.rule, option)
        onEdited: (key, next) => root.change(group.part, key, next)
    }

    Loader {
        id: editor

        width: parent.width
        active: root.expanded || editor.item !== null

        sourceComponent: NestedRows {
            width: editor.width
            settings: root.settings
            spacing: 4

            Group {
                title: root.kind === "layer" ? "Which panel" : "Which windows"
                icon: "search"
                part: "match"
                plainRows: WindowRules.matchesOf(root.kind, false)
                foldedRows: WindowRules.matchesOf(root.kind, true)
                hint: root.found < 0 ? "Every line that is filled in must fit."
                    : root.found === 0 ? "Finds nothing that is open now."
                    : "Finds " + root.found + (root.kind === "layer" ? (root.found === 1 ? " open panel now." : " open panels now.") : (root.found === 1 ? " open window now." : " open windows now."))
                // Open for a rule that is new, and not shut by its first line.
                Component.onCompleted: expanded = Object.keys(root.rule.match).length === 0
            }

            Repeater {
                model: WindowRules.tables(root.kind).groups

                Group {
                    required property var modelData

                    title: modelData.heading
                    icon: modelData.icon
                    part: "set"
                    plainRows: WindowRules.effectsOf(root.kind, modelData.id, false)
                    foldedRows: WindowRules.effectsOf(root.kind, modelData.id, true)
                    hint: modelData.note || ""
                    expanded: root.kind === "layer"
                }
            }

            SettingsTextField {
                settings: root.settings
                title: "Name of this rule"
                icon: "text"
                description: "Only for you. Empty: the app's name."
                placeholder: root.title
                maximumLength: WindowRules.MAX_NAME
                value: root.rule.name || ""
                onValueEdited: next => root.ruleEdited(WindowRules.cleanRule(root.kind, Object.assign({}, root.rule, { name: next })))
            }

            Flow {
                width: parent.width
                spacing: 8

                SettingsButton { settings: root.settings; label: "Duplicate"; icon: "layers"; onClicked: root.copyRequested() }
                SettingsButton { settings: root.settings; label: "Move up"; icon: "arrow-up"; enabled: root.place > 0; onClicked: root.moveRequested(-1) }
                SettingsButton { settings: root.settings; label: "Move down"; icon: "arrow-down"; enabled: root.place < root.count - 1; onClicked: root.moveRequested(1) }
                SettingsButton { settings: root.settings; label: "Remove rule"; icon: "trash"; danger: true; onClicked: root.removeRequested() }
            }
        }
    }
}
