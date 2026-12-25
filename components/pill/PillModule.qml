import QtQuick
import "../layout"
import "../media"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property var inputManager
    required property var powerManager

    // Currently active popup module.
    property string activeModuleId: ""

    // Mini media player (IdleTransientManager): the cover sits on the left end
    // of the module, like on the idle surface, and takes no room without a
    // track. The waveform has its own pill (WaveformPill) and is not shown
    // here (R53).
    property bool mediaPresent: false
    property bool mediaPlaying: false
    property url mediaArtUrl: ""

    // Privacy dots: red before the OS logo while an app uses the microphone,
    // orange at the right end while the screen is being recorded.
    property bool microphoneInUse: false
    property bool screenRecording: false

    readonly property alias microphoneDot: microphoneDot
    readonly property alias recordingDot: recordingDot

    signal moduleRequested(string moduleId)

    // =================================
    // MODULE DIMENSIONS
    // =================================

    // Same cover size as the idle surface; the taller module
    // keeps the cover concentric with the rounded end.
    readonly property var decor: settings.mediaDecor(settings.pillHeight, 0)

    readonly property real mediaEdge: (settings.moduleHeight - decor.art) / 2

    readonly property real leadingWidth:
        mediaPresent
        ? mediaEdge + decor.art + settings.itemSpacing
        : settings.moduleHorizontalPadding

    readonly property real trailingWidth: settings.moduleHorizontalPadding

    implicitWidth: leadingWidth + moduleRow.implicitWidth + trailingWidth

    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    Row {
        id: moduleRow

        // Keep the natural width of all modules.
        width: implicitWidth
        height: parent.height

        // Always center the same-width module group (cover included) and
        // keep it beside the cover.
        x: (parent.width - root.implicitWidth) / 2 + root.leadingWidth
        y: 0

        // Never distribute extra surface width into gaps.
        spacing: root.settings.moduleSpacing

        PrivacyDot {
            id: microphoneDot

            settings: root.settings
            slotHeight: parent.height
            active: root.microphoneInUse
            color: "#FF453A"
        }

        // OS logo opens System Information.
        ModuleButton {
            

            tintIcon: true

            settings: root.settings

            moduleId: "system-info"
            active: root.activeModuleId === "system-info"

            imageSource: root.settings.useOsLogoForSystemButton
                         ? root.settings.resolvedOsLogoSource
                         : root.settings.systemInfoIconSource

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Clock and date open Calendar & Clock.
        ClockDate {


            settings: root.settings
            timeSource: root.timeSource

            active: root.activeModuleId === "calendar-clock"

            onActivated: root.moduleRequested("calendar-clock")
        }

        //weather    
        ModuleButton {


            settings: root.settings

            moduleId: "weather"
            imageSource: root.settings.weatherIconSource

            active: root.activeModuleId === "weather"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        //battery
        ModuleButton {

            id: batteryButton

            settings: root.settings

            moduleId: "power-management"

            // iOS-style glyph with the percentage inside; no text label.
            // The glyph is drawn smaller than the other icons; the number
            // keeps the size it has on a full-size glyph.
            readonly property real batteryHeight: Math.round(glyphHeight * 0.84)

            iconSlotWidth: Math.round(batteryHeight * 97.5 / 46)

            iconContent: Component {
                BatteryIcon {
                    anchors.centerIn: parent

                    settings: root.settings

                    height: batteryButton.batteryHeight
                    numberPixelSize: batteryButton.glyphHeight * 29 / 46

                    percent: root.powerManager ? root.powerManager.batteryPercentage : -1
                    charging: !!root.powerManager && root.powerManager.chargeMode === "charging"
                    tintColor: batteryButton.iconColor
                    // The pill's text follows the appearance mode; album-artwork tinting must not flip the fill.
                    darkSurface: root.settings.isDarkAppearance
                }
            }

            active: root.activeModuleId === "power-management"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Input & Keyboard
        KeyboardIndicator {


            settings: root.settings
            inputManager: root.inputManager

            active: root.activeModuleId === "input-keyboard"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Control Centre
        ModuleButton {


            settings: root.settings

            moduleId: "control-centre"
            imageSource: root.settings.controlCentreIconSource
            
            active: root.activeModuleId === "control-centre"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        PrivacyDot {
            id: recordingDot

            settings: root.settings
            slotHeight: parent.height
            active: root.screenRecording
            color: "#FF9F0A"
        }
    }

    // =================================
    // MEDIA: COVER (LEFT)
    // =================================

    readonly property real contentLeft: (width - implicitWidth) / 2

    CoverArtwork {
        settings: root.settings

        x: root.contentLeft + root.mediaEdge
        anchors.verticalCenter: parent.verticalCenter

        diameter: root.decor.art
        source: root.mediaArtUrl

        glyphColor: root.settings.pillColors.moduleIconColor

        visible: root.mediaPresent
        opacity: root.mediaPlaying ? 1.0 : 0.7
    }

    // Clicking the cover opens the Control Centre.
    Item {
        x: root.contentLeft
        width: root.leadingWidth
        height: parent.height

        visible: root.mediaPresent

        TapHandler {


            onTapped: root.moduleRequested("control-centre")
        }

        HoverHandler {

            cursorShape: Qt.PointingHandCursor
        }
    }
}
