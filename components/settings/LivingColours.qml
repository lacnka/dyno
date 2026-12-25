import QtQuick
import "../data/WindowAnimations.js" as WindowAnimations
import "../data/WindowOptions.js" as WindowOptions

// Colours that turn around a window (R70): Hyprland's borderangle,
// shadowangle and glowangle animations in the words of what is seen.
Column {
    id: root

    required property var settings
    // InputOptionsManager.
    required property var manager
    // "borderangle", "shadowangle" or "glowangle".
    required property string leafId
    // The colours it turns, for the note about a single colour.
    property var gradient: null

    readonly property var leaf: WindowAnimations.leaf(root.leafId)
    readonly property var entry: WindowAnimations.shown(root.leafId, root.manager ? root.manager.values : ({}), root.manager ? root.manager.liveAnimations : ({}))
    readonly property string missing: WindowOptions.missing(root.leaf, root.manager ? root.manager.hyprInfo : null)
    readonly property string choice: !root.entry.own ? "config" : !root.entry.on ? "off" : root.entry.style
    readonly property bool plain: root.gradient !== null && root.gradient.colours !== undefined && root.gradient.colours.length < 2

    function change(part, value) {
        root.manager.setBlock("animations", WindowAnimations.withPart(root.manager.values, root.manager.liveAnimations, root.leafId, part, value))
    }

    width: parent ? parent.width : 400

    SettingsDropdown {
        settings: root.settings
        enabled: root.missing === ""
        title: root.leaf.title
        icon: root.leaf.icon
        description: root.missing !== "" ? root.missing
            : root.plain ? "Seen with two or more colours: pick a gradient above."
            : root.choice === "loop" ? "The screen is drawn all the time while it turns, which uses more power." : ""
        options: [{ value: "config", label: "As in my config" }, { value: "off", label: "Never" }, { value: "once", label: "Once, when it gets the focus" }, { value: "loop", label: "All the time" }]
        value: root.choice
        onValueEdited: next => {
            if (next === "config") {
                const all = Object.assign({}, root.manager.values.animations || {})
                delete all[root.leafId]
                root.manager.setBlock("animations", all)
            } else if (next === "off")
                root.change("on", false)
            else {
                const all = WindowAnimations.withPart(root.manager.values, root.manager.liveAnimations, root.leafId, "style", next)
                // Hyprland's own speed for it is a tenth of a second, which only flickers.
                if (all[root.leafId].speed < 5)
                    all[root.leafId].speed = 40
                if (!root.entry.own)
                    all[root.leafId].curve = "linear"
                root.manager.setBlock("animations", all)
            }
        }
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.missing === "" && root.entry.own && root.entry.on
        title: "One turn of the " + root.leafId.replace("angle", "") + " takes"
        icon: "timer"
        value: root.entry.speed / 10
        minimum: 0.5
        maximum: 10
        stepSize: 0.5
        decimals: 1
        unit: " s"
        onValueEdited: next => root.change("speed", next * 10)
    }
}
