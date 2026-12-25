import QtQuick
import "../layout"
import "../media"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property real surfaceProgress

    // Mini media player: the cover sits on the left end of the surface, part
    // of this scaled content, so the hovered surface shows the idle layout,
    // scaled. The waveform has its own pill right of the Island
    // (WaveformPill); no space is kept for it here.
    property bool mediaVisible: false
    property bool mediaPlaying: false
    property url mediaArtUrl: ""

    // Charging state next to the clock: "charging", "plugged" or "".
    property string chargeMode: ""

    // Privacy dots: red before the logo while an app uses the microphone,
    // orange after the clock while the screen is being recorded.
    property bool microphoneInUse: false
    property bool screenRecording: false

    signal logoActivated()

    // Exposed for layout tests (where do the header and the date really sit).
    readonly property alias headerItem: contentRow
    readonly property alias dateItem: dateContent
    readonly property alias coverItem: idleCover
    readonly property alias clockItem: clockItem
    readonly property alias powerIndicator: powerIndicator
    readonly property alias microphoneDot: microphoneDot
    readonly property alias recordingDot: recordingDot
    readonly property alias logoItem: osLogo

    readonly property bool logoHovered: osLogo.pointerHovered

    readonly property var decor: root.settings.mediaDecor(root.settings.pillHeight, root.settings.horizontalPadding)

    // Cover size and margin to the surface edge: a circle on the compact
    // surface, as tall as the clock + date block when hovered.
    readonly property var cover: root.settings.mediaCover(progress, decor.art, decor.padding)

    // Space reserved on the left for the cover (0 without media).
    function sideAt(p) {
        if (!mediaVisible)
            return 0

        const c = root.settings.mediaCover(p, decor.art, decor.padding)

        return c.edge + c.art + root.settings.itemSpacing
    }

    // Right of the clock with media: the surface's normal side padding
    // (the surface adds none of its own while the cover is shown). Divided by
    // the content scale so it ends up the same size as without media. There
    // is no mirrored space for a waveform here any more: the waveform has its
    // own pill (R53).
    function trailAt(p) {
        if (!mediaVisible)
            return 0

        const pad = root.settings.horizontalPadding
            + (root.settings.hoverHorizontalPadding - root.settings.horizontalPadding) * p
        const s = 1.0 + (root.settings.effectiveHoverContentScale - 1.0) * p

        return pad / Math.max(s, 0.001)
    }

    readonly property real sideWidth: sideAt(progress)

    readonly property real compactTextWidth: contentRow.implicitWidth

    readonly property real expandedTextWidth: Math.max(contentRow.implicitWidth, dateContent.naturalWidth)

    // Includes the cover and the padding around them when media
    // is shown; the surface adds its own side padding only without media.
    readonly property real compactContentWidth: sideAt(0) + compactTextWidth + trailAt(0)

    readonly property real expandedContentWidth: sideAt(1) + expandedTextWidth + trailAt(1)

    // Text width and content left edge follow the morph progress.
    readonly property real currentTextWidth: compactTextWidth + (expandedTextWidth - compactTextWidth) * progress

    readonly property real currentContentWidth: sideWidth + currentTextWidth + trailAt(progress)

    readonly property real contentLeft: (width - currentContentWidth) / 2

    // =================================
    // UNIFIED MORPH PROGRESS
    // =================================

    readonly property real progress: Math.max(0.0, Math.min(1.0, root.surfaceProgress))

    // Content magnification follows the
    // actual rendered Island progress.
    readonly property real contentScale: 1.0 + (root.settings.effectiveHoverContentScale - 1.0) * root.progress

    // Reconstruct the current surface height.
    readonly property real visualSurfaceHeight:
        root.settings.pillHeight
        + (root.settings.expandedHeight - root.settings.pillHeight) * root.progress

    // Scale is applied around the content centre.
    // Divide to obtain its unscaled layout height.
    readonly property real layoutHeight: visualSurfaceHeight / Math.max(contentScale, 0.001)

    // Date reveal follows the same progress.
    readonly property real currentDateSpacing: root.settings.dateSpacing * root.progress

    readonly property real currentHeaderHeight:
        root.settings.pillHeight
        + (root.settings.hoverContentHeaderHeight - root.settings.pillHeight) * root.progress

    readonly property real currentContentVerticalInset: root.settings.hoverContentVerticalInset * root.progress

    readonly property real currentDateHeight:
        Math.max(0, layoutHeight - currentHeaderHeight - currentDateSpacing - currentContentVerticalInset * 2)

    // =================================
    // OPTICAL VERTICAL BALANCE
    // =================================
    //
    // Boxes are centred, glyphs are not: the date's line box has empty space
    // under its baseline and the header's box is taller than the logo. The
    // visible gap above the header and below the date are measured at full
    // expansion and the content is shifted by half of their difference so
    // both read equal (see LayoutMath.opticalBalanceOffset).

    FontMetrics {
        id: dateMetrics

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.dateFontSize
        font.weight: root.settings.normalFontWeight
    }

    FontMetrics {
        id: clockMetrics

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.clockFontSize
        font.weight: root.settings.mediumFontWeight
    }

    readonly property real headerBoxHeight: root.settings.hoverContentHeaderHeight

    // Top-most visible pixel of the header: the logo or the clock digits.
    readonly property real visibleTopGap:
        Math.min(
            (headerBoxHeight - root.settings.logoSize) / 2,
            root.settings.capTopGap(
                headerBoxHeight,
                clockMetrics.height,
                clockMetrics.ascent,
                clockMetrics.capitalHeight
            )
        )

    readonly property real visibleBottomGap:
        root.settings.baselineBottomGap(
            Math.max(root.settings.dateFontSize + 2, 12),
            dateMetrics.height,
            dateMetrics.ascent
        )

    readonly property real opticalOffset:
        root.settings.hoverContentOpticalOffset
        + root.settings.opticalBalanceOffset(visibleTopGap, visibleBottomGap)

    // =================================
    // CONTENT GEOMETRY
    // =================================

    implicitWidth: expandedContentWidth
    implicitHeight: layoutHeight

    width: implicitWidth
    height: implicitHeight

    scale: contentScale

    transformOrigin: Item.Center

    // =================================
    // CONTENT LAYOUT
    // =================================

    // ---------------------------------
    // MEDIA: COVER (LEFT)
    // ---------------------------------

    CoverArtwork {
        id: idleCover

        settings: root.settings

        x: root.contentLeft + root.cover.edge
        anchors.verticalCenter: parent.verticalCenter

        diameter: root.cover.art
        decodeDiameter: Math.max(root.settings.mediaCover(0, root.decor.art, root.decor.padding).art,
                                 root.settings.mediaCover(1, root.decor.art, root.decor.padding).art)
        source: root.mediaArtUrl

        // A circle while idle, a rounded square once the surface is hovered;
        // follows the same progress as the surface growth.
        radiusRatio: 0.5 + (root.settings.mediaCoverHoverRatio - 0.5) * root.progress
        smoothness: root.settings.cornerSmoothness * root.progress

        glyphColor: root.settings.idleColors.clockColor

        opacity: root.mediaVisible ? (root.mediaPlaying ? 1.0 : 0.72) : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Column {

        x: root.contentLeft + root.sideWidth
        anchors.verticalCenter: parent.verticalCenter

        // Optical vertical alignment.
        anchors.verticalCenterOffset: -root.opticalOffset * root.progress

        width: root.currentTextWidth

        spacing: root.currentDateSpacing

        // ---------------------------------
        // LOGO + CLOCK
        // ---------------------------------

        Row {
            id: contentRow

            anchors.horizontalCenter: parent.horizontalCenter

            height: root.currentHeaderHeight
            spacing: root.settings.itemSpacing

            // Both children take the header's own height. Their implicit
            // height is the pill height (30), taller than the expanded
            // header (24); top-aligned in the Row, their glyphs sat 3 px low.
            PrivacyDot {
                id: microphoneDot

                settings: root.settings
                slotHeight: contentRow.height
                active: root.microphoneInUse
                color: "#FF453A"
            }

            OsLogo {
                id: osLogo

                height: contentRow.height

                settings: root.settings

                // Hidden content (a level HUD, a badge) takes no click: the
                // logo opened the dashboard while it could not be seen (R53).
                onActivated: {
                    if (root.opacity > 0.5)
                        root.logoActivated()
                }
            }

            Clock {
                id: clockItem

                height: contentRow.height

                settings: root.settings
                timeSource: root.timeSource
            }

            // Part of the header group, so the group stays centred with it.
            PowerIndicator {
                id: powerIndicator

                height: contentRow.height

                settings: root.settings
                mode: root.chargeMode
            }

            PrivacyDot {
                id: recordingDot

                settings: root.settings
                slotHeight: contentRow.height
                active: root.screenRecording
                color: "#FF9F0A"
            }
        }

        // ---------------------------------
        // DATE
        // ---------------------------------

        IdleDate {
            id: dateContent

            settings: root.settings
            timeSource: root.timeSource

            revealProgress: root.progress

            width: parent.width
            height: root.currentDateHeight
        }
    }
}