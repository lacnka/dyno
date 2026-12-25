import QtQuick
import ".."
import "../../data/WindowAnimations.js" as WindowAnimations

// Settings > Window Motion (R71): how windows, workspaces and panels move.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "quick", label: "Quick choice" }, { id: "curves", label: "Curves" }, { id: "each", label: "One by one" }]
    property string currentTab: "quick"

    watchesOpen: root.visible

    readonly property var chosenCurve: WindowAnimations.curveOf(root.shell("animationCurve", "dynoshell"), root.ownCurves)

    // The curve that is folded out.
    property int openCurve: -1

    // The time and the curve belong to the two styles of the first tab.
    // Hyprland's own animations keep theirs.
    readonly property bool animates: ["windowAnimation", "workspaceAnimation"].some(key => ["hyprland", "off"].indexOf(root.shell(key, "hyprland")) < 0)

    function setCurves(next) {
        root.inputOptionsManager.setBlock("curves", next)
    }

    function addCurve(type) {
        root.openCurve = root.ownCurves.length
        root.setCurves(root.ownCurves.concat([WindowAnimations.newCurve(root.ownCurves, type, root.curveOf(root.shell("animationCurve", "dynoshell")))]))
    }

    // =================================
    // QUICK CHOICE
    // =================================

    SettingsTabPane {
        tab: "quick"

        WindowPageStage { id: animationStage; page: root }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Quick choice"
            icon: "bolt"
            description: "One click sets the style, the time and the curve for windows and workspaces."
        }

        Flow {
            visible: root.hasOptions
            width: parent.width
            spacing: 8

            Repeater {
                model: WindowAnimations.FEELS

                SettingsPill {
                    required property var modelData

                    settings: root.settings
                    label: modelData.label
                    selected: WindowAnimations.feelOf(root.values) === modelData.id
                    onClicked: {
                        root.inputOptionsManager.setOptions(modelData.values)
                        animationStage.play()
                    }
                }
            }
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsDropdown {
                settings: root.settings
                title: "Windows open and close"
                icon: "windows"
                options: [
                    { value: "hyprland", label: "As in my config" },
                    { value: "popin", label: "Pop in" },
                    { value: "slide", label: "Slide" },
                    { value: "gnomed", label: "Unfold" },
                    { value: "fade", label: "Fade" },
                    { value: "off", label: "No animation" }
                ]
                value: root.shell("windowAnimation", "hyprland")
                onValueEdited: next => {
                    if (next === "hyprland")
                        root.inputOptionsManager.resetOption("windowAnimation")
                    else
                        root.set("windowAnimation", next)
                    animationStage.play()
                }
            }

            SettingsDropdown {
                settings: root.settings
                title: "Workspace switch"
                icon: "layers"
                options: [
                    { value: "hyprland", label: "As in my config" },
                    { value: "slide", label: "Slide sideways" },
                    { value: "slidevert", label: "Slide up and down" },
                    { value: "fade", label: "Fade" },
                    { value: "off", label: "No animation" }
                ]
                value: root.shell("workspaceAnimation", "hyprland")
                onValueEdited: next => {
                    if (next === "hyprland")
                        root.inputOptionsManager.resetOption("workspaceAnimation")
                    else
                        root.set("workspaceAnimation", next)
                }
            }

            SettingsSlider {
                settings: root.settings
                title: "Window animation speed"
                icon: "timer"
                description: !root.animates ? "Choose how windows or workspaces move first (above)." : root.chosenCurve !== null && root.chosenCurve.type === "spring" ? "A spring takes its own time." : "How long it takes. Higher is slower."
                enabled: root.animates && (root.chosenCurve === null || root.chosenCurve.type !== "spring")
                value: root.shell("animationSpeed", 5) / 10
                minimum: 0.1
                maximum: 2
                stepSize: 0.1
                decimals: 1
                unit: " s"
                onValueEdited: next => {
                    root.set("animationSpeed", Math.round(next * 10))
                    animationStage.play()
                }
            }
        }

        SettingsMovedLink {
            settings: root.settings
            name: "The Island's own animations"
            verb: "are set in"
            page: "appearance"
            tab: "motion"
        }

        WindowTabEnd {
            page: root
            words: "Use my config for these movements"
            keys: ["windowAnimation", "workspaceAnimation", "animationSpeed"]
        }
    }

    // =================================
    // CURVES
    // =================================

    SettingsTabPane {
        tab: "curves"

        WindowPageStage { id: curveStage; page: root }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Choose a curve"
            icon: "wind"
            description: root.animates ? "How the movement starts and ends, for windows and workspaces as chosen on the first tab. A curve past the upper line overshoots." : "Choose how windows or workspaces move first (Quick choice tab)."
        }

        CurveTiles {
            visible: root.hasOptions
            enabled: root.animates
            settings: root.settings
            own: root.ownCurves
            value: root.shell("animationCurve", "dynoshell")
            onPicked: id => {
                root.set("animationCurve", id)
                curveStage.play()
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Own curves"
            icon: "compose"
            description: root.ownCurves.length === 0 ? "Draw one, or build a spring. It then stands with the others above and in every list of curves." : ""
        }

        Column {
            visible: root.hasOptions && root.ownCurves.length > 0
            width: parent.width

            Repeater {
                // By number, so that a curve being dragged is not built anew.
                model: root.ownCurves.length

                SettingsExpander {
                    id: curveRow

                    required property int index
                    readonly property var curve: root.ownCurves[index] || WindowAnimations.newCurve([], "bezier")

                    settings: root.settings
                    title: curveRow.curve.name
                    icon: "wind"
                    description: curveRow.curve.type === "spring"
                        ? "Spring, takes " + (WindowAnimations.milliseconds(curveRow.curve, 0) / 1000).toFixed(1) + " s"
                        : "Curve " + curveRow.curve.points.join(", ")
                    ownerDecides: true
                    expanded: root.openCurve === index
                    onToggled: open => root.openCurve = open ? index : -1

                    headerExtra: CurveGraph {
                        width: 54
                        height: 30
                        curve: curveRow.curve
                        ink: root.settings.popupColors.common.accent
                    }

                    Loader {
                        id: curveBody

                        width: parent.width
                        active: curveRow.expanded || curveBody.item !== null
                        sourceComponent: CurveEditor {
                            width: curveBody.width
                            settings: root.settings
                            curve: curveRow.curve
                            trySpeed: Math.max(4, root.shell("animationSpeed", 5))
                            onEdited: next => root.setCurves(root.ownCurves.map((c, i) => i === curveRow.index ? next : c))
                            onRemoveRequested: {
                                root.openCurve = -1
                                root.setCurves(root.ownCurves.filter((c, i) => i !== curveRow.index))
                            }
                        }
                    }
                }
            }
        }

        Row {
            visible: root.hasOptions
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "New curve"
                icon: "compose"
                enabled: root.ownCurves.length < WindowAnimations.MAX_CURVES
                onClicked: root.addCurve("bezier")
            }

            SettingsButton {
                settings: root.settings
                label: "New spring"
                icon: "repeat"
                enabled: root.ownCurves.length < WindowAnimations.MAX_CURVES
                onClicked: root.addCurve("spring")
            }
        }

        WindowTabEnd {
            page: root
            words: "Use my config for the curve"
            // The own curves stay: each has its own Remove (R75).
            keys: ["animationCurve"]
        }
    }

    // =================================
    // ONE BY ONE
    // =================================

    SettingsTabPane {
        tab: "each"

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "One by one"
            icon: "animation"
            description: "Each animation of Hyprland on its own. What is set here counts more than the quick choice."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            Repeater {
                model: root.hasOptions ? WindowAnimations.GROUPS : []

                SettingsExpander {
                    id: groupRow

                    required property var modelData
                    readonly property var leaves: WindowAnimations.leavesOf(modelData.id)
                    readonly property int chosen: leaves.filter(l => root.values.animations !== undefined && root.values.animations[l.id] !== undefined).length

                    settings: root.settings
                    title: modelData.heading
                    icon: modelData.icon
                    description: leaves.length + " animations" + (chosen > 0 ? ", " + chosen + " set here" : "")

                    Loader {
                        id: groupBody

                        width: parent.width
                        active: groupRow.expanded || groupBody.item !== null
                        sourceComponent: NestedRows {
                            width: groupBody.width
                            settings: root.settings

                            Repeater {
                                model: groupRow.leaves

                                AnimationRow {
                                    required property var modelData

                                    settings: root.settings
                                    manager: root.inputOptionsManager
                                    leaf: modelData
                                }
                            }
                        }
                    }
                }
            }
        }

        WindowTabEnd {
            page: root
            words: "Use my config for single animations"
            keys: ["animations"]
        }
    }
}
