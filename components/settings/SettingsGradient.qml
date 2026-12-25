import QtQuick
import QtQuick.Shapes
import "../theme/ThemeTints.js" as ThemeTints
import "../data/WindowPicture.js" as WindowPicture

// One colour or a gradient (R70), for the borders, shadows and glow of app
// windows: a row with a strip of the colours that folds out into ready-made
// gradients, one SettingsColour per colour, and the angle.
//
// `value` and what valueEdited gives are { colours: [ThemeTints.js texts],
// angle: 0..359 }.
SettingsExpander {
    id: root

    required property var value

    // What theme colours are made from (ThemeTints.js).
    property var context: ({ accent: String(root.colors.accent) })

    // Only one colour (Hyprland takes no gradient here).
    property bool single: false
    property bool tintable: false
    // Offers DynoShell's own shadow colour too.
    property bool likeShell: false
    property int mostColours: 10
    // What the row does, said before the names of the colours.
    property string hint: ""

    signal valueEdited(var nextValue)

    readonly property var stops: root.single ? root.value.colours.slice(0, 1) : root.value.colours
    readonly property string presetId: ThemeTints.gradientId(root.value)

    function hex(text) {
        return ThemeTints.hexOf(text, root.context) || "#000000"
    }

    function shade(text) {
        const c = Qt.color(root.hex(text))
        return Qt.rgba(c.r, c.g, c.b, ThemeTints.opacityOf(text, root.context))
    }

    function send(colours, angle) {
        root.valueEdited({ colours: colours, angle: angle })
    }

    function setColour(index, text) {
        root.send(root.stops.map((c, i) => i === index ? text : c), root.value.angle)
    }

    function removeColour(index) {
        root.send(root.stops.filter((c, i) => i !== index), root.value.angle)
    }

    function addColour() {
        root.send(root.stops.concat([ThemeTints.withPart(root.stops[root.stops.length - 1], "base", "theme-right")]),
            root.stops.length === 1 && root.value.angle === 0 ? 45 : root.value.angle)
    }

    icon: "palette"
    description: {
        const preset = ThemeTints.GRADIENTS.filter(g => g.id === root.presetId)[0]
        const named = preset ? preset.label
            : root.stops.length > 1 ? root.stops.length + " colours, " + root.value.angle + "°"
            : root.nameOf(root.stops[0])

        return (root.hint !== "" ? root.hint + " " : "") + "Now: " + named + "."
    }

    function nameOf(text) {
        const parts = ThemeTints.parseSpec(text)
        const theme = ThemeTints.THEME_COLOURS.filter(c => c.id === parts.base)[0]

        return (theme ? theme.label : parts.base === "dynoshell" ? "Same as DynoShell's shadow" : parts.base === "black" ? "Black" : parts.base === "white" ? "White" : parts.base)
            + (parts.tint < 100 ? ", " + parts.tint + " % tint" : "") + (parts.opacity < 100 ? ", " + parts.opacity + " % opaque" : "")
    }

    // A rounded bar in the given colours, at the given angle.
    component Strip: Item {
        id: strip

        required property var colours
        property real angle: 0

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                id: stripPath
                strokeWidth: -1
                fillGradient: LinearGradient {
                    readonly property var line: WindowPicture.gradientLine(strip.width, strip.height, strip.angle)
                    x1: line.x1; y1: line.y1; x2: line.x2; y2: line.y2
                    stops: strip.stopObjects
                }
                PathRectangle { width: strip.width; height: strip.height; radius: Math.min(8, strip.height / 2) }
            }
        }

        property var stopObjects: []

        function rebuild() {
            const old = strip.stopObjects
            const list = strip.colours
            strip.stopObjects = list.map((c, i) => stopMaker.createObject(strip, { position: list.length === 1 ? 0 : i / (list.length - 1), color: c }))
            old.forEach(s => s.destroy())
        }

        onColoursChanged: strip.rebuild()
        Component.onCompleted: strip.rebuild()
    }

    Component {
        id: stopMaker
        GradientStop {}
    }

    headerExtra: Rectangle {
        width: 56
        height: 22
        radius: 8
        color: root.settings.isDarkAppearance ? "#8A8F98" : "#D5D8DE"
        border.width: 1
        border.color: root.colors.outlineVariant

        Strip {
            anchors.fill: parent
            anchors.margins: 1
            colours: root.stops.map(root.shade)
            angle: root.value.angle
        }
    }

    // Built when it is first opened: the page has many of these.
    Loader {
        id: choices

        width: parent.width
        active: root.expanded || choices.item !== null

        sourceComponent: Column {
            width: choices.width
            spacing: 10

            Flow {
                id: presets

                width: parent.width
                spacing: 8
                visible: !root.single

                Repeater {
                    model: ThemeTints.GRADIENTS

                    Rectangle {
                        id: preset

                        required property var modelData
                        readonly property bool selected: root.presetId === modelData.id

                        width: 104
                        height: 50
                        radius: 10
                        color: presetArea.containsMouse || preset.activeFocus ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover) : root.colors.surfaceContainerHigh
                        border.width: selected || preset.activeFocus ? 2 : 0
                        border.color: root.colors.accent

                        activeFocusOnTab: true
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData.label
                        Accessible.checked: selected

                        function pick() {
                            root.send(preset.modelData.colours.slice(), preset.modelData.angle)
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                preset.pick()
                                event.accepted = true
                            }
                        }

                        Strip {
                            x: 8
                            y: 8
                            width: parent.width - 16
                            height: 16
                            colours: preset.modelData.colours.map(root.shade)
                            angle: preset.modelData.angle
                        }

                        Text {
                            x: 8
                            y: 29
                            width: parent.width - 16
                            textFormat: Text.PlainText
                            text: preset.modelData.label
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            color: root.colors.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: root.settings.textSize(9)
                        }

                        MouseArea {
                            id: presetArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: preset.pick()
                        }
                    }
                }
            }

            // By number, so that a colour being dragged is not built anew.
            Repeater {
                model: root.stops.length

                Item {
                    id: stop

                    required property int index

                    width: choices.width
                    height: stopColour.height

                    SettingsColour {
                        id: stopColour

                        width: parent.width - (removeButton.visible ? removeButton.width + 8 : 0)
                        settings: root.settings
                        title: root.stops.length > 1 ? "Colour " + (stop.index + 1) : "Colour"
                        icon: ""
                        value: root.stops[stop.index] || "black"
                        context: root.context
                        tintable: root.tintable
                        seeThrough: true
                        likeShell: root.likeShell
                        expanded: root.single || root.stops.length === 1
                        onValueEdited: next => root.setColour(stop.index, next)
                    }

                    SettingsIconButton {
                        id: removeButton

                        visible: root.stops.length > 1
                        x: parent.width - width
                        y: 9
                        settings: root.settings
                        icon: "trash"
                        label: "Remove this colour"
                        danger: true
                        onClicked: root.removeColour(stop.index)
                    }
                }
            }

            Row {
                spacing: 8
                visible: !root.single

                SettingsButton {
                    settings: root.settings
                    label: "Add a colour"
                    icon: "palette"
                    enabled: root.stops.length < root.mostColours
                    onClicked: root.addColour()
                }

                SettingsButton {
                    visible: root.stops.length > 1
                    settings: root.settings
                    label: "Reverse"
                    icon: "swap"
                    onClicked: root.send(root.stops.slice().reverse(), root.value.angle)
                }
            }

            SettingsSlider {
                visible: !root.single && root.stops.length > 1
                settings: root.settings
                title: "Angle of the gradient"
                value: root.value.angle
                minimum: 0
                maximum: 359
                unit: "°"
                onValueEdited: next => root.send(root.stops, Math.round(next))
            }
        }
    }
}
