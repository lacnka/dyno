import QtQuick
import "../layout"
import QtQuick.Shapes
import "../data/ColourFilters.js" as ColourFilters

// The picture at the top of each Accessibility tab (R53). It shows what the
// settings do and acts a change out once, then rests: nothing moves while
// the page is only looked at. With motion turned off play() only redraws.
//
//   vision   a small window whose text follows Larger text / Bold text, the
//            cursor at its size and the zoom lens at its zoom
//   colour   the same six colours before and after the colour filter
//   hearing  the Island flashing its edge, and the balance between speakers
//   motor    a held key typing at the repeat rate after the repeat delay
//   motion   a card moving (or only fading, with reduced motion)
Rectangle {
    id: root

    required property var settings

    property string mode: "vision"

    // What the settings say now.
    property real textScale: 1
    property bool boldText: false
    property bool highContrast: false
    property real cursorScale: 1
    property real zoom: 1
    property string filter: "off"
    property bool flash: false
    property real balance: 0
    property int repeatRate: 25
    property int repeatDelay: 600
    property bool reducedMotion: false

    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: root.settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color accent: root.colors.accent
    readonly property color faint: root.settings.isDarkAppearance ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)

    width: parent ? parent.width : 400
    height: 150
    radius: 18
    clip: true

    // The shared backdrop (R56) paints the face; the border stays on top.
    color: "transparent"
    border.width: 1
    border.color: root.colors.outlineVariant

    StageBackdrop {
        z: -1
        anchors.fill: parent
        settings: root.settings
        radius: root.radius
    }

    // Animated values; all at rest are 0 (or 1).
    property real lens: 0
    property real afterShow: 1
    property real edge: 0
    property real wave: 0
    property int typed: 0
    property real held: 0
    property real slide: 0
    property real fade: 1

    function stopScenes() {
        lensScene.stop(); colourScene.stop(); hearingScene.stop(); motorScene.stop(); motionScene.stop()
    }

    function play() {
        root.stopScenes()
        typing.stop()
        root.lens = 0; root.edge = 0; root.wave = 0; root.typed = 0; root.held = 0; root.slide = 0; root.fade = 1
        root.afterShow = 1

        if (!root.motionOn || !root.visible)
            return

        if (root.mode === "vision")
            lensScene.start()
        else if (root.mode === "colour")
            colourScene.start()
        else if (root.mode === "hearing")
            hearingScene.start()
        else if (root.mode === "motor")
            motorScene.start()
        else
            motionScene.start()
    }

    SequentialAnimation {
        id: lensScene
        NumberAnimation { target: root; property: "lens"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 900 }
        NumberAnimation { target: root; property: "lens"; to: 0; duration: 300; easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: colourScene
        PropertyAction { target: root; property: "afterShow"; value: 0 }
        PauseAnimation { duration: 150 }
        NumberAnimation { target: root; property: "afterShow"; to: 1; duration: 450; easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: hearingScene
        ParallelAnimation {
            NumberAnimation { target: root; property: "wave"; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
            SequentialAnimation {
                loops: 2
                NumberAnimation { target: root; property: "edge"; to: 1; duration: 140; easing.type: Easing.OutCubic }
                NumberAnimation { target: root; property: "edge"; to: 0; duration: 320; easing.type: Easing.OutCubic }
            }
        }
        PropertyAction { target: root; property: "wave"; value: 0 }
    }

    SequentialAnimation {
        id: motorScene
        NumberAnimation { target: root; property: "held"; from: 0; to: 1; duration: 120 }
        PropertyAction { target: root; property: "typed"; value: 1 }
        PauseAnimation { duration: Math.max(100, root.repeatDelay) }
        ScriptAction { script: typing.start() }
        PauseAnimation { duration: 1200 }
        ScriptAction { script: typing.stop() }
        NumberAnimation { target: root; property: "held"; to: 0; duration: 160 }
    }

    // The repeated characters while the key is held (stops by itself).
    Timer {
        id: typing
        interval: Math.max(10, Math.round(1000 / Math.max(1, root.repeatRate)))
        repeat: true
        onTriggered: root.typed = Math.min(40, root.typed + 1)
    }

    SequentialAnimation {
        id: motionScene
        PropertyAction { target: root; property: "slide"; value: root.reducedMotion ? 1 : 0 }
        PropertyAction { target: root; property: "fade"; value: root.reducedMotion ? 0 : 1 }
        NumberAnimation { target: root; property: root.reducedMotion ? "fade" : "slide"; to: 1; duration: root.reducedMotion ? 300 : 650; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 700 }
        PropertyAction { target: root; property: "slide"; value: 0 }
        PropertyAction { target: root; property: "fade"; value: 1 }
    }

    // =================================
    // VISION
    // =================================

    Item {
        anchors.fill: parent
        visible: root.mode === "vision"

        // A small window with a title and two lines of text.
        Rectangle {
            id: sampleWindow
            x: 22
            y: 18
            width: parent.width * 0.58
            height: parent.height - 36
            radius: 12
            color: root.colors.surface
            border.width: root.highContrast ? 2 : 1
            border.color: root.highContrast ? root.colors.text : root.colors.outlineVariant

            Column {
                x: 14
                y: 12
                width: parent.width - 28
                spacing: 4

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: "Settings"
                    color: root.colors.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: Math.round(14 * root.textScale)
                    font.weight: root.boldText ? Font.Bold : Font.DemiBold
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: "Text that is easy to read, at the size you choose."
                    color: root.highContrast ? root.colors.text : root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: Math.round(11 * root.textScale)
                    font.weight: root.boldText ? Font.Medium : Font.Normal
                }
            }

            // The cursor at its size.
            Shape {
                x: parent.width - 40
                y: parent.height - 44
                width: 12 * root.cursorScale
                height: 18 * root.cursorScale
                scale: Math.min(1.8, Math.max(0.6, root.cursorScale))
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: root.settings.isDarkAppearance ? "#ffffff" : "#111111"
                    strokeColor: root.settings.isDarkAppearance ? "#111111" : "#ffffff"
                    strokeWidth: 1
                    startX: 0; startY: 0
                    PathLine { x: 0; y: 16 }
                    PathLine { x: 4; y: 12 }
                    PathLine { x: 7; y: 18 }
                    PathLine { x: 9; y: 17 }
                    PathLine { x: 6; y: 11 }
                    PathLine { x: 11; y: 11 }
                    PathLine { x: 0; y: 0 }
                }
            }
        }

        // The zoom lens: bigger with a bigger zoom.
        Rectangle {
            readonly property real size: 44 + Math.min(4, root.zoom - 1) * 12
            width: size
            height: size
            radius: size / 2
            x: sampleWindow.x + sampleWindow.width + (parent.width - sampleWindow.x - sampleWindow.width - size) / 2
            y: (parent.height - size) / 2
            color: root.faint
            border.width: 3
            border.color: root.accent
            scale: 1 + root.lens * 0.12

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: root.zoom > 1.01 ? "×" + (Math.round(root.zoom * 100) / 100) : "×1"
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
    }

    // =================================
    // COLOUR
    // =================================

    Item {
        id: colourPane

        anchors.fill: parent
        visible: root.mode === "colour"

        readonly property var swatches: ["#e53935", "#fb8c00", "#fdd835", "#43a047", "#1e88e5", "#8e24aa"]

        Column {
            x: 22
            y: 18
            width: parent.width - 44 - 34
            spacing: 10

            Repeater {
                model: [{ label: "Before", after: false }, { label: "After", after: true }]

                Row {
                    id: swatchRow

                    required property var modelData

                    width: parent.width
                    spacing: 10
                    opacity: swatchRow.modelData.after ? root.afterShow : 1

                    Text {
                        width: 54
                        height: 44
                        verticalAlignment: Text.AlignVCenter
                        textFormat: Text.PlainText
                        text: swatchRow.modelData.label
                        color: root.colors.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    Repeater {
                        model: 6

                        Rectangle {
                            required property int index

                            width: (swatchRow.width - 54 - 60) / 6
                            height: 44
                            radius: 10
                            color: swatchRow.modelData.after
                                ? ColourFilters.hex(root.filter, colourPane.swatches[index])
                                : colourPane.swatches[index]
                        }
                    }
                }
            }
        }
    }

    // =================================
    // HEARING
    // =================================

    Item {
        anchors.fill: parent
        visible: root.mode === "hearing"

        // The Island, with its edge flashing.
        Rectangle {
            x: (parent.width - width) / 2
            y: 22
            width: 150
            height: 34
            radius: 17
            color: root.settings.isDarkAppearance ? "#000000" : "#1a1a1a"
            border.width: 3
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.edge)

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: root.flash ? "New message" : "12:59"
                color: "#ffffff"
                font.family: root.settings.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }

        // Two speakers; the louder side is bigger.
        Repeater {
            model: [-1, 1]

            Item {
                id: speaker

                required property real modelData

                readonly property real heard: Math.max(0, Math.min(1, 1 + speaker.modelData * root.balance))
                // A silent side is still drawn.
                readonly property real level: Math.max(0.15, speaker.heard)

                x: speaker.modelData < 0 ? parent.width * 0.22 - 30 : parent.width * 0.78 - 30
                y: 70
                width: 60
                height: 64

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 6
                    width: 26 + 16 * speaker.level
                    height: width
                    radius: width / 2
                    color: root.faint
                    border.width: 2
                    border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.4 + 0.6 * speaker.level)

                    // A ring that spreads out when played.
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width * (1 + root.wave * 0.8 * speaker.level)
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: root.accent
                        opacity: root.wave > 0 ? (1 - root.wave) * speaker.level : 0
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    textFormat: Text.PlainText
                    text: (speaker.modelData < 0 ? "L " : "R ") + Math.round(speaker.heard * 100) + "%"
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: 10
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    // =================================
    // MOTOR
    // =================================

    Item {
        anchors.fill: parent
        visible: root.mode === "motor"

        // The held key.
        Rectangle {
            id: key
            x: 30
            y: (parent.height - height) / 2 + root.held * 3
            width: 56
            height: 56
            radius: 12
            color: root.held > 0 ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.25 + 0.35 * root.held) : root.faint
            border.width: 1
            border.color: root.colors.outline

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: "A"
                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
        }

        // The text field the key types into.
        Rectangle {
            x: key.x + key.width + 24
            y: (parent.height - height) / 2
            width: parent.width - x - 24
            height: 40
            radius: 10
            color: root.colors.surface
            border.width: 1
            border.color: root.colors.outlineVariant
            clip: true

            Text {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                horizontalAlignment: Text.AlignRight
                textFormat: Text.PlainText
                text: root.typed > 0 ? "a".repeat(root.typed) : "Hold a key…"
                color: root.typed > 0 ? root.colors.text : root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: 14
                elide: Text.ElideLeft
            }
        }

        Text {
            x: key.x + key.width + 24
            y: parent.height - 30
            textFormat: Text.PlainText
            text: "Starts after " + root.repeatDelay + " ms · " + root.repeatRate + " per second"
            color: root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 10
            font.features: { "tnum": 1 }
        }
    }

    // =================================
    // MOTION
    // =================================

    Item {
        anchors.fill: parent
        visible: root.mode === "motion"

        Rectangle {
            x: 30 + (parent.width - 60 - width) * root.slide
            y: (parent.height - height) / 2
            width: 92
            height: 60
            radius: 14
            color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)
            opacity: root.fade

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: root.reducedMotion ? "Fades" : "Moves"
                color: root.colors.textOnAccent
                font.family: root.settings.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }

    // Play: acts the current settings out once.
    Rectangle {
        visible: root.motionOn
        width: 28
        height: 28
        radius: 14
        x: root.width - width - 12
        y: root.height - height - 12
        color: playArea.containsMouse ? root.colors.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)

        AdaptiveIcon {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 1
            width: 12
            height: 12
            settings: root.settings
            source: root.settings.controlCentreAssetIconSource("play")
            tintColor: root.colors.textOnAccent
        }

        MouseArea {
            id: playArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play()
        }
    }

    // A change acts itself out once (several changes at once play once).
    Timer {
        id: changed
        interval: 0
        onTriggered: root.play()
    }

    onTextScaleChanged: changed.restart()
    onBoldTextChanged: changed.restart()
    onZoomChanged: changed.restart()
    onFilterChanged: changed.restart()
    onFlashChanged: changed.restart()
    onBalanceChanged: changed.restart()
    onRepeatRateChanged: changed.restart()
    onRepeatDelayChanged: changed.restart()
    onReducedMotionChanged: changed.restart()
}
