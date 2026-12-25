import QtQuick
import QtQuick.Shapes
import "../data/PointerTools.js" as PointerTools

// The installed cursor themes as cards, each with the theme's own arrow
// (read from its XCursor file, painted once). A Hyprcursor-only theme, or one
// whose arrow could not be read, shows a plain arrow. A click picks the
// theme; the first card goes back to the session's own theme.
Column {
    id: root

    required property var settings

    // [{ name, kind }] and { name: { width, height, runs } }.
    property var themes: []
    property var previews: ({})

    // The chosen theme ("" = the session's own).
    property string current: ""
    property string sessionTheme: ""

    signal picked(string name)

    // Draws its own boxes; search skips the theme names.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 8

    readonly property int columns: Math.max(2, Math.floor((root.width + 8) / 120))
    readonly property real cardWidth: (root.width - (root.columns - 1) * 8) / root.columns

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: [{ name: "", kind: "session" }].concat(root.themes)

            delegate: Rectangle {
                id: card

                required property var modelData
                required property int index

                readonly property bool selected: card.modelData.name === root.current
                readonly property var preview: card.modelData.name !== "" ? root.previews[card.modelData.name] : undefined

                width: root.cardWidth
                height: 96
                radius: 14

                color: card.selected
                    ? Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.16)
                    : hover.containsMouse ? root.colors.hover : root.colors.surfaceContainer
                border.width: card.selected ? 2 : 1
                border.color: card.selected ? root.colors.accent : root.colors.outlineVariant

                Behavior on color {
                    enabled: root.settings.motion.global.motionEnabled
                    ColorAnimation { duration: 140 }
                }

                // The theme's own arrow, painted once.
                Canvas {
                    id: picture

                    visible: card.preview !== undefined
                    width: 40
                    height: 40
                    x: (card.width - width) / 2
                    y: 12

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()

                        const p = card.preview

                        if (!p)
                            return

                        const s = Math.min(1.25, 40 / Math.max(p.width, p.height))

                        ctx.scale(s, s)

                        for (const r of p.runs) {
                            ctx.fillStyle = r.color
                            ctx.fillRect(r.x, r.y, r.w, 1)
                        }
                    }

                    Connections {
                        target: card
                        function onPreviewChanged() { picture.requestPaint() }
                    }
                }

                // A plain arrow when there is no picture.
                Shape {
                    visible: card.preview === undefined
                    x: (card.width - 18) / 2
                    y: 16
                    width: 18
                    height: 28
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: card.modelData.kind === "session" ? root.colors.accent : root.colors.text
                        strokeColor: card.modelData.kind === "session" ? root.colors.accent : root.colors.surface
                        strokeWidth: 1.4
                        joinStyle: ShapePath.RoundJoin
                        startX: 1.5; startY: 1.5
                        PathLine { x: 1.5; y: 23 }
                        PathLine { x: 7; y: 18 }
                        PathLine { x: 11; y: 27 }
                        PathLine { x: 14.6; y: 25.4 }
                        PathLine { x: 10.8; y: 16.6 }
                        PathLine { x: 17.6; y: 16.6 }
                        PathLine { x: 1.5; y: 1.5 }
                    }
                }

                Text {
                    x: 8
                    y: 60
                    width: card.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: card.modelData.kind === "session"
                        ? "Session default"
                        : PointerTools.themeLabel(card.modelData.name)
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: card.selected ? Font.DemiBold : Font.Normal
                }

                Text {
                    x: 8
                    y: 76
                    width: card.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: card.modelData.kind === "session"
                        ? (root.sessionTheme !== "" ? root.sessionTheme : "from your login")
                        : card.modelData.kind === "hyprcursor" ? "Hyprcursor"
                        : card.modelData.kind === "both" ? "Hyprcursor + XCursor" : "XCursor"
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(9)
                    font.weight: root.settings.normalFontWeight
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(card.modelData.name)
                }
            }
        }
    }
}
