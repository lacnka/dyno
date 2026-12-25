import QtQuick
import QtQuick.Shapes

// A grouped list of sounds, as on a phone (R66): a small heading over each
// group, then a rounded card of rows. Each row has a round play button
// (a square while it plays), the name, a short line and a tick on the
// chosen one. A click on the row picks the sound; the play button only
// plays or stops it. The page decides what a pick means.
Column {
    id: root

    required property var settings

    // [{ id, label, items: [{ id, name, blurb }] }], e.g. Ringtones.ringtonesByMood().
    property var groups: []

    // The tone a row stands for, from its item: a function (item) -> string.
    property var toneOf: item => item.id

    // The chosen tone (gets the tick) and the one playing now (a stop button).
    property string chosen: ""
    property string playing: ""

    // Rows are named namePrefix + item id, for tests.
    property string namePrefix: "sound-"

    // What to say when the groups are empty (a search found nothing).
    property string emptyText: "Nothing found."

    signal picked(string tone, var item)
    signal playToggled(string tone)

    // Draws its own cards. The title is what Settings search lands on.
    readonly property bool boxedByItself: true
    property string title: ""

    readonly property var colors: root.settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 6

    Text {
        visible: root.groups.length === 0
        width: parent.width
        topPadding: 8
        bottomPadding: 8
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.emptyText
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
    }

    Repeater {
        model: root.groups

        Column {
            id: group

            required property var modelData
            required property int index

            width: root.width
            spacing: 6

            Text {
                objectName: "soundGroup-" + group.modelData.id
                x: 14
                topPadding: group.index === 0 ? 0 : 10
                textFormat: Text.PlainText
                text: group.modelData.label.toUpperCase()
                color: root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(10)
                font.weight: Font.DemiBold
                font.letterSpacing: root.settings.textSize(10) * 0.06
            }

            Rectangle {
                width: root.width
                height: rows.height
                radius: 14
                color: root.colors.surfaceContainer
                border.width: 1
                border.color: root.colors.outlineVariant
                clip: true

                Column {
                    id: rows

                    width: parent.width

                    Repeater {
                        model: group.modelData.items

                        Item {
                            id: row

                            required property var modelData
                            required property int index

                            readonly property string tone: root.toneOf(modelData)
                            readonly property bool isChosen: tone === root.chosen
                            readonly property bool isPlaying: tone === root.playing

                            // For tests.
                            function pick() { root.picked(row.tone, row.modelData) }
                            function togglePlay() { root.playToggled(row.tone) }

                            objectName: root.namePrefix + modelData.id
                            width: rows.width
                            height: Math.max(row.modelData.blurb ? 52 : 44, words.implicitHeight + 18)

                            Rectangle {
                                anchors.fill: parent
                                color: rowHover.hovered ? root.colors.hover : "transparent"
                            }

                            // A thin line between rows, from where the text starts.
                            Rectangle {
                                visible: row.index > 0
                                x: words.x
                                width: parent.width - x
                                height: 1
                                color: root.colors.outlineVariant
                            }

                            // Play / stop.
                            Rectangle {
                                id: playButton

                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 30
                                radius: 15
                                color: row.isPlaying ? root.colors.accent
                                    : playHover.hovered ? root.colors.hover
                                    : Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.14)

                                // A triangle, nudged right so it looks centred.
                                Shape {
                                    visible: !row.isPlaying
                                    anchors.centerIn: parent
                                    anchors.horizontalCenterOffset: 1
                                    width: 10
                                    height: 12
                                    preferredRendererType: Shape.CurveRenderer

                                    ShapePath {
                                        strokeWidth: 0
                                        fillColor: root.colors.accent
                                        startX: 0; startY: 0
                                        PathLine { x: 10; y: 6 }
                                        PathLine { x: 0; y: 12 }
                                        PathLine { x: 0; y: 0 }
                                    }
                                }

                                Rectangle {
                                    visible: row.isPlaying
                                    anchors.centerIn: parent
                                    width: 10
                                    height: 10
                                    radius: 2
                                    color: root.colors.textOnAccent
                                }

                                HoverHandler { id: playHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: row.togglePlay() }
                            }

                            Column {
                                id: words

                                x: playButton.x + playButton.width + 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: tick.x - x - 10
                                spacing: 2

                                Text {
                                    width: parent.width
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    text: row.modelData.name
                                    color: row.isChosen ? root.colors.accent : root.colors.text
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: root.settings.textSize(12)
                                    font.weight: row.isChosen ? Font.DemiBold : Font.Medium
                                }

                                Text {
                                    visible: text !== ""
                                    width: parent.width
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    text: row.modelData.blurb || ""
                                    color: root.colors.secondaryText
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: root.settings.textSize(10)
                                }
                            }

                            // The tick on the chosen one.
                            Shape {
                                id: tick

                                x: parent.width - width - 16
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 11
                                visible: row.isChosen
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeWidth: 2
                                    strokeColor: root.colors.accent
                                    fillColor: "transparent"
                                    capStyle: ShapePath.RoundCap
                                    joinStyle: ShapePath.RoundJoin
                                    startX: 1; startY: 6
                                    PathLine { x: 5; y: 10 }
                                    PathLine { x: 13; y: 1 }
                                }
                            }

                            HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                // The play button has its own tap.
                                onTapped: eventPoint => {
                                    const p = eventPoint.position
                                    if (p.x > playButton.x + playButton.width + 4)
                                        row.pick()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
