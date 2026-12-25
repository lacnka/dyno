
import QtQuick
import QtQuick.Effects
import "../../layout"
import ".."
import "../../theme"

Item {
    id: root

    // A previous / play / next button: dimmed and inert when the player cannot do it.
    component MediaButton: Item {
        id: button

        property bool can: false
        property url source: ""
        property real iconSize: root.settings.controlCentreMediaIconSize

        signal tapped()

        width: root.settings.controlCentreMediaControlButtonSize
        height: width
        opacity: can ? 1.0 : root.settings.controlCentreMediaDisabledOpacity

        AdaptiveIcon {
            anchors.centerIn: parent
            settings: root.settings
            width: button.iconSize
            height: width
            source: button.source
            // The same colour as the other media buttons (R53).
            tintColor: root.controlColor
        }

        TapHandler {
            enabled: button.can
            onTapped: button.tapped()
        }
    }

    required property var settings
    required property var manager

    property real sharedSurfaceRadius: settings.controlCentreRadius

    height: settings.controlCentreMediaHeight

    // Both sizes draw the artwork as a blurred, darkened, rounded card
    // background with the content on top. The large card additionally uses a
    // bigger thumbnail and stacks its content.
    readonly property bool large: settings.controlCentreMediaLarge

    // For tests (geometry of the parts).
    readonly property alias artworkItem: artworkFrame
    readonly property alias infoItem: information
    readonly property alias controlsItem: playbackControls
    readonly property alias progressItem: progressTrack

    // The card is always dark enough for white: the blurred, darkened artwork
    // when there is one, otherwise the accent's header card (R56), whose
    // tones keep white text at 4.6:1 on every palette.
    readonly property bool overArtwork: backgroundArtwork.status === Image.Ready

    readonly property color primaryText: "#FFFFFF"

    readonly property color secondaryText: overArtwork ? "#D8D8D8" : heroBackground.inkSoft

    readonly property color controlColor: "#FFFFFF"

    // One grid for every part (R42): the same inset on all four sides; the
    // artwork, the text and (compact) the controls share one centre line;
    // the progress bar is as far below the content as the inset.
    readonly property real contentInset: large ? 14 : settings.controlCentreMediaArtworkInset

    readonly property real progressGap: contentInset

    // Compact: the artwork fills the height left above the progress bar.
    readonly property real artworkSize:
        large
        ? 88
        : Math.max(40, height - contentInset * 2 - progressGap - settings.controlCentreMediaProgressHeight)

    // Vertical centre of the artwork row.
    readonly property real rowCentre: contentInset + artworkSize / 2

    readonly property real progress:
        manager.mediaLength > 0
        ? Math.max(0, Math.min(1, manager.mediaPosition / manager.mediaLength))
        : 0

    // =================================
    // MAIN CARD
    // =================================

    SmoothRectangle {
        id: cardSurface

        anchors.fill: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )
        smoothness: root.settings.cornerSmoothness
        color: root.settings.islandColors.controlCentre.card

        antialiasing: true
        clip: true

        PopupHero {
            id: heroBackground

            anchors.fill: parent
            visible: !root.overArtwork

            accent: root.settings.islandColors.controlCentre.accent
            radius: cardSurface.radius
            smoothness: root.settings.cornerSmoothness
        }

        // =================================
        // BACKGROUND ARTWORK
        // =================================

        Image {
            id: backgroundArtwork

            anchors.fill: parent

            visible: false

            source: root.manager.mediaTrackArtUrl

            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true

            onStatusChanged: {
                if (status === Image.Error)
                    console.warn("[Media Card] Background artwork failed:", source)
            }
        }

        Item {
            id: backgroundMask

            anchors.fill: parent

            visible: false
            layer.enabled: true
            layer.smooth: true

            SmoothRectangle {
                anchors.fill: parent

                radius: cardSurface.radius
                smoothness: root.settings.cornerSmoothness

                antialiasing: true
            }
        }

        MultiEffect {
            anchors.fill: parent

            visible: root.overArtwork

            source: backgroundArtwork

            autoPaddingEnabled: false

            blurEnabled: true
            blur: root.settings.controlCentreMediaBlurAmount
            blurMax: root.settings.controlCentreMediaBlurMax

            // Darken so text and controls stay readable.
            brightness: -root.settings.controlCentreMediaDarken

            maskEnabled: true
            // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            maskSource: backgroundMask
        }

        // Extra scrim: guarantees contrast on very bright artwork.
        SmoothRectangle {
            anchors.fill: parent

            visible: root.overArtwork

            radius: cardSurface.radius
            smoothness: root.settings.cornerSmoothness

            color: "#000000"
            opacity: root.settings.controlCentreMediaScrimOpacity

            antialiasing: true
        }

        // =================================
        // ALBUM ARTWORK
        // =================================

        SmoothRectangle {
            id: artworkFrame

            x: root.contentInset
            y: root.contentInset

            width: root.artworkSize
            height: root.artworkSize

            radius: root.settings.rowRadius(cardSurface.radius, root.contentInset)
            smoothness: root.settings.cornerSmoothness

            color: root.overArtwork
                ? root.settings.islandColors.controlCentre.elevated
                : heroBackground.chip

            antialiasing: true
            clip: true

            Image {
                id: albumArtwork

                anchors.fill: parent

                source: root.manager.mediaTrackArtUrl

                fillMode: Image.PreserveAspectCrop
                asynchronous: true

                visible: false

                sourceSize: Qt.size(root.artworkSize * 2, root.artworkSize * 2)

                onStatusChanged: {
                    if (status === Image.Error)
                        console.warn("[Media Card] Album artwork failed:", source)
                }
            }

            Item {
                id: albumMask

                anchors.fill: parent

                visible: false
                layer.enabled: true
                layer.smooth: true

                SmoothRectangle {
                    anchors.fill: parent

                    radius: artworkFrame.radius
                    smoothness: root.settings.cornerSmoothness

                    antialiasing: true
                }
            }

            MultiEffect {
                anchors.fill: parent

                visible: albumArtwork.status === Image.Ready

                source: albumArtwork

                autoPaddingEnabled: false

                maskEnabled: true
                // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                maskSource: albumMask
            }

            // Artwork fallback.

            AdaptiveIcon {
                anchors.centerIn: parent

                settings: root.settings

                width: root.settings.controlCentreMediaPrimaryIconSize
                height: width

                source: root.settings.controlCentreAssetIconSource("music")

                tintColor: root.controlColor


                visible: albumArtwork.status !== Image.Ready
            }

        }

        // =================================
        // TRACK INFORMATION
        // =================================

        Column {
            id: information

            x: artworkFrame.x
                + artworkFrame.width
                + root.settings.controlCentreMediaContentGap

            // Centred on the artwork.
            y: Math.round(root.rowCentre - height / 2)

            width: Math.max(
                0,
                (root.large ? cardSurface.width - root.contentInset : playbackControls.x)
                    - x
                    - (root.large ? 0 : root.settings.controlCentreMediaContentGap)
            )

            spacing: root.settings.controlCentreMediaInfoSpacing

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text: root.manager.mediaTrackTitle || "Nothing playing"

                color: root.primaryText

                font.family: root.settings.fontFamily

                font.pixelSize: root.settings.controlCentreMediaTitleFontSize + (root.large ? 2 : 0)

                font.weight: root.settings.mediumFontWeight
                font.letterSpacing: root.settings.letterSpacing

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text: root.manager.mediaTrackArtist || "Play music to get started"

                color: root.secondaryText

                font.family: root.settings.fontFamily

                font.pixelSize: root.settings.controlCentreMediaArtistFontSize

                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width

                text: root.manager.mediaTrackAlbum

                color: root.secondaryText

                font.family: root.settings.fontFamily

                font.pixelSize: root.settings.controlCentreMediaAlbumFontSize

                elide: Text.ElideRight
                maximumLineCount: 1

                visible: text !== ""
            }
        }

        // =================================
        // PLAYBACK CONTROLS
        // =================================

        Row {
            id: playbackControls

            width: root.settings.controlCentreMediaControlsWidth

            height: root.settings.controlCentreMediaControlButtonSize

            x: root.large ? Math.round((parent.width - width) / 2) : parent.width - width - root.contentInset

            y: root.large ? progressTrack.y - root.progressGap - height : Math.round(root.rowCentre - height / 2)

            spacing: root.settings.controlCentreMediaControlSpacing

            MediaButton {
                can: root.manager.mediaCanGoPrevious
                source: root.settings.controlCentreAssetIconSource("previous")
                onTapped: root.manager.previousTrack()
            }

            MediaButton {
                can: root.manager.mediaCanTogglePlaying
                source: root.settings.controlCentreAssetIconSource(root.manager.mediaIsPlaying ? "pause" : "play")
                iconSize: root.settings.controlCentreMediaPrimaryIconSize
                onTapped: root.manager.toggleMediaPlayback()
            }

            MediaButton {
                can: root.manager.mediaCanGoNext
                source: root.settings.controlCentreAssetIconSource("next")
                onTapped: root.manager.nextTrack()
            }
        }

        // =================================
        // PLAYBACK PROGRESS
        // =================================

        Rectangle {
            id: progressTrack

            x: root.contentInset

            y: parent.height
                - root.contentInset
                - height

            width: parent.width - root.contentInset * 2

            height: root.settings.controlCentreMediaProgressHeight

            radius: root.settings.capsuleRadius(width, height)

            color: "#40FFFFFF"

            antialiasing: true
            clip: true

            Rectangle {
                width: progressTrack.width * root.progress
                height: parent.height

                radius: parent.radius

                color: "#FFFFFF"

                antialiasing: true
            }
        }
    }
}
