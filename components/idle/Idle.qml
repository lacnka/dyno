
import QtQuick
import "../layout"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property bool expanded

    required property real surfaceHeight

    // Rendered surface width and the live state (level HUD, mini media
    // player). `liveState` may be null; then the idle content is unchanged.
    property real surfaceWidth: compactWidth
    property var liveState: null

    // Charging state shown next to the clock: "charging", "plugged" or "".
    property string chargeMode: ""

    // The number of the workspace just switched to ("" none): the surface is a
    // circle then and shows only this.
    property string badgeText: ""

    readonly property alias badgeItem: badge

    // True while something else fills the surface (the notification banner):
    // the idle content and the level HUD step aside.
    property bool contentHidden: false

    // Privacy dots (microphone in use, screen recording).
    property bool microphoneInUse: false
    property bool screenRecording: false

    // "hud" replaces the idle content; the media player decorates it.
    readonly property string transientMode: liveState ? liveState.mode : ""

    readonly property bool mediaVisible: liveState ? liveState.mediaVisible : false

    readonly property real transientInset: 20

    readonly property real surfaceProgress: {
        const compactHeight = root.settings.pillHeight + root.settings.pillInset * 2

        const expandedHeight = root.settings.hoveredHeight

        const range = expandedHeight - compactHeight

        if (range <= 0.001)
            return 0.0

        return Math.max(0.0, Math.min(1.0, (root.surfaceHeight - compactHeight) / range))
    }

    property bool tapBlocked: false

    signal dashboardRequested()

    readonly property bool logoHovered: content.logoHovered

    signal activated()

    // Independent hover-region boundaries.
    property real hoverLeftInset: 0
    property real hoverRightInset: 0

    property alias hoverInputRegion: idleHoverRegion
    readonly property alias contentItem: content

    // =================================
    // SINGLE SOURCE OF HOVER STATE
    // =================================

    readonly property bool hovered: idleHover.hovered

    // =================================
    // CONTENT GEOMETRY
    // =================================

    // With media the cover and the padding right of the clock are part of
    // the (scaled) content, so the surface adds none.
    readonly property real compactWidth:
        content.compactContentWidth
        + (mediaVisible ? 0 : settings.horizontalPadding * 2)

    readonly property real expandedWidth:
        Math.max(
            settings.hoverMinWidth,
            Math.ceil(
                content.expandedContentWidth
                * settings.effectiveHoverContentScale
                + (mediaVisible ? 0 : settings.hoverHorizontalPadding * 2)
            )
        )

    implicitWidth: compactWidth

    implicitHeight: settings.hoveredHeight + settings.hoverAreaPaddingY * 2

    // =================================
    // IDLE CONTENT
    // =================================

    IdleContent {
        id: content

        settings: root.settings

        mediaVisible: root.mediaVisible
        mediaPlaying: root.liveState ? root.liveState.mediaPlaying : false
        mediaArtUrl: root.liveState ? root.liveState.mediaArtUrl : ""
        chargeMode: root.chargeMode
        microphoneInUse: root.microphoneInUse
        screenRecording: root.screenRecording

        onLogoActivated: root.dashboardRequested()

        timeSource: root.timeSource
        surfaceProgress: root.surfaceProgress

        opacity: root.transientMode === "" && root.badgeText === "" && !root.contentHidden ? 1 : 0
        // Faded out, it takes no clicks and its blinking dots stop (R67).
        enabled: root.transientMode === "" && root.badgeText === "" && !root.contentHidden

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        width: implicitWidth
        height: implicitHeight

        x: (root.width - width) / 2

        // Align content to the active surface height.
        // Center content against the currently rendered surface.
        y: root.settings.hoverAreaPaddingY + (root.surfaceHeight - height) / 2
    }

    // =================================
    // TRANSIENT STATES
    // =================================

    Loader {

        active: root.transientMode === "hud" || opacity > 0.01

        x: (root.width - width) / 2
        y: root.settings.hoverAreaPaddingY + (root.surfaceHeight - height) / 2

        width: Math.max(0, root.surfaceWidth - root.transientInset * 2)
        height: root.settings.pillHeight

        opacity: root.transientMode === "hud" && root.badgeText === "" && !root.contentHidden ? 1 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        sourceComponent: IdleHud {
            settings: root.settings
            hud: root.liveState.hud
        }
    }

    // =================================
    // WORKSPACE BADGE
    // =================================

    // Over the circle (or capsule); the number is centred by its glyphs.
    Item {
        id: badge

        // The last number stays while it fades out.
        property string shownText: ""
        readonly property string text: badge.shownText
        readonly property alias glyph: glyph

        // Placed exactly like the surface (centred anchors snap to whole
        // pixels, which left the number half a pixel off the surface).
        x: (root.width - width) / 2
        y: root.settings.hoverAreaPaddingY
        // As wide as the surface: a circle for one digit, a capsule for two.
        width: root.surfaceWidth
        height: root.surfaceHeight

        opacity: root.badgeText !== "" ? 1 : 0
        scale: root.badgeText !== "" ? 1 : 0.9
        visible: opacity > 0.01

        CentredGlyphText {
            id: glyph

            text: badge.shownText

            color: root.settings.idleColors.clockColor
            font.family: root.settings.fontFamily
            font.pixelSize: Math.round(root.settings.pillHeight * 0.5)
            font.weight: Font.DemiBold
        }

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Behavior on scale {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
    }

    onBadgeTextChanged: if (root.badgeText !== "") badge.shownText = root.badgeText

    // =================================
    // DYNAMIC HOVER REGION
    // =================================

    Item {
        id: idleHoverRegion

        x: root.hoverLeftInset
        y: 0

        width: Math.max(0, root.width - root.hoverLeftInset - root.hoverRightInset)

        height: root.height

        HoverHandler {
            id: idleHover

            enabled: root.enabled

            blocking: false
        }
    }

    // =================================
    // CLICK INTERACTION
    // =================================

    TapHandler {
        enabled: root.enabled && !root.tapBlocked && !root.logoHovered


        onTapped: root.activated()
    }
}
