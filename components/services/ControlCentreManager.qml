import QtQuick
import "../data/ToggleRequirements.js" as ToggleRequirements

QtObject {
    id: root

    // =================================
    // SERVICE REFERENCES
    // =================================

    // The popup asks this one itself.
    required property var connectivityService
    required property var mediaService
    required property var systemActionsService

    required property var quickToggleService
    required property var levelsService

    // Optional: CapabilityManager. Without it every toggle counts as usable.
    property var capabilityService: null

    // The Settings window at a page ("" where it was).
    signal settingsRequested(string page)

    // Programs a quick toggle needs (ToggleRequirements.js); a toggle whose
    // program is missing is dimmed and inert.
    function toggleNote(toggleId) {
        if (!root.capabilityService)
            return ""

        return ToggleRequirements.note(toggleId, name => root.capabilityService.has(name))
    }

    // =================================
    // VOLUME AND BRIGHTNESS
    // =================================

    readonly property int volumeLevel: levelsService.volume
    readonly property bool volumeMuted: levelsService.muted
    readonly property bool volumeAvailable: levelsService.volumeAvailable
    readonly property int volumeOutput: levelsService.volumeOutput
    readonly property int brightnessLevel: levelsService.brightness
    readonly property bool brightnessAvailable: levelsService.brightnessAvailable
    readonly property string brightnessScreen: levelsService.brightnessScreen

    function setVolume(percent) {
        return levelsService.setVolume(percent)
    }

    function toggleMute() {
        return levelsService.toggleMute()
    }

    function setBrightness(percent) {
        return levelsService.setBrightness(percent)
    }

    // =================================
    // SYSTEM ACTIONS
    // =================================

    readonly property bool systemActionBusy: systemActionsService.busy

    readonly property string systemActionError: systemActionsService.lastError

    signal systemActionFinished(string action, bool success, string message)

    signal systemActionDispatched(string action)

    function runSystemAction(action) {
        return systemActionsService.runAction(action)
    }

    // =================================
    // SYSTEM ACTION CONNECTIONS
    // =================================

    // Explicitly assigned to a QtObject property.

    property var systemActionsConnections: Connections {

        target: root.systemActionsService

        function onActionFinished(action, success, message) {

            root.systemActionFinished(action, success, message)
        }

        function onActionDispatched(action) {

            root.systemActionDispatched(action)
        }
    }

    // =================================
    // MEDIA MANAGEMENT
    // =================================

    readonly property string mediaTrackTitle: mediaService.trackTitle

    readonly property string mediaTrackArtist: mediaService.trackArtist

    readonly property string mediaTrackAlbum: mediaService.trackAlbum

    readonly property string mediaTrackArtUrl: mediaService.trackArtUrl

    readonly property bool mediaIsPlaying: mediaService.isPlaying

    readonly property bool mediaCanGoPrevious: mediaService.canGoPrevious

    readonly property bool mediaCanGoNext: mediaService.canGoNext

    readonly property bool mediaCanTogglePlaying: mediaService.canTogglePlaying

    readonly property real mediaPosition: mediaService.position

    readonly property real mediaLength: mediaService.length

    function previousTrack() {
        return mediaService.previous()
    }

    function toggleMediaPlayback() {
        return mediaService.togglePlayback()
    }

    function nextTrack() {
        return mediaService.next()
    }

    // =================================
    // QUICK TOGGLES
    // =================================

    readonly property bool quickToggleDndEnabled: quickToggleService.dndEnabled

    readonly property bool quickToggleDndBusy: quickToggleService.dndBusy

    readonly property bool quickToggleCaffeineEnabled: quickToggleService.caffeineEnabled

    readonly property bool quickToggleScreenshotBusy: quickToggleService.screenshotBusy

    readonly property bool quickToggleRecordingActive: quickToggleService.recordingActive
    readonly property bool quickToggleRecordingStopping: quickToggleService.recordingStopping

    readonly property int quickToggleRecordingCountdown: quickToggleService.recordingCountdown

    readonly property bool quickToggleRecordingBusy:
    quickToggleService.recordingBusy

    readonly property bool quickToggleRecordingMicEnabled: quickToggleService.recordingMicEnabled

    function toggleQuickDnd() {
        quickToggleService.toggleDnd()
    }

    function toggleQuickCaffeine() {
        quickToggleService.toggleCaffeine()
    }

    function captureQuickScreenshot() {
        quickToggleService.captureScreenshot()
    }

    function toggleQuickRecording() {
        quickToggleService.toggleRecording()
    }

    function setQuickToggleRecordingMicEnabled(enabled) {
        return quickToggleService.setRecordingMicEnabled(enabled)
    }

    function openQuickLocalSend() {
        quickToggleService.openLocalSend()
    }
}