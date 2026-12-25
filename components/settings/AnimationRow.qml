import QtQuick
import "../data/WindowAnimations.js" as WindowAnimations
import "../data/WindowOptions.js" as WindowOptions

// One animation of Hyprland (R70): a row that says how it is now and folds out
// into on/off, time, curve and style, with a picture that acts it out.
SettingsExpander {
    id: root

    // A row of WindowAnimations.LEAVES.
    required property var leaf
    // InputOptionsManager.
    required property var manager

    readonly property var own: root.manager.values.curves || []
    readonly property var entry: WindowAnimations.shown(root.leaf.id, root.manager.values, root.manager.liveAnimations)
    readonly property var curve: WindowAnimations.curveOf(root.entry.curve, root.own)
    readonly property var style: WindowAnimations.styleOf(root.leaf.id, root.entry.style)
    readonly property string missing: WindowOptions.missing(root.leaf, root.manager.hyprInfo)

    function change(part, value) {
        root.manager.setBlock("animations", WindowAnimations.withPart(root.manager.values, root.manager.liveAnimations, root.leaf.id, part, value))
    }

    // The end of the slider stays where it is while the time gets shorter.
    property real longest: root.entry.speed / 10
    onEntryChanged: root.longest = Math.max(root.longest, root.entry.speed / 10)

    function undo() {
        const next = Object.assign({}, root.manager.values.animations || {})
        delete next[root.leaf.id]
        root.manager.setBlock("animations", next)
    }

    title: root.leaf.title
    icon: root.leaf.icon
    enabled: root.missing === ""
    description: root.missing !== "" ? root.missing
        : (root.entry.own ? "" : "As in your config: ") + (root.entry.own ? WindowAnimations.summaryOf(root.leaf.id, root.entry, root.own)
            : WindowAnimations.summaryOf(root.leaf.id, root.entry, root.own).replace(/^./, c => c.toLowerCase()))

    Loader {
        id: body

        width: parent.width
        active: root.expanded || body.item !== null

        sourceComponent: NestedRows {
            width: body.width
            settings: root.settings

            AnimationPreview {
                settings: root.settings
                leaf: root.leaf.id
                entry: root.entry
                curve: root.curve
            }

            SettingsChoice {
                settings: root.settings
                title: "This animation"
                icon: "animation"
                description: root.leaf.help || ""
                options: [{ value: "config", label: "As in my config" }, { value: "on", label: "On" }, { value: "off", label: "Off" }]
                value: !root.entry.own ? "config" : root.entry.on ? "on" : "off"
                onValueEdited: next => {
                    if (next === "config")
                        root.undo()
                    else
                        root.change("on", next === "on")
                }
            }

            SettingsSlider {
                readonly property bool springy: root.curve !== null && root.curve.type === "spring"

                settings: root.settings
                enabled: root.entry.on && !springy
                title: "Time"
                icon: "timer"
                description: springy ? "A spring takes its own time: change its stiffness and damping under Own curves." : ""
                value: root.entry.speed / 10
                minimum: 0.1
                maximum: Math.max(2, root.longest)
                stepSize: 0.05
                decimals: 2
                unit: " s"
                onValueEdited: next => root.change("speed", next * 10)
            }

            SettingsDropdown {
                settings: root.settings
                enabled: root.entry.on
                title: "Curve"
                icon: "wind"
                options: WindowAnimations.curveChoices(root.own, root.entry.curve, false)
                value: root.entry.curve
                onValueEdited: next => root.change("curve", next)
            }

            SettingsDropdown {
                visible: root.leaf.kind !== ""
                settings: root.settings
                enabled: root.entry.on
                title: "Style"
                icon: "layers"
                options: WindowAnimations.stylesOf(root.leaf.id).map(s => ({ value: s.id, label: s.label }))
                value: root.entry.style || ""
                onValueEdited: next => root.change("style", next)
            }

            SettingsSlider {
                visible: root.style !== null && root.style.amount !== undefined
                settings: root.settings
                enabled: root.entry.on
                title: root.style !== null && root.style.words ? root.style.words : "Amount"
                icon: "size"
                value: root.entry.amount !== undefined ? root.entry.amount : 80
                minimum: 0
                maximum: 100
                stepSize: 5
                unit: " %"
                onValueEdited: next => root.change("amount", next)
            }
        }
    }
}
