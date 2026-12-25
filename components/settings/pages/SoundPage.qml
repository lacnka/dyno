import QtQuick
import "../../layout"
import ".."

// Settings > Sound: output and input devices, their ports, volume, balance,
// a test sound, the microphone and its test, the volume and output of each
// app, sound card profiles, and why there is no sound when only PipeWire's
// Dummy Output exists (with a fix). Volume and mute come from the same
// service as the Control Centre (wpctl), so both always agree; everything else
// comes from AudioDevicesManager (pactl), which runs only while this page is
// open. Brightness and monitors are on the Display page.
Column {
    id: root

    required property var settings

    // SystemLevelsManager, or null when the window runs without it.
    property var levelsService: null

    // AudioDevicesManager, or null when the window runs without it.
    property var audioService: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "output", label: "Output" }, { id: "input", label: "Input" }, { id: "apps", label: "Apps" }, { id: "advanced", label: "Advanced" }]
    property string currentTab: "output"

    readonly property bool hasService: root.levelsService !== null
    readonly property bool volumeUsable: root.hasService && root.levelsService.volumeAvailable === true
    readonly property bool hasAudio: root.audioService !== null
    readonly property bool audioUsable: root.hasAudio && root.audioService.available === true
    readonly property var currentInput: root.audioUsable ? root.audioService.currentInput : null
    readonly property var currentOutput: root.audioUsable ? root.audioService.currentOutput : null
    readonly property var diagnosis: root.hasAudio && root.audioService.loaded ? root.audioService.diagnosis : null
    // A balanced output keeps its balance only when the volume goes through
    // pactl with both levels; otherwise the Control Centre's path is used.
    readonly property bool balanced:
        root.currentOutput !== null && root.currentOutput.stereo && root.currentOutput.balance !== 0

    function portOptions(device) {
        return (device ? device.ports : []).map(port => ({
            value: port.name,
            label: port.available ? port.label : port.label + " (unplugged)"
        }))
    }

    function profileOptions(card) {
        return card.profiles.map(profile => ({
            value: profile.name,
            label: profile.available || profile.name === card.activeProfile ? profile.label : profile.label + " (unavailable)"
        }))
    }

    function fixLabel(d) {
        if (!d || d.action === "")
            return ""
        return d.action === "profile" ? "Turn it on" : "Restart the sound system"
    }

    function deviceOptions(devices) {
        return (devices || []).map(device => ({
            value: device.name,
            label: device.label,
            icon: device.icon
        }))
    }

    // The service reads the levels when the page opens and keeps them current
    // only while this page is shown (the window tells the shell).
    Component.onCompleted: if (root.hasService) root.levelsService.refresh()

    // Only a Dummy Output, or no sound server: what is wrong and the fix.
    SettingsBanner {
        settings: root.settings
        visible: root.diagnosis !== null

        heading: root.diagnosis ? root.diagnosis.title : ""
        detail: root.diagnosis ? root.diagnosis.detail : ""
        tone: root.diagnosis && root.diagnosis.action === "" ? "error" : "warning"
        actionLabel: root.fixLabel(root.diagnosis)
        busy: root.hasAudio && root.audioService.restarting

        onActionClicked: root.audioService.fix()
    }

    SettingsTabPane {
        tab: "output"

        PageStage {
            settings: root.settings
            mode: "sound"
            level: root.volumeUsable ? root.levelsService.volume / 100 : 0.6
            label: root.volumeUsable ? "Volume " + Math.round(root.levelsService.volume) + " %" : ""
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.audioUsable && root.audioService.outputs.length > 0

            title: "Output device"
            description: "Where sound plays: speakers, headphones or a monitor."
            icon: root.audioUsable && root.audioService.currentOutput
                ? root.audioService.currentOutput.icon
                : "sound"

            options: root.deviceOptions(root.audioUsable ? root.audioService.outputs : [])
            value: root.audioUsable && root.audioService.currentOutput ? root.audioService.currentOutput.name : ""

            onValueEdited: next => root.audioService.setDefaultOutput(next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.currentOutput !== null && root.currentOutput.ports.length > 1

            title: "Output port"
            description: "Which connector of this device plays: speakers, headphones, line out."
            icon: "cable"

            options: root.portOptions(root.currentOutput)
            value: root.currentOutput ? root.currentOutput.activePort : ""

            onValueEdited: next => root.audioService.setPort("sink", root.currentOutput.name, next)
        }

        SettingsSlider {
            settings: root.settings
            visible: root.volumeUsable

            title: "Volume"
            icon: "sound"
            description: "Output volume of the default speakers or headphones."

            value: root.volumeUsable ? root.levelsService.volume : 0

            minimum: 0
            maximum: 100
            stepSize: 1
            unit: " %"

            onValueEdited: value => {
                if (root.balanced)
                    root.audioService.setOutputVolume(Math.round(value))
                else
                    root.levelsService.setVolume(Math.round(value))
            }
        }

        SettingsMovedLink {
            settings: root.settings
            visible: root.currentOutput !== null && root.currentOutput.stereo && !root.currentOutput.dummy
            name: "Balance"
            page: "accessibility"
            tab: "hearing"
            target: "Balance"
        }

        SettingsToggle {
            settings: root.settings
            visible: root.volumeUsable

            title: "Mute"
            icon: "muted"
            description: "Silence the output without changing the volume."

            value: root.volumeUsable ? root.levelsService.muted : false

            onValueEdited: value =>
                root.levelsService.toggleMute()
        }

        Row {
            visible: root.currentOutput !== null && !root.currentOutput.dummy
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Play a test sound"
                icon: "play"
                enabled: root.hasAudio && root.audioService.testingOutput === ""

                onClicked: root.audioService.testOutput(root.currentOutput.name)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.hasAudio && root.audioService.testingOutput !== "" ? "Left, then right…" : "A tone on the left, then on the right."
                color: root.settings.popupColors.common.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: root.settings.normalFontWeight
            }
        }

        SettingsHint {
            settings: root.settings
            visible: !root.volumeUsable
            text: root.hasService
                ? "Volume control is not available. It needs PipeWire with the wpctl command; check the About page."
                : "Volume control is not available in this window."
        }

        // =================================
        // INPUT
        // =================================
    }

    SettingsTabPane {
        tab: "input"

        PageStage {
            settings: root.settings
            mode: "sound"
            level: root.currentInput ? Math.max(0, root.currentInput.volume) / 100 : 0.6
            label: root.currentInput ? "Microphone " + Math.round(Math.max(0, root.currentInput.volume)) + " %" : ""
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.audioUsable && root.audioService.inputs.length > 0

            title: "Input device"
            description: "The microphone apps record from."
            icon: root.currentInput ? root.currentInput.icon : "mic"

            options: root.deviceOptions(root.audioUsable ? root.audioService.inputs : [])
            value: root.currentInput ? root.currentInput.name : ""

            onValueEdited: next => root.audioService.setDefaultInput(next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.currentInput !== null && root.currentInput.ports.length > 1

            title: "Input port"
            description: "Which connector records: the built-in microphone, a headset or line in."
            icon: "cable"

            options: root.portOptions(root.currentInput)
            value: root.currentInput ? root.currentInput.activePort : ""

            onValueEdited: next => root.audioService.setPort("source", root.currentInput.name, next)
        }

        SettingsSlider {
            settings: root.settings
            visible: root.currentInput !== null

            title: "Microphone volume"
            icon: "mic"
            description: "How loud the microphone records."

            enabled: root.currentInput !== null && !root.currentInput.muted

            value: root.currentInput ? Math.max(0, root.currentInput.volume) : 0

            minimum: 0
            maximum: 100
            stepSize: 1
            unit: " %"

            onValueEdited: value => root.audioService.setInputVolume(Math.round(value))
        }

        SettingsToggle {
            settings: root.settings
            visible: root.currentInput !== null

            title: "Mute microphone"
            icon: "muted"
            description: "No app hears the microphone while this is on."

            value: root.currentInput ? root.currentInput.muted : false

            onValueEdited: value => root.audioService.setInputMuted(value)
        }

        Row {
            visible: root.currentInput !== null
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Test the microphone"
                icon: "mic"
                enabled: root.hasAudio && root.audioService.micTest === "" && root.audioService.micTestFile !== ""
                    && root.currentInput !== null && !root.currentInput.muted

                onClicked: root.audioService.testMicrophone(root.currentInput.name)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: !root.hasAudio ? ""
                    : root.audioService.micTest === "recording" ? "Recording… say something."
                    : root.audioService.micTest === "playing" ? "Playing it back…"
                    : "Records 3 seconds, plays them back, then deletes them."
                color: root.audioService && root.audioService.micTest !== "" ? root.settings.popupColors.common.accent : root.settings.popupColors.common.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: root.settings.normalFontWeight
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.audioUsable && root.audioService.inputs.length === 0
            text: "No microphone was found."
        }

        // =================================
        // APPS
        // =================================
    }

    SettingsTabPane {
        tab: "apps"

        SettingsTabIntro {
            settings: root.settings
            text: "The volume of each app that is playing sound now."
        }

        Repeater {
            // By number: a new list of the server must not take the slider out of
            // the hand that drags it (R75).
            model: KeyedRows {
                keys: root.audioUsable ? root.audioService.streams.map(s => String(s.index)) : []
            }

            delegate: Item {
                id: appRow

                required property string key

                readonly property var modelData: root.audioService.streams.find(s => String(s.index) === appRow.key)
                    || { index: -1, label: "", detail: "", muted: false, volume: 0, sink: -1 }

                // For the boxed list and the window's search.
                readonly property string title: modelData.label

                width: root.width
                // With the dropdown under the slider, the row gets as much air
                // under the dropdown as there is above the slider's title, so
                // it stays even with any font.
                height: appSlider.height
                    + (playOn.visible ? playOn.height + Math.max(0, appSlider.topAir - playOn.bottomAir) : 0)

                SettingsSlider {
                    id: appSlider

                    anchors.left: parent.left
                    anchors.right: muteButton.left
                    anchors.rightMargin: 8

                    settings: root.settings

                    title: appRow.modelData.label
                    description: appRow.modelData.detail
                    icon: "apps"

                    enabled: !appRow.modelData.muted

                    value: Math.max(0, Math.min(root.audioService.maximumPercent, appRow.modelData.volume))
                    minimum: 0
                    maximum: 100
                    stepSize: 1
                    unit: " %"

                    onValueEdited: value =>
                        root.audioService.setStreamVolume(appRow.modelData.index, Math.round(value))
                }

                SettingsIconButton {
                    id: muteButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    settings: root.settings
                    icon: appRow.modelData.muted ? "muted" : "sound"
                    label: appRow.modelData.muted ? "Unmute " + appRow.modelData.label : "Mute " + appRow.modelData.label

                    onClicked: root.audioService.setStreamMuted(appRow.modelData.index, !appRow.modelData.muted)
                }

                // With more than one output, each app can play on its own.
                SettingsDropdown {
                    id: playOn

                    anchors.top: appSlider.bottom
                    width: parent.width
                    visible: root.audioService.outputs.filter(d => !d.dummy).length > 1

                    settings: root.settings
                    title: ["Play", appRow.modelData.label, "on"].join(" ")
                    icon: "headphones"

                    options: root.deviceOptions(root.audioService.outputs.filter(d => !d.dummy))
                    value: {
                        const sink = root.audioService.outputs.find(d => d.index === appRow.modelData.sink)
                        return sink ? sink.name : ""
                    }

                    onValueEdited: next => root.audioService.moveStream(appRow.modelData.index, next)
                }
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.audioUsable && root.audioService.streams.length === 0
            text: "No app is playing sound right now."
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasAudio && root.audioService.loaded && !root.audioService.available
            text: root.hasAudio
                ? "Devices, the microphone and app volumes are not available. " + root.audioService.problem
                : ""
        }

        // =================================
        // SOUND CARDS
        // =================================
    }

    SettingsTabPane {
        tab: "advanced"

        SettingsSection {
            settings: root.settings
            visible: root.audioUsable && root.audioService.cards.length > 0
            heading: "Sound cards"
            description: "A card's profile decides which outputs and inputs it offers (analog, HDMI, headset…). Off gives none."
            icon: "soundcard"
        }

        Repeater {
            model: KeyedRows {
                keys: root.audioUsable ? root.audioService.cards.map(c => c.name) : []
            }

            delegate: SettingsDropdown {
                id: cardRow

                required property string key

                readonly property var modelData: root.audioService.cards.find(c => c.name === cardRow.key)
                    || { name: "", label: "", off: false, activeProfile: "", profiles: [] }

                settings: root.settings
                title: modelData.label
                description: modelData.off ? "Off: this card plays and records nothing." : "Profile"
                icon: "soundcard"

                options: root.profileOptions(modelData)
                value: modelData.activeProfile

                onValueEdited: next => root.audioService.setCardProfile(modelData.name, next)
            }
        }

        // =================================
        // TROUBLESHOOTING
        // =================================

        SettingsSection {
            settings: root.settings
            visible: root.hasAudio
            heading: "Troubleshooting"
            icon: "reset"
        }

        Row {
            visible: root.hasAudio
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Restart the sound system"
                icon: "reset"
                enabled: root.hasAudio && !root.audioService.restarting

                onClicked: root.audioService.restartSoundSystem()
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasAudio
            text: root.hasAudio && root.audioService.message !== ""
                ? root.audioService.message
                : "Restarts PipeWire, its PulseAudio part and WirePlumber for your user (no password). Apps playing sound may need to start playing again."
        }
    }
}
