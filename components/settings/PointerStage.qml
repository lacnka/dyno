import QtQuick
import "../layout"
import QtQuick.Shapes

// The picture at the top of the Mouse & Touchpad tabs: a mouse or a
// touchpad on the left, a small screen on the right. play("scroll"),
// play("swipe-left"), ... acts the setting out once and then everything
// rests: nothing moves while the page is only looked at, so an open page
// costs nothing. With motion turned off in Settings, play() does nothing.
//
// The Test tab uses the mouse alone: `pressed` lights the buttons that are
// held, `wheelTicks` turns the wheel stripes.
Rectangle {
    id: root

    required property var settings

    // "mouse" or "touchpad".
    property string mode: "mouse"

    // Show the small screen beside the device.
    property bool showScreen: true

    // What the settings say now (the picture follows them).
    property int fingers: 3
    property bool leftHanded: false
    property bool naturalScroll: false
    property real speed: 0                 // -1..1
    property real cursorScale: 1           // the cursor's size against 24 px

    // The chosen theme's arrow ({ width, height, runs } from PointerTools),
    // drawn in place of the plain arrow; undefined for the plain one.
    property var cursorPicture: undefined

    // Show the fingers faintly at rest (the Gestures tab), so the picture
    // says how many fingers are used before anything is played.
    property bool restFingers: false

    // Test tab: { left, middle, right, back, forward } held now.
    property var pressed: ({})
    property real wheelTicks: 0

    // One line under the picture, e.g. what was just played.
    property string caption: ""

    // The scene the round Play button shows ("" hides the button).
    property string replayScene: ""

    // Draws its own box; search skips it (it repeats names of rows below).
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common
    readonly property bool motionOn: root.settings.motion.global.motionEnabled
    readonly property color accent: root.colors.accent
    readonly property color device: root.settings.isDarkAppearance ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)
    readonly property color deviceEdge: root.colors.outline

    width: parent ? parent.width : 400
    height: root.caption !== "" ? 172 : 150
    radius: 18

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

    // The name of the scene that is playing ("" at rest).
    property string playing: ""

    // Values the scenes animate; all are 0 (or 1) at rest.
    property real mouseShift: 0
    property real wheelTurn: 0
    property real glow: 0
    property real fingerX: 0
    property real fingerY: 0
    property real spread: 1
    property real fingerShow: 0
    property real ripple: 0
    property real cursorX: 0
    property real cursorY: 0
    property real pageShift: 0
    property real deskShift: 0
    property real sheet: 0
    property real sheetFromBottom: 0
    property real zoom: 1
    property real cursorPulse: 1

    function play(kind) {
        if (!root.motionOn || !root.visible)
            return

        scenes.stop()
        root.rest()
        root.playing = kind

        if (kind === "speed") speedScene.start()
        else if (kind === "scroll") scrollScene.start()
        else if (kind === "buttons") buttonsScene.start()
        else if (kind === "tap") tapScene.start()
        else if (kind === "drag") dragScene.start()
        else if (kind === "twofinger") twoFingerScene.start()
        else if (kind === "swipe") swipeScene.start()
        else if (kind === "up" || kind === "down") sheetScene.start()
        else if (kind === "pinch") pinchScene.start()
        else if (kind === "find") findScene.start()
        else root.playing = ""
    }

    function rest() {
        root.mouseShift = 0; root.wheelTurn = 0; root.glow = 0
        root.fingerX = 0; root.fingerY = 0; root.spread = 1; root.fingerShow = 0; root.ripple = 0
        root.cursorX = 0; root.cursorY = 0; root.pageShift = 0; root.deskShift = 0
        root.sheet = 0; root.sheetFromBottom = 0; root.zoom = 1; root.cursorPulse = 1
    }

    // Only one scene plays at a time.
    QtObject {
        id: scenes

        function stop() {
            for (const a of [speedScene, scrollScene, buttonsScene, tapScene, dragScene, twoFingerScene, swipeScene, sheetScene, pinchScene, findScene])
                a.stop()
        }
    }

    // How far the cursor travels for one push of the mouse: more with more speed.
    readonly property real travel: 34 + 30 * (root.speed + 1)

    SequentialAnimation {
        id: speedScene
        ParallelAnimation {
            NumberAnimation { target: root; property: "mouseShift"; to: 10; duration: 420; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "cursorX"; to: root.travel; duration: 420; easing.type: Easing.InOutCubic }
        }
        PauseAnimation { duration: 260 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "mouseShift"; to: 0; duration: 380; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "cursorX"; to: 0; duration: 380; easing.type: Easing.InOutCubic }
        }
        ScriptAction { script: root.playing = "" }
    }

    SequentialAnimation {
        id: scrollScene
        ParallelAnimation {
            NumberAnimation { target: root; property: "wheelTurn"; to: 1; duration: 600; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "pageShift"; to: root.naturalScroll ? 18 : -18; duration: 600; easing.type: Easing.OutCubic }
        }
        PauseAnimation { duration: 300 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "wheelTurn"; to: 0; duration: 400 }
            NumberAnimation { target: root; property: "pageShift"; to: 0; duration: 400; easing.type: Easing.InOutCubic }
        }
        ScriptAction { script: root.playing = "" }
    }

    SequentialAnimation {
        id: buttonsScene
        loops: 2
        NumberAnimation { target: root; property: "glow"; to: 1; duration: 180 }
        PauseAnimation { duration: 160 }
        NumberAnimation { target: root; property: "glow"; to: 0; duration: 260 }
        onFinished: root.playing = ""
    }

    SequentialAnimation {
        id: tapScene
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        NumberAnimation { target: root; property: "ripple"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        ScriptAction { script: { root.ripple = 0; root.playing = "" } }
    }

    SequentialAnimation {
        id: dragScene
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        NumberAnimation { target: root; property: "ripple"; from: 0; to: 1; duration: 300 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "fingerX"; to: 40; duration: 600; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "cursorX"; to: 50; duration: 600; easing.type: Easing.InOutCubic }
        }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        ScriptAction { script: { root.rest(); root.playing = "" } }
    }

    SequentialAnimation {
        id: twoFingerScene
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "fingerY"; to: -22; duration: 560; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "pageShift"; to: root.naturalScroll ? -18 : 18; duration: 560; easing.type: Easing.InOutCubic }
        }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        PauseAnimation { duration: 200 }
        NumberAnimation { target: root; property: "pageShift"; to: 0; duration: 380 }
        ScriptAction { script: { root.rest(); root.playing = "" } }
    }

    SequentialAnimation {
        id: swipeScene
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "fingerX"; to: -40; duration: 620; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "deskShift"; to: 1; duration: 620; easing.type: Easing.InOutCubic }
        }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: root; property: "deskShift"; to: 0; duration: 420; easing.type: Easing.InOutCubic }
        ScriptAction { script: { root.rest(); root.playing = "" } }
    }

    SequentialAnimation {
        id: sheetScene
        ScriptAction { script: root.sheetFromBottom = root.playing === "down" ? 1 : 0 }
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "fingerY"; to: root.playing === "down" ? 26 : -26; duration: 560; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "sheet"; to: 1; duration: 560; easing.type: Easing.OutCubic }
        }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        PauseAnimation { duration: 600 }
        NumberAnimation { target: root; property: "sheet"; to: 0; duration: 360 }
        ScriptAction { script: { root.rest(); root.playing = "" } }
    }

    SequentialAnimation {
        id: pinchScene
        ScriptAction { script: root.spread = 1.6 }
        NumberAnimation { target: root; property: "fingerShow"; to: 1; duration: 160 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "spread"; to: 0.5; duration: 620; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "zoom"; to: 1.6; duration: 620; easing.type: Easing.InOutCubic }
        }
        NumberAnimation { target: root; property: "fingerShow"; to: 0; duration: 200 }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: root; property: "zoom"; to: 1; duration: 400 }
        ScriptAction { script: { root.rest(); root.playing = "" } }
    }

    SequentialAnimation {
        id: findScene
        NumberAnimation { target: root; property: "cursorPulse"; to: 3; duration: 260; easing.type: Easing.OutBack }
        PauseAnimation { duration: 700 }
        NumberAnimation { target: root; property: "cursorPulse"; to: 1; duration: 300; easing.type: Easing.InOutCubic }
        ScriptAction { script: root.playing = "" }
    }

    // A soft wash of the accent behind the device.
    Rectangle {
        x: 1
        y: 1
        width: deviceArea.width + 30
        height: parent.height - 2
        radius: parent.radius

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.settings.isDarkAppearance ? 0.16 : 0.12) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // =================================
    // DEVICE
    // =================================

    Item {
        id: deviceArea

        x: 16
        y: 14
        width: root.showScreen ? (root.width - 48) * 0.45 : root.width - 32
        height: 122

        // ---- The mouse ----
        Item {
            id: mouse

            visible: root.mode === "mouse"

            width: 66
            height: 104
            x: (parent.width - width) / 2 + root.mouseShift
            y: (parent.height - height) / 2

            readonly property bool primaryOnRight: root.leftHanded

            function lit(name) {
                return root.pressed && root.pressed[name] === true
            }

            // Shadow and body.
            Rectangle {
                x: 3
                y: 6
                width: parent.width
                height: parent.height
                radius: 32
                color: Qt.rgba(0, 0, 0, root.settings.isDarkAppearance ? 0.35 : 0.12)
            }

            Rectangle {
                anchors.fill: parent
                radius: 32
                border.width: 1.5
                border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55)
                antialiasing: true

                gradient: Gradient {
                    GradientStop { position: 0; color: root.settings.isDarkAppearance ? "#3a3f4b" : "#ffffff" }
                    GradientStop { position: 1; color: root.settings.isDarkAppearance ? "#22262e" : "#dfe3ea" }
                }
            }

            // Left and right buttons: the primary one glows when played.
            Rectangle {
                x: 2; y: 2
                width: parent.width / 2 - 2.5
                height: 42
                topLeftRadius: 30
                // The primary button carries a faint tint, so left-handed shows at rest.
                color: mouse.lit("left") ? root.accent
                    : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, !mouse.primaryOnRight ? 0.22 + root.glow * 0.5 : 0)
                antialiasing: true
            }

            Rectangle {
                x: parent.width / 2 + 0.5; y: 2
                width: parent.width / 2 - 2.5
                height: 42
                topRightRadius: 30
                color: mouse.lit("right") ? root.accent
                    : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, mouse.primaryOnRight ? 0.22 + root.glow * 0.5 : 0)
                antialiasing: true
            }

            Rectangle { x: parent.width / 2 - 0.75; y: 2; width: 1.5; height: 42; color: root.deviceEdge }
            Rectangle { x: 6; y: 44; width: parent.width - 12; height: 1.5; color: root.deviceEdge; opacity: 0.6 }

            // Wheel, with stripes that turn.
            Rectangle {
                id: wheel
                x: (parent.width - width) / 2
                y: 12
                width: 10
                height: 22
                radius: 5
                color: mouse.lit("middle") ? root.accent : root.colors.surfaceContainerHigh
                border.width: 1
                border.color: root.deviceEdge
                clip: true

                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        x: 2
                        width: 6
                        height: 1.5
                        radius: 0.75
                        color: root.deviceEdge
                        y: {
                            const turn = root.wheelTurn * 22 + root.wheelTicks * 5.5

                            return ((index * 5.5 + turn) % 22 + 22) % 22
                        }
                    }
                }
            }

            // Back and forward buttons on the side.
            Rectangle {
                x: -3; y: 50
                width: 5; height: 12; radius: 2.5
                color: mouse.lit("forward") ? root.accent : root.deviceEdge
            }

            Rectangle {
                x: -3; y: 66
                width: 5; height: 12; radius: 2.5
                color: mouse.lit("back") ? root.accent : root.deviceEdge
            }
        }

        // ---- The touchpad ----
        Rectangle {
            id: pad

            visible: root.mode === "touchpad"

            width: Math.min(parent.width, 168)
            height: 108
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
            radius: 14
            border.width: 1.5
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55)
            antialiasing: true

            gradient: Gradient {
                GradientStop { position: 0; color: root.settings.isDarkAppearance ? "#363b46" : "#ffffff" }
                GradientStop { position: 1; color: root.settings.isDarkAppearance ? "#242830" : "#e3e7ee" }
            }

            // The fingers of the scene that plays (one for a tap, two to
            // scroll, three or four for gestures).
            readonly property int count:
                root.playing === "tap" || root.playing === "drag" ? 1
                : root.playing === "twofinger" ? 2
                : root.playing === "pinch" ? 2
                : root.fingers

            Repeater {
                model: pad.count

                delegate: Rectangle {
                    required property int index

                    readonly property real gap: 22 * root.spread
                    readonly property real offset: (index - (pad.count - 1) / 2) * gap

                    width: 18
                    height: 18
                    radius: 9
                    x: pad.width / 2 - 9 + offset + root.fingerX
                    y: pad.height / 2 - 9 + root.fingerY + (pad.count > 2 ? Math.abs(index - (pad.count - 1) / 2) * 4 : 0)
                    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)
                    border.width: 2
                    border.color: Qt.rgba(1, 1, 1, 0.5)
                    opacity: Math.max(root.fingerShow, root.restFingers && root.playing === "" ? 0.35 : 0)
                    antialiasing: true
                }
            }

            // A tap.
            Rectangle {
                width: 18 + root.ripple * 30
                height: width
                radius: width / 2
                x: pad.width / 2 - width / 2 + root.fingerX
                y: pad.height / 2 - height / 2
                color: "transparent"
                border.width: 2
                border.color: root.accent
                opacity: root.ripple > 0 ? 1 - root.ripple : 0
            }
        }
    }

    // A small arrow from the device to the screen.
    AdaptiveIcon {
        visible: root.showScreen
        x: deviceArea.x + deviceArea.width + 2
        y: deviceArea.y + deviceArea.height / 2 - height / 2
        width: 12
        height: 12
        settings: root.settings
        source: root.settings.controlCentreAssetIconSource("chevron-right")
        tintColor: root.colors.secondaryText
    }

    // =================================
    // SCREEN
    // =================================

    Rectangle {
        id: screen

        visible: root.showScreen

        x: deviceArea.x + deviceArea.width + 16
        y: 14
        width: root.width - x - 16
        height: 122
        // Concentric with the stage (14 px in from its top).
        radius: root.settings.nestedRadius(root.radius, screen.y)
        clip: true

        color: root.settings.isDarkAppearance ? "#151820" : "#e9edf5"
        border.width: 1
        border.color: root.colors.outlineVariant

        // Three workspaces side by side; a swipe slides to the next one.
        Row {

            x: -root.deskShift * screen.width
            y: 0
            height: screen.height

            Repeater {
                model: 3

                delegate: Item {
                    required property int index

                    width: screen.width
                    height: screen.height

                    // A window with lines of text that scroll.
                    Rectangle {
                        x: 14
                        y: 14
                        width: parent.width - 28
                        height: parent.height - 28
                        // Concentric with the screen (14 px in).
                        radius: root.settings.rowRadius(screen.radius, 14)
                        clip: true
                        color: root.settings.isDarkAppearance ? "#232836" : "#ffffff"
                        border.width: 1
                        border.color: root.colors.outlineVariant

                        transform: Scale {
                            origin.x: screen.width / 2 - 14
                            origin.y: screen.height / 2 - 14
                            xScale: root.zoom
                            yScale: root.zoom
                        }

                        Rectangle {
                            width: parent.width
                            height: 12
                            color: index === 0 ? root.accent : index === 1 ? root.colors.success : root.colors.warning
                            opacity: 0.85
                        }

                        Column {
                            x: 10
                            y: 20 + (index === 0 ? root.pageShift : 0)
                            spacing: 6

                            Repeater {
                                model: 8
                                delegate: Rectangle {
                                    required property int index
                                    width: (screen.width - 56) * (0.45 + ((index * 37) % 50) / 100)
                                    height: 3
                                    radius: 1.5
                                    color: root.colors.secondaryText
                                    opacity: 0.45
                                }
                            }
                        }
                    }

                }
            }
        }

        // Which workspace is shown: three dots under the window.
        Row {
            x: (screen.width - width) / 2
            y: screen.height - 10
            spacing: 4

            Repeater {
                model: 3

                delegate: Rectangle {
                    required property int index

                    readonly property real near: Math.max(0, 1 - Math.abs(root.deskShift - index))

                    width: 4 + 8 * near
                    height: 4
                    radius: 2
                    color: near > 0.5 ? root.accent : root.colors.secondaryText
                    opacity: 0.5 + 0.5 * near
                }
            }
        }

        // A panel that slides in for the up and down gestures.
        Rectangle {
            width: screen.width - 40
            height: 46
            x: 20
            y: root.sheetFromBottom > 0
                ? screen.height - root.sheet * (height + 10)
                : -height + root.sheet * (height + 10)
            radius: 10
            visible: root.sheet > 0
            color: root.colors.accentContainer
            border.width: 1
            border.color: root.accent

            Row {
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: 4
                    delegate: Rectangle { width: 16; height: 16; radius: 8; color: root.accent; opacity: 0.7 }
                }
            }
        }

        // The cursor: the theme's own arrow when known. A 32 px picture
        // stands for a 24 px cursor drawn 20 px tall, like the plain arrow.
        Canvas {
            id: themedCursor

            visible: root.cursorPicture !== undefined
            x: cursor.x
            y: cursor.y
            width: root.cursorPicture ? Math.ceil(root.cursorPicture.width * 0.625) : 1
            height: root.cursorPicture ? Math.ceil(root.cursorPicture.height * 0.625) : 1
            transformOrigin: Item.TopLeft
            scale: cursor.scale

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()

                const p = root.cursorPicture

                if (!p)
                    return

                ctx.scale(0.625, 0.625)

                for (const r of p.runs) {
                    ctx.fillStyle = r.color
                    ctx.fillRect(r.x, r.y, r.w, 1)
                }
            }

            Connections {
                target: root
                function onCursorPictureChanged() { themedCursor.requestPaint() }
            }
        }

        Shape {
            id: cursor

            opacity: root.cursorPicture === undefined ? 1 : 0

            x: screen.width * 0.32 + root.cursorX
            y: screen.height * 0.42 + root.cursorY
            width: 13
            height: 20
            preferredRendererType: Shape.CurveRenderer

            transformOrigin: Item.TopLeft
            scale: root.cursorScale * root.cursorPulse

            Behavior on scale {
                enabled: root.motionOn && root.playing === ""
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            ShapePath {
                fillColor: "#ffffff"
                strokeColor: "#111111"
                strokeWidth: 1.2
                joinStyle: ShapePath.RoundJoin
                startX: 1; startY: 1
                PathLine { x: 1; y: 16 }
                PathLine { x: 4.8; y: 12.6 }
                PathLine { x: 7.6; y: 19 }
                PathLine { x: 10.2; y: 17.9 }
                PathLine { x: 7.5; y: 11.7 }
                PathLine { x: 12.4; y: 11.7 }
                PathLine { x: 1; y: 1 }
            }
        }

        // A click.
        Rectangle {
            width: 6 + root.ripple * 22
            height: width
            radius: width / 2
            x: cursor.x - width / 2
            y: cursor.y - height / 2
            color: "transparent"
            border.width: 2
            border.color: root.accent
            opacity: root.playing === "tap" && root.ripple > 0 ? 1 - root.ripple : 0
        }
    }

    // Play: acts the current settings out once.
    Rectangle {

        visible: root.replayScene !== "" && root.motionOn
        width: 28
        height: 28
        radius: 14
        x: root.width - width - 22
        y: 14 + 122 - height - 6
        color: replayArea.containsMouse ? root.colors.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.85)

        // The play triangle.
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
            id: replayArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play(root.replayScene)
        }
    }

    Text {
        visible: root.caption !== ""
        x: 16
        y: 142
        width: root.width - 32
        textFormat: Text.PlainText
        text: root.caption
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        color: root.colors.secondaryText
        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }
}
