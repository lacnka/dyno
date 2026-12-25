import QtQuick
import "../layout"
import "../data/WindowRules.js" as WindowRules

// The Rules and Panels tabs of Settings > Windows (R70): the rules
// there are, what is open now (a click makes a rule for it), a field for the
// rest, and ready-made rules.
Column {
    id: root

    required property var settings
    // InputOptionsManager.
    required property var manager
    // "window" or "layer".
    required property string kind

    readonly property string key: root.kind === "layer" ? "layerRules" : "windowRules"
    readonly property var rules: root.manager && Array.isArray(root.manager.values[root.key]) ? root.manager.values[root.key] : []
    readonly property var open: root.manager ? (root.kind === "layer" ? root.manager.openLayers : root.manager.openApps) : []
    readonly property bool full: root.rules.length >= WindowRules.MAX_RULES

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    // The rule that is folded out.
    property int openRule: -1
    property bool showAll: false

    // Before the rules change places: a text that is still being typed is
    // stored first, in the rule it was typed for.
    function finishTyping() {
        root.forceActiveFocus()
    }

    // A rule that opens from below comes into view (R75).
    function show(index) {
        root.openRule = index
        Qt.callLater(() => {
            const row = ruleRows.itemAt(index)

            for (let p = root.parent; p && row; p = p.parent) {
                if (typeof p.showItem === "function") {
                    p.showItem(row)
                    return
                }
            }
        })
    }

    function store(next) {
        root.manager.setBlock(root.key, next)
    }

    function change(index, rule) {
        root.store(root.rules.map((r, i) => i === index ? rule : r))
    }

    function add(match) {
        const at = root.rules.length

        root.finishTyping()
        root.store(root.rules.concat([{ match: match, set: {} }]))
        root.show(at)
    }

    // Index of a rule for exactly this app or panel, or -1.
    function ruleFor(name) {
        return root.rules.findIndex(r => r.match[root.kind === "layer" ? "layer" : "app"] === name)
    }

    function addReady(ready) {
        root.finishTyping()
        const missing = WindowRules.cleanRules(root.kind, WindowRules.readyRules(ready)).filter(rule => !root.rules.some(r => JSON.stringify(r.match) === JSON.stringify(rule.match)))
        root.store(root.rules.concat(missing))
    }

    width: parent ? parent.width : 400
    spacing: 14

    SettingsSection {
        settings: root.settings
        heading: root.rules.length === 0 ? "No rules yet" : "Your rules"
        icon: root.kind === "layer" ? "popups" : "windows"
        description: root.rules.length === 0 ? "Pick something below to make the first one."
            : "Counted from top to bottom. Where two rules say something about the same window, the lower one wins."
    }

    Column {
        visible: root.rules.length > 0
        width: parent.width

        Repeater {
            id: ruleRows

            model: KeyedRows {
                keys: root.rules.map((rule, i) => String(i))
            }

            WindowRuleRow {
                id: ruleRow

                required property int index

                settings: root.settings
                manager: root.manager
                kind: root.kind
                rule: root.rules[index] || { match: {}, set: {} }
                place: index
                count: root.rules.length

                ownerDecides: true
                expanded: root.openRule === index
                onToggled: open => root.openRule = open ? index : -1

                onRuleEdited: next => root.change(index, next)
                onMoveRequested: by => {
                    root.finishTyping()
                    root.openRule = index + by
                    root.store(WindowRules.moved(root.rules, index, index + by))
                }
                onCopyRequested: {
                    root.finishTyping()
                    root.openRule = index + 1
                    root.store(WindowRules.copied(root.rules, index))
                }
                onRemoveRequested: {
                    root.finishTyping()
                    root.openRule = -1
                    root.store(root.rules.filter((r, i) => i !== index))
                }
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: root.kind === "layer" ? "Open panels" : "Open apps"
        icon: "search"
        description: root.open.length > 0
            ? (root.kind === "layer" ? "Bars, launchers, notifications and other layers. DynoShell itself is \"quickshell\"." : "Pick one to make a rule for its windows.")
            : root.manager && root.manager.openRead ? "Nothing is open now. Open it, or type its name below." : "Looking…"
    }

    Column {
        visible: root.open.length > 0
        width: parent.width

        Repeater {
            model: (root.showAll ? root.open : root.open.slice(0, 6)).length

            SettingsListRow {
                id: openRow

                required property int index

                readonly property var entry: root.open[index] || (root.kind === "layer" ? { layer: "", screens: [] } : { app: "", titles: [], windows: [], count: 0 })
                readonly property string name: root.kind === "layer" ? entry.layer : entry.app
                readonly property int existing: root.ruleFor(name)

                settings: root.settings
                title: openRow.name
                subtitle: WindowRules.openWords(root.kind, openRow.entry)
                actions: [openRow.existing >= 0 ? { id: "edit", label: "Edit rule" } : { id: "add", label: "New rule", prominent: true }]
                onActionTriggered: actionId => {
                    if (openRow.existing >= 0)
                        root.show(openRow.existing)
                    else if (!root.full)
                        root.add(root.kind === "layer" ? { layer: openRow.name } : { app: openRow.name })
                }
            }
        }
    }

    SettingsButton {
        visible: root.open.length > 6
        settings: root.settings
        label: root.showAll ? "Show fewer" : "Show all " + root.open.length
        icon: root.showAll ? "arrow-up" : "arrow-down"
        onClicked: root.showAll = !root.showAll
    }

    Column {
        width: parent.width

        SettingsTextField {
            id: nameField

            settings: root.settings
            title: root.kind === "layer" ? "Another panel" : "Another app"
            icon: root.kind === "layer" ? "popups" : "windows"
            description: root.kind === "layer" ? "Its namespace, as \"hyprctl layers\" shows it. * stands for anything."
                : "Its window class, as \"hyprctl clients\" shows it, for example org.gnome.Nautilus. * stands for anything."
            placeholder: root.kind === "layer" ? "waybar" : "firefox"
            maximumLength: 128
            draft: true
            value: ""
            problem: /["\\]/.test(nameField.typedText) ? "No quotes or backslashes." : ""
            onAccepted: addButton.go()
        }
    }

    Row {
        spacing: 8

        SettingsButton {
            id: addButton

            function go() {
                const name = nameField.typedText.trim()

                if (name === "" || nameField.problem !== "" || root.full)
                    return
                root.add(root.kind === "layer" ? { layer: name } : { app: name })
                nameField.clear()
            }

            settings: root.settings
            label: "Add rule"
            icon: "layers"
            prominent: true
            enabled: nameField.typedText.trim() !== "" && nameField.problem === "" && !root.full
            onClicked: addButton.go()
        }

        SettingsButton {
            visible: root.kind === "window"
            settings: root.settings
            label: "Rule without an app"
            icon: "search"
            enabled: !root.full
            onClicked: root.add({})
        }

        SettingsConfirmButton {
            visible: root.rules.length > 0
            settings: root.settings
            label: "Remove all rules"
            sure: "Remove " + (root.rules.length === 1 ? "1 rule" : root.rules.length + " rules")
            icon: "reset"
            onConfirmed: {
                root.openRule = -1
                root.store([])
            }
        }
    }

    SettingsTabIntro {
        settings: root.settings
        visible: root.full
        text: "That is the most rules there can be (" + WindowRules.MAX_RULES + ")."
    }

    SettingsSection {
        settings: root.settings
        heading: "Ready-made rules"
        icon: "bolt"
        description: "Added to your rules, where you can change them."
    }

    Column {
        width: parent.width

        Repeater {
            model: WindowRules.readyOf(root.kind)

            SettingsListRow {
                id: readyRow

                required property var modelData

                readonly property bool there: WindowRules.hasReady(root.kind, root.rules, modelData)

                settings: root.settings
                title: modelData.title
                subtitle: modelData.help
                actions: readyRow.there ? [] : [{ id: "add", label: "Add" }]
                onActionTriggered: root.addReady(readyRow.modelData)
            }
        }
    }
}
