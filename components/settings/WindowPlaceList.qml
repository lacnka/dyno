import QtQuick
import "../layout"
import "../data/WindowPlaces.js" as WindowPlaces

// The Workspaces tab of Settings > Windows (R70): settings of their own for a
// window that is alone, for each workspace, each screen and the scratchpad.
// The open ones are listed; a workspace that is not open can be typed.
Column {
    id: root

    required property var settings
    // InputOptionsManager.
    required property var manager

    readonly property var places: root.manager && Array.isArray(root.manager.values.places) ? root.manager.values.places : []
    readonly property var workspaces: root.manager ? root.manager.openWorkspaces : []
    readonly property var screens: root.manager ? root.manager.openScreens : []

    // The row that is folded out ("" for none); the picture shows it.
    property string openAt: ""

    // Rows that were opened or typed stay while nothing is chosen in them.
    property var added: []

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    function open(at) {
        if (root.added.indexOf(at) < 0)
            root.added = root.added.concat([at])
        root.openAt = at
    }

    function aboutWorkspace(at) {
        const w = root.workspaces.find(one => one.at === at)

        return !w ? "Not open now" : (w.windows === 0 ? "Empty" : w.windows === 1 ? "1 window" : w.windows + " windows") + (w.screen !== "" ? " on " + w.screen : "")
    }

    width: parent ? parent.width : 400
    spacing: 14

    // The rows of one kind.
    component Places: Column {
        id: list

        required property string kind
        // Always there, open or not.
        property var fixed: []
        property var openNow: []
        property var about: at => ""

        readonly property var rows: WindowPlaces.rowsFor(list.kind, root.places, list.openNow, root.added.concat(list.fixed))

        width: parent.width
        visible: list.rows.length > 0

        Repeater {
            // A workspace that opens or closes leaves the other rows alone.
            model: KeyedRows {
                keys: root.manager ? list.rows : []
            }

            WindowPlaceRow {
                id: row

                required property string key

                settings: root.settings
                manager: root.manager
                at: row.key
                chosen: WindowPlaces.setOf(root.places, row.at)
                about: list.about(row.at)

                ownerDecides: true
                expanded: root.openAt === row.at
                onToggled: open => {
                    if (open)
                        root.open(row.at)
                    else
                        root.openAt = ""
                }

                onPlaceEdited: next => root.manager.setBlock("places", WindowPlaces.withSet(root.places, row.at, next))
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "When a window is alone"
        icon: "focus"
    }

    Column {
        width: parent.width

        SettingsToggle {
            settings: root.settings
            title: "Edge to edge when alone"
            icon: "size"
            description: "No gaps, border, round corners or shadow while only one window is on the workspace, or while one is maximised."
            value: WindowPlaces.isEdgeToEdge(root.places)
            onValueEdited: next => root.manager.setBlock("places", WindowPlaces.withEdgeToEdge(root.places, next))
        }

        Places {
            kind: "alone"
            fixed: ["alone:one", "alone:full"]
            about: at => at === "alone:one" ? "The only tiled window on its workspace" : "It fills the workspace, but the bar stays"
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Each workspace"
        icon: "windows"
        description: "What is chosen here counts on that workspace only, and wins over what its screen says."
    }

    Places {
        kind: "workspace"
        openNow: root.workspaces
        about: root.aboutWorkspace
    }

    Column {
        width: parent.width

        SettingsTextField {
            id: nameField

            settings: root.settings
            title: "Another workspace"
            icon: "windows"
            description: "Its number or name, for one that is not open now."
            placeholder: "5"
            maximumLength: 32
            draft: true
            value: ""
            problem: nameField.typedText.trim() === "" || WindowPlaces.goodName(nameField.typedText.trim()) ? "" : "A number from 1, or a name without quotes and brackets."
            onAccepted: addButton.go()
        }
    }

    SettingsButton {
        id: addButton

        function go() {
            const name = nameField.typedText.trim()

            if (!WindowPlaces.goodName(name))
                return
            root.open("workspace:" + name)
            nameField.clear()
        }

        settings: root.settings
        label: "Set up workspace"
        icon: "windows"
        prominent: true
        enabled: WindowPlaces.goodName(nameField.typedText.trim())
        onClicked: addButton.go()
    }

    SettingsSection {
        settings: root.settings
        heading: "Each screen"
        icon: "display"
        description: "For every workspace on that screen."
    }

    Places {
        kind: "screen"
        openNow: root.screens
        about: at => {
            const s = root.screens.find(one => one.at === at)
            return s ? s.words || "As everywhere" : "Not connected now"
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Scratchpads"
        icon: "layers"
        description: "Bigger gaps at the screen edge make a scratchpad smaller."
    }

    Places {
        kind: "special"
        fixed: ["special:*"]
        openNow: root.workspaces
        about: at => at === "special:*" ? "As everywhere" : root.aboutWorkspace(at)
    }
}
