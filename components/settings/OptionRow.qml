import QtQuick
import "../data/WindowOptions.js" as WindowOptions

// One row of a table like WindowOptions.js or WindowRules.js (R70): the
// control that fits its type, and a button that takes the choice back once
// something was chosen. The owner says what it shows and keeps what is edited.
// Dimmed while the row does nothing.
Item {
    id: root

    required property var settings
    // One row of the table.
    required property var option
    required property var now

    property bool changed: false
    property bool usable: true
    property string note: ""
    // What the button that takes the choice back says.
    property string undoWords: "Use my config"

    // What Hyprland says about its options (limits), and what theme colours
    // are made from.
    property var info: null
    property var context: ({})

    signal edited(var next)
    signal undone()

    // A slider goes further than usual for a value past its end. That end
    // stays while the value comes back, or it would run away under the pointer.
    property var most: root.now
    property var least: root.now

    onNowChanged: {
        if (typeof root.now !== "number")
            return

        root.most = typeof root.most === "number" ? Math.max(root.most, root.now) : root.now
        root.least = typeof root.least === "number" ? Math.min(root.least, root.now) : root.now
    }

    // The control itself, for tests.
    readonly property alias control: loader.item

    width: parent ? parent.width : 400
    implicitHeight: loader.height
    height: implicitHeight

    Loader {
        id: loader

        width: root.width - 36
        enabled: root.usable

        sourceComponent: root.option.type === "bool" ? toggle
            : root.option.type === "text" ? field
            : root.option.type === "colour" ? colour
            : root.option.type === "colours" ? gradient
            : root.option.choices ? choice
            : slider
    }

    // The same place on every row, so the switches and sliders line up.
    SettingsIconButton {
        visible: root.changed
        x: root.width - width
        y: Math.min(9, (root.height - height) / 2)
        settings: root.settings
        icon: "reset"
        label: root.undoWords
        onClicked: root.undone()
    }

    Component {
        id: toggle

        SettingsToggle {
            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            value: root.now === true
            onValueEdited: next => root.edited(next)
        }
    }

    Component {
        id: slider

        SettingsSlider {
            // 0..1 values are shown as 0..100 %.
            readonly property real times: root.option.percent ? 100 : 1

            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            value: Number(root.now) * times
            minimum: WindowOptions.sliderMin(root.option, root.info, root.least) * times
            maximum: WindowOptions.sliderMax(root.option, root.info, root.most) * times
            stepSize: (root.option.step || 1) * times
            decimals: root.option.percent || !root.option.step || root.option.step >= 1 ? 0 : root.option.decimals || (root.option.step < 0.1 ? 2 : 1)
            unit: root.option.percent ? " %" : root.option.unit || ""
            onValueEdited: next => root.edited(next / times)
        }
    }

    Component {
        id: choice

        SettingsChoice {
            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            options: WindowOptions.choicesOf(root.option, root.info, root.now)
            value: String(root.now)
            onValueEdited: next => root.edited(root.option.type === "int" ? Number(next) : next)
        }
    }

    Component {
        id: field

        SettingsTextField {
            id: textField

            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            placeholder: root.option.placeholder || ""
            maximumLength: root.option.maxLength
            value: String(root.now)
            onValueChanged: textField.problem = ""
            onValueEdited: next => {
                const fits = WindowOptions.clean(root.option, next) !== undefined

                textField.problem = fits ? "" : root.option.problem
                if (fits)
                    root.edited(next)
            }
        }
    }

    Component {
        id: colour

        SettingsColour {
            settings: root.settings
            title: root.option.title
            hint: root.note
            value: root.now || "white"
            context: root.context
            seeThrough: true
            onValueEdited: next => root.edited(next)
        }
    }

    Component {
        id: gradient

        SettingsGradient {
            settings: root.settings
            title: root.option.title
            hint: root.note
            value: root.now
            context: root.context
            single: !WindowOptions.takesGradient(root.option, root.info)
            tintable: root.option.tint === true
            likeShell: root.option.shell === true
            onValueEdited: next => root.edited(next)
        }
    }
}
