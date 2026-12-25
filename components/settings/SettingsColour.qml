import QtQuick
import "../theme/ThemeTints.js" as ThemeTints

// One colour (R70): a row with a swatch that folds out into the choices. The
// colour can follow the theme, be black or white, or be any own colour from a
// colour field, a hue bar or its #RRGGBB text; with `tintable` a slider mixes
// it with black and with `seeThrough` one sets its opacity.
//
// `value` and what valueEdited gives are the texts of ThemeTints.js
// ("theme~60/80").
SettingsExpander {
    id: root

    required property string value

    // What theme colours are made from (ThemeTints.js).
    property var context: ({ accent: String(root.colors.accent) })

    property bool tintable: false
    property bool seeThrough: false
    // Offers DynoShell's own shadow colour too.
    property bool likeShell: false
    // What the row does, said before the name of the colour.
    property string hint: ""

    signal valueEdited(string nextValue)

    readonly property var parts: ThemeTints.parseSpec(root.value) || ({ base: "black", tint: 100, opacity: 100 })
    readonly property bool custom: root.parts.base.charAt(0) === "#"
    readonly property color shownColour: ThemeTints.hexOf(root.value, root.context) || "#000000"
    readonly property real shownOpacity: ThemeTints.opacityOf(root.value, root.context)

    readonly property var sources: ThemeTints.THEME_COLOURS.concat(
        [{ id: "black", label: "Black" }, { id: "white", label: "White" }],
        root.likeShell ? [{ id: "dynoshell", label: "Same as DynoShell's shadow" }] : [],
        [{ id: "custom", label: "Own colour" }])

    readonly property string sourceLabel: {
        const id = root.custom ? "custom" : root.parts.base
        const found = root.sources.filter(s => s.id === id)[0]
        return found ? found.label : ""
    }

    // The last own colour, so that trying a theme colour does not lose it.
    property string lastCustom: ""

    function keepCustom() {
        if (root.parts.base.charAt(0) === "#")
            root.lastCustom = root.parts.base
    }

    onPartsChanged: root.keepCustom()
    Component.onCompleted: root.keepCustom()

    function edit(part, next) {
        const text = ThemeTints.withPart(root.value, part, next)

        if (text !== root.value)
            root.valueEdited(text)
    }

    // Another colour, as strong and as see-through as the one before.
    function choose(id) {
        const next = ThemeTints.withBase(root.value, id === "custom" ? root.lastCustom || "own" : id, root.context)

        if (next !== root.value)
            root.valueEdited(next)
    }

    icon: "palette"
    description: (root.hint !== "" ? root.hint + " " : "") + root.sourceLabel + (root.custom ? " " + root.parts.base : "")
        + (root.tintable && root.parts.base !== "black" && root.parts.base !== "dynoshell" ? ", " + root.parts.tint + " % tint" : "")
        + (root.seeThrough ? ", " + Math.round(root.shownOpacity * 100) + " % opaque" : "")

    headerExtra: Rectangle {
        width: 40
        height: 22
        radius: 8
        color: root.settings.isDarkAppearance ? "#8A8F98" : "#D5D8DE"
        border.width: 1
        border.color: root.colors.outlineVariant

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 7
            color: root.shownColour
            opacity: root.shownOpacity
        }
    }

    // Built when it is first opened: a page can have many colours.
    Loader {
        id: choices

        width: parent.width
        active: root.expanded || choices.item !== null

        sourceComponent: Column {
            width: choices.width
            spacing: 10

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: root.sources

                    Rectangle {
                        id: source

                        required property var modelData

                        readonly property bool own: modelData.id === "custom"
                        readonly property bool selected: own ? root.custom : root.parts.base === modelData.id

                        width: sourceRow.implicitWidth + 22
                        height: 32
                        radius: 10
                        color: selected ? root.colors.accentContainer
                            : sourceArea.containsMouse ? Qt.tint(root.colors.surfaceContainerHigh, root.colors.hover)
                            : root.colors.surfaceContainerHigh

                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData.label
                        Accessible.checked: selected

                        Row {
                            id: sourceRow
                            anchors.centerIn: parent
                            spacing: 7

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                radius: 7
                                border.width: 1
                                border.color: root.colors.outlineVariant
                                color: (source.own ? root.lastCustom : ThemeTints.hexOf(source.modelData.id, root.context)) || "transparent"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: source.modelData.label
                                color: source.selected ? root.colors.textOnAccentContainer : root.colors.text
                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(11)
                                font.weight: source.selected ? Font.Medium : Font.Normal
                            }
                        }

                        MouseArea {
                            id: sourceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.choose(source.modelData.id)
                        }
                    }
                }
            }

            ColourField {
                visible: root.custom
                width: parent.width
                settings: root.settings
                colour: root.custom ? root.parts.base : "#000000"
                onColourEdited: next => root.edit("base", next)
            }

            SettingsTextField {
                id: hexField

                visible: root.custom
                settings: root.settings
                title: "Colour code"
                placeholder: "#4F8CFF"
                maximumLength: 7
                value: root.custom ? root.parts.base : ""
                onValueChanged: hexField.problem = ""
                onValueEdited: next => {
                    const text = String(next).trim()
                    const hex = (text.charAt(0) === "#" ? text : "#" + text).toUpperCase()

                    hexField.problem = /^#[0-9A-F]{6}$/.test(hex) ? "" : "Use six hexadecimal digits, for example #FF6F61."
                    if (hexField.problem === "")
                        root.edit("base", hex)
                }
            }

            SettingsSlider {
                visible: root.tintable && root.parts.base !== "black" && root.parts.base !== "dynoshell"
                settings: root.settings
                title: "Tint strength"
                description: "0 % is black, 100 % the full colour."
                value: root.parts.tint
                minimum: 0
                maximum: 100
                unit: " %"
                onValueEdited: next => root.edit("tint", next)
            }

            SettingsSlider {
                visible: root.seeThrough
                settings: root.settings
                title: "Colour opacity"
                description: root.parts.base === "dynoshell" ? "Of the shadow's own: 100 % is as strong as DynoShell's." : ""
                value: root.parts.opacity
                minimum: 0
                maximum: 100
                unit: " %"
                onValueEdited: next => root.edit("opacity", next)
            }
        }
    }
}
