import QtQuick
import QtQuick.Effects
import "../theme"
import "../data/LockMotion.js" as LockMotion
import "../data/LockScreen.js" as LockScreen
import "../theme/idle/IdlePalette.js" as IdlePalette

// Everything one lock surface shows. It draws `manager.phase` and sends the
// password to `manager.submit`; it decides nothing itself.
//
// All motion comes from two numbers, `t` (lock) and `u` (unlock), turned into
// one frame by LockMotion.js. With `animate` false the caller sets them (used
// by tests and renders to show any moment of the animation).
Item {
    id: root

    required property var settings
    required property var manager

    property var mediaManager: null
    property var powerManager: null
    property var connectivityManager: null
    property var updateManager: null

    property date now: new Date()

    // The Island pill is drawn on the Island's screen only.
    property bool showIsland: false

    // What lies behind the blur (a still copy of the desktop on a real lock).
    property Component backdrop: null

    // The copy of the desktop is there: a screen copy once it has its frame,
    // a picture once it is loaded. Anything else (a test or render stand-in)
    // counts as there at once.
    readonly property bool backdropReady: {
        const item = backdropLoader.item

        if (item === null)
            return false
        if (item.hasContent !== undefined)
            return item.hasContent === true
        if (item.status !== undefined)
            return item.status === Image.Ready

        return true
    }

    // How long the lock animation waits for the copy before it starts over
    // the plain background. The copy normally arrives a frame or two after
    // the lock surface first shows; starting before it made the screen flash
    // dark and then show the sharp desktop again.
    property int backdropWaitMs: 300

    property bool animate: true
    property real t: 0
    property real u: 0

    // Progress of the shake after a wrong password (0 = none).
    property real shakeProgress: 1

    // Power action waiting for confirmation ("" = none).
    property string confirmAction: ""

    readonly property var frame: LockMotion.frame(t, u)
    // Resting Island and where it was when the lock started.
    readonly property var island: manager.islandGeometry
    readonly property var islandFrom: manager.islandStart && manager.islandStart.w > 0 ? manager.islandStart : island
    // The lock shrinks from where the Island was; the unlock grows back into
    // its resting shape.
    readonly property var pill: LockMotion.pillRect(u > 0 ? island : islandFrom, island, frame.pill)
    // The Island's own corners (Settings > Island > Shape) turn into the round
    // ones of the lock pill on the way, and back.
    readonly property real islandShape: Math.max(0, Math.min(1, 1 - frame.pill))
    readonly property string fontFamily: settings.fontFamily
    readonly property bool hasIsland: showIsland && island && island.w > 0 && island.h > 0

    readonly property alias passwordField: field

    // For tests.
    readonly property alias mediaCard: media
    readonly property alias updateCard: updateNote
    readonly property alias dateItem: dateText
    readonly property alias userItem: userColumn
    readonly property alias backdropLayerItem: backdropLayer
    readonly property alias fallbackBackground: fallbackItem
    readonly property alias islandCover: islandCoverItem
    readonly property alias pillShadow: pillShadowItem
    readonly property alias islandPillItem: islandPill
    readonly property alias islandContentItem: islandContent
    readonly property var backdropItem: backdropLoader.item

    // =================================
    // FOLLOWING THE PHASE
    // =================================

    // The lock animation starts once the copy of the desktop is there (or
    // after backdropWaitMs without it). Until then t stays 0: the surface is
    // see-through, and only the pill is drawn, exactly over the Island.
    property bool introStarted: false
    readonly property bool introReady: root.backdropReady || backdropWait.expired

    function startIntro() {
        if (!root.animate || root.introStarted || !root.introReady)
            return

        const phase = root.manager.phase

        if (phase !== "locking" && phase !== "locked" && phase !== "checking")
            return

        root.introStarted = true
        root.u = 0

        // Animated only while locking; a surface that appears while already
        // locked (a screen plugged in) shows the locked screen at once.
        if (phase === "locking" && root.manager.lockMs > 1) {
            root.t = 0
            lockAnimation.restart()
        } else {
            root.t = 1
        }
    }

    onIntroReadyChanged: root.startIntro()

    Timer {
        id: backdropWait

        property bool expired: false

        interval: Math.max(1, root.backdropWaitMs)
        repeat: false

        onTriggered: expired = true
    }

    function followPhase(initial) {
        if (!root.animate)
            return

        const phase = root.manager.phase

        if (phase === "locking" || phase === "locked" || phase === "checking") {
            if (initial) {
                root.u = 0
                root.t = 0
                backdropWait.restart()
            }

            if (!root.introStarted)
                root.startIntro()
            else if (phase !== "locking" && !lockAnimation.running)
                root.t = 1
        } else if (phase === "unlocking") {
            root.confirmAction = ""
            root.introStarted = true
            backdropWait.stop()
            lockAnimation.stop()
            root.t = 1
            unlockAnimation.restart()
        }

        if (LockScreen.acceptsInput(phase) && root.confirmAction === "")
            field.focusInput()
    }

    Component.onCompleted: followPhase(true)

    Connections {
        target: root.manager

        function onPhaseChanged() {
            root.followPhase(false)
        }

        function onFailuresChanged() {
            if (root.manager.failures > 0 && root.animate)
                shakeAnimation.restart()
            field.focusInput()
        }
    }

    NumberAnimation {
        id: lockAnimation

        target: root
        property: "t"
        from: 0
        to: 1
        duration: Math.max(1, root.manager.lockMs)
    }

    NumberAnimation {
        id: unlockAnimation

        target: root
        property: "u"
        from: 0
        to: 1
        duration: Math.max(1, root.manager.unlockMs)
    }

    NumberAnimation {
        id: shakeAnimation

        target: root
        property: "shakeProgress"
        from: 0
        to: 1
        duration: root.manager.motionEnabled ? LockMotion.SHAKE_MS : 1
    }

    // =================================
    // BACKDROP
    // =================================

    // Shown only if the desktop copy did not come in time (or never comes).
    // While the lock waits for it, nothing is drawn here: the surface is
    // see-through, so the compositor keeps showing the desktop (or its own
    // black) instead of a dark flash.
    Rectangle {
        id: fallbackItem

        anchors.fill: parent

        visible: !root.backdropReady && (root.introReady || !root.animate)

        gradient: Gradient {
            GradientStop { position: 0; color: "#2B3240" }
            GradientStop { position: 1; color: "#12151C" }
        }
    }

    Item {
        id: backdropLayer

        anchors.fill: parent

        scale: root.frame.backdropScale

        // Always on while the lock screen exists. Switching the layer on and
        // off as the blur starts and ends rebuilt the effect mid-animation,
        // which could leave a frame without the backdrop (a flicker).
        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.frame.blur
            blurMax: 64
            saturation: 0.15 * root.frame.blur
        }

        Loader {
            id: backdropLoader

            anchors.fill: parent
            sourceComponent: root.backdrop
        }

        // The copy of the desktop still shows the Island, the bubbles beside
        // it and their shadow, which would stay as a dark smudge under the
        // blur. They are covered with the strip of desktop just above them,
        // stretched down, so the blur blends it away. The cover reaches as
        // far as the shadow does (Settings > Appearance). It fades with the
        // blur: where the desktop is sharp (as the lock starts and as the
        // unlock ends) the copy shows as it is, with the Island's own shadow,
        // instead of a stretched band.
        ShaderEffectSource {
            id: islandCoverItem

            x: root.coverArea.x - root.shadowSide
            y: 0
            width: root.coverArea.w + root.shadowSide * 2
            height: root.coverArea.y + root.coverArea.h + root.shadowBelow

            opacity: root.coverStrength
            visible: root.hasIsland && root.coverArea.y >= 2 && backdropLoader.item !== null
                     && opacity > 0.001

            sourceItem: backdropLoader.item
            sourceRect: Qt.rect(x, 0, width, Math.max(1, root.coverArea.y - 2))
        }
    }

    Rectangle {
        anchors.fill: parent

        color: "black"
        opacity: 0.24 * root.frame.blur
    }

    // A click on empty space gives the keyboard back to the password field.
    MouseArea {
        anchors.fill: parent

        onClicked: {
            if (root.confirmAction !== "")
                root.confirmAction = ""
            field.focusInput()
        }
    }

    // =================================
    // STATUS (top right)
    // =================================

    LockStatusBar {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 14
        anchors.rightMargin: 20

        settings: root.settings
        powerManager: root.powerManager
        connectivityManager: root.connectivityManager
        fontFamily: root.fontFamily

        opacity: root.frame.chrome
        visible: opacity > 0.001
    }

    // =================================
    // DATE, CLOCK AND NOW PLAYING
    // =================================

    Column {
        id: clockColumn

        // At rest, below the pill. On a low screen the card would cover the
        // user's picture, so it is left out there (R75).
        readonly property var restingPill: root.hasIsland ? LockMotion.pillRect(root.island, root.island, 1) : null
        readonly property real restingY: Math.max(root.height * 0.085, clockColumn.restingPill ? clockColumn.restingPill.y + clockColumn.restingPill.h + 6 : 0)
        readonly property bool cardFits: clockColumn.restingY + dateText.height + clockText.height + 18 + media.implicitHeight + 4 <= userColumn.y

        anchors.horizontalCenter: parent.horizontalCenter

        y: clockColumn.restingY + root.frame.clockY

        spacing: 0

        opacity: root.frame.clockOpacity
        scale: root.frame.clockScale
        transformOrigin: Item.Top
        visible: opacity > 0.001

        Text {
            id: dateText

            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: LockScreen.dateText(root.now)
            color: Qt.rgba(1, 1, 1, 0.9)

            font.family: root.fontFamily
            font.pixelSize: Math.round(Math.max(18, Math.min(28, root.height * 0.024)))
            font.weight: Font.DemiBold
        }

        Text {
            id: clockText

            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: Qt.formatTime(root.now, root.settings.clockFormat)
            color: Qt.rgba(1, 1, 1, 0.94)

            font.family: root.fontFamily
            font.pixelSize: Math.round(Math.max(78, Math.min(160, root.height * 0.14)))
            font.weight: Font.Bold
            font.letterSpacing: -2
        }

        Item {
            width: 1
            height: media.visible ? 18 : 0
        }

        LockMediaCard {
            id: media

            anchors.horizontalCenter: parent.horizontalCenter

            settings: root.settings
            mediaManager: root.mediaManager
            fontFamily: root.fontFamily

            visible: hasTrack && clockColumn.cardFits
        }

        Item {
            width: 1
            height: updateNote.visible ? (media.visible ? 10 : 18) : 0
        }

        LockUpdateCard {
            id: updateNote

            readonly property real above: dateText.height + clockText.height + (media.visible ? 18 + media.implicitHeight + 10 : 18)

            anchors.horizontalCenter: parent.horizontalCenter

            settings: root.settings
            updateManager: root.updateManager
            fontFamily: root.fontFamily
            enabled: root.manager.phase === "locked"

            // On a low screen there is no room between the clock and the picture.
            visible: hasUpdate && clockColumn.restingY + above + implicitHeight + 4 <= userColumn.y

            // The keyboard goes back to the passcode.
            onChosen: field.focusInput()
        }
    }

    // =================================
    // USER AND PASSWORD
    // =================================

    Column {
        id: userColumn

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: powerRow.top
        anchors.bottomMargin: Math.max(40, root.height * 0.07)

        spacing: 10

        opacity: root.frame.lowerOpacity * (root.confirmAction !== "" ? 0.35 : 1)
        visible: root.frame.lowerOpacity > 0.001

        transform: Translate { y: root.frame.lowerY }

        LockAvatar {
            anchors.horizontalCenter: parent.horizontalCenter

            diameter: 72
            name: root.manager.fullName
            source: root.manager.avatarSource
            fontFamily: root.fontFamily
        }

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter

            text: root.manager.fullName
            color: "white"

            font.family: root.fontFamily
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        LockPasswordField {
            id: field

            anchors.horizontalCenter: parent.horizontalCenter

            settings: root.settings
            fontFamily: root.fontFamily

            acceptsInput: root.manager.acceptsInput && root.confirmAction === ""
            checking: root.manager.phase === "checking"
            placeholderText: LockScreen.placeholder(root.manager.prompt)

            transform: Translate { x: LockMotion.shakeOffset(root.shakeProgress) }

            onSubmitted: text => root.manager.submit(text)

            // Escape also closes the confirmation of a power action.
            onEscapePressed: root.confirmAction = ""
        }

        Text {
            textFormat: Text.PlainText

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(360, root.width - 40)

            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap

            // Keeps its line so the field does not jump when a message appears.
            text: root.manager.message !== "" ? root.manager.message : " "
            color: root.manager.messageIsError ? "#FFC4BF" : Qt.rgba(1, 1, 1, 0.8)

            font.family: root.fontFamily
            font.pixelSize: 12
        }
    }

    // =================================
    // SLEEP / RESTART / SHUT DOWN
    // =================================

    LockPowerButtons {
        id: powerRow

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.max(26, root.height * 0.04)

        settings: root.settings
        fontFamily: root.fontFamily

        opacity: root.frame.chrome
        visible: opacity > 0.001
        enabled: root.manager.phase === "locked" || root.manager.phase === "checking"

        onRequested: action => root.confirmAction = action
    }

    // Confirmation of a power action.
    Rectangle {
        id: confirmCard

        readonly property var action: LockScreen.powerAction(root.confirmAction)

        anchors.centerIn: parent

        width: 300
        height: confirmColumn.implicitHeight + 36

        visible: action !== null
        radius: 22
        color: Qt.rgba(0.12, 0.12, 0.14, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        // Swallow clicks so they do not reach the backdrop.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: confirmColumn

            anchors.centerIn: parent
            width: parent.width - 36

            spacing: 16

            Text {
                textFormat: Text.PlainText

                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap

                text: confirmCard.action ? confirmCard.action.title : ""
                color: "white"

                font.family: root.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                Repeater {
                    model: [
                        { id: "cancel", label: "Cancel" },
                        { id: "confirm", label: confirmCard.action ? confirmCard.action.confirm : "" }
                    ]

                    Rectangle {
                        id: choice

                        required property var modelData

                        width: 118
                        height: 32
                        radius: 16

                        color: modelData.id === "confirm"
                            ? Qt.rgba(1, 1, 1, choiceArea.containsMouse ? 0.92 : 0.84)
                            : Qt.rgba(1, 1, 1, choiceArea.containsMouse ? 0.24 : 0.16)

                        Text {
                            textFormat: Text.PlainText

                            anchors.centerIn: parent

                            text: choice.modelData.label
                            color: choice.modelData.id === "confirm" ? "#111114" : "white"

                            font.family: root.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: choiceArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                const action = root.confirmAction
                                root.confirmAction = ""

                                if (choice.modelData.id === "confirm")
                                    root.manager.runPowerAction(action)

                                field.focusInput()
                            }
                        }
                    }
                }
            }
        }
    }

    // =================================
    // THE ISLAND AS A LOCK PILL
    // =================================

    // The lock screen is always dark, so the pill always takes the Island's
    // dark colours (in light mode the Island is light, which made a white pill
    // here). While it morphs it blends from the Island's own colours, so the
    // light Island does not flip to dark in one frame.
    readonly property var pillPalette: IdlePalette.getIdlePalette(settings.paletteKey !== undefined ? settings.paletteKey : settings.accentThemeId, "dark")
    readonly property color pillDarkSurface: pillPalette.surface
    readonly property color pillDarkOutline: pillPalette.outline
    readonly property color pillDarkSymbol: pillPalette.clock
    readonly property real pillTone: Math.max(0, Math.min(1, frame.pill))

    // How far the Island's shadow reaches past its sides and below it, plus
    // two pixels for its soft edge (the same sum as IslandSettings'
    // shadowBottomExtent). With the shadow off, only the edge.
    // What the cover hides: the Island where the lock started, and the rest
    // of the top bar the shell reported (tray bubble, notification pill).
    readonly property var coverArea: {
        const from = root.islandFrom
        const bar = root.manager.islandCoverArea

        if (!bar || !(bar.w > 0) || !(bar.h > 0))
            return from

        const left = Math.min(from.x, bar.x)
        const top = Math.min(from.y, bar.y)
        const right = Math.max(from.x + from.w, bar.x + bar.w)
        const bottom = Math.max(from.y + from.h, bar.y + bar.h)

        return { x: left, y: top, w: right - left, h: bottom - top }
    }

    // How much the cover and the pill's shadow show (follows the blur).
    readonly property real coverStrength: LockMotion.coverStrength(frame.blur)

    readonly property var shadowStyle: settings.shadowSettings
    readonly property real shadowReach:
        shadowStyle && shadowStyle.enabled ? Math.max(0, shadowStyle.blur + shadowStyle.spread) : 0
    readonly property real shadowSide:
        shadowReach + (shadowStyle && shadowStyle.enabled ? Math.abs(shadowStyle.offsetX) : 0) + 2
    readonly property real shadowBelow:
        shadowReach + (shadowStyle && shadowStyle.enabled ? Math.max(0, shadowStyle.offsetY) : 0) + 2

    function mixColor(from, to, amount) {
        return Qt.rgba(from.r + (to.r - from.r) * amount,
                       from.g + (to.g - from.g) * amount,
                       from.b + (to.b - from.b) * amount,
                       from.a + (to.a - from.a) * amount)
    }

    readonly property color pillSurface: mixColor(settings.idleColors.surfaceColor, pillDarkSurface, pillTone)
    readonly property color pillOutline: mixColor(settings.idleColors.outlineColor, pillDarkOutline, pillTone)
    readonly property color pillSymbol: mixColor(settings.idleColors.clockColor, pillDarkSymbol, pillTone)

    // The pill casts the Island's own shadow, so where it takes the Island's
    // place (as the lock starts and as the unlock ends) it looks exactly like
    // the Island, and the copy's shadow can be covered without a jump.
    GlobalShadow {
        id: pillShadowItem

        // Only where the copy's own shadow is covered; where the desktop is
        // sharp the copy's shadow shows and a second one would darken it.
        opacity: root.coverStrength
        visible: root.hasIsland && root.shadowStyle !== undefined && root.shadowStyle !== null
                 && root.shadowStyle.enabled && opacity > 0.001

        x: islandPill.x
        y: islandPill.y
        width: islandPill.width
        height: islandPill.height

        shadowSettings: root.shadowStyle
        cornerRadius: islandPill.roundRadius
    }

    SmoothRectangle {
        id: islandPill

        visible: root.hasIsland

        x: root.pill.x
        y: root.pill.y
        width: root.pill.w
        height: root.pill.h
        radius: root.pill.r
        smoothness: root.settings.cornerSmoothness * root.islandShape
        hang: root.settings.notchAmount * root.islandShape

        color: root.pillSurface
        border.width: 1
        border.color: root.pillOutline

        // The Island as it looked (its clock and logo) fades out while it
        // turns into the lock pill, and fades back in as the unlock ends, so
        // the pill hands over to the real Island without an empty moment.
        // Cut to the pill's shape (a plain clip would leave square
        // corners of desktop around it).
        Item {
            id: islandContent

            readonly property var source: root.u > 0 ? root.island : root.islandFrom

            anchors.fill: parent

            opacity: root.frame.islandContent
            visible: opacity > 0.001 && backdropLoader.item !== null

            layer.enabled: visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: islandContentMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            ShaderEffectSource {
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                width: islandContent.source.w
                height: islandContent.source.h

                sourceItem: backdropLoader.item
                sourceRect: Qt.rect(islandContent.source.x, islandContent.source.y,
                                    islandContent.source.w, islandContent.source.h)
                live: islandContent.visible
            }
        }

        SmoothRectangle {
            id: islandContentMask

            anchors.fill: parent

            radius: islandPill.radius
            smoothness: islandPill.smoothness
            hang: islandPill.hang
            color: "white"

            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        LockPadlock {
            anchors.centerIn: parent

            size: Math.round((root.island.lockH || root.island.h) * 0.5)
            closed: root.frame.shackle
            color: root.pillSymbol
            holeColor: root.pillSurface

            opacity: root.frame.padlock
            scale: root.frame.padlockScale
        }
    }
}
