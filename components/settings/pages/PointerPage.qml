import QtQuick
import ".."
import "../../data/InputSettings.js" as InputSettings

// Settings > Mouse & Touchpad, in five tabs: Mouse, Touchpad, Gestures,
// Cursor and Test. Every control reads the value Hyprland has now and, when
// changed, sends only that option (InputOptionsManager). The pictures act a
// change out once and then rest. The list of mice and touchpads and the list
// of cursor themes are read when their tab is opened, never polled.
Column {
    id: root

    required property var settings

    // InputOptionsManager, or null when the window runs without it.
    property var inputOptionsManager: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [
        { id: "mouse", label: "Mouse" },
        { id: "touchpad", label: "Touchpad" },
        { id: "gestures", label: "Gestures" },
        { id: "cursor", label: "Cursor" },
        { id: "test", label: "Test" }
    ]
    property string currentTab: "mouse"

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective:
        root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var devices: root.hasOptions ? root.inputOptionsManager.devices : []
    readonly property var mice: root.devices.filter(d => !d.touchpad)
    readonly property var touchpads: root.devices.filter(d => d.touchpad)

    readonly property var mouseOptions: [
        "mouseSpeed", "mouseAcceleration", "mouseNaturalScroll", "mouseLeftHanded",
        "mouseScrollSpeed", "focusFollowsMouse"
    ]

    readonly property var touchpadOptions: [
        "touchpadTapToClick", "touchpadTapAndDrag", "touchpadNaturalScroll",
        "touchpadDisableWhileTyping", "touchpadScrollSpeed", "touchpadMiddleEmulation",
        "touchpadClickFingers", "touchpadTapButtonMap", "touchpadDragLock", "touchpadThreeFingerDrag"
    ]

    readonly property var gestureOptions: InputSettings.GESTURE_KEYS.concat([
        "swipeDistance", "swipeInvert", "swipeCancelRatio", "swipeMinSpeed", "swipeCreateNew", "swipeForever"
    ])

    readonly property var cursorOptions: ["cursorTheme"]

    // What the gesture choices are called on screen.
    readonly property var upDownChoices: [
        { value: "off", label: "Nothing" },
        { value: "control-centre", label: "Open Control Centre" },
        { value: "spotlight", label: "Open Spotlight" },
        { value: "dashboard", label: "Open the dashboard" },
        { value: "notifications", label: "Open notifications" },
        { value: "scratchpad", label: "Show the scratchpad" },
        { value: "fullscreen", label: "Fullscreen window" },
        { value: "float", label: "Float window" }
    ]

    function number(key, fallback) {
        const v = root.effective[key]

        return typeof v === "number" ? v : fallback
    }

    // Sends one option and acts it out in a picture.
    function change(key, value, stage, scene) {
        root.inputOptionsManager.setOption(key, value)

        if (stage && scene !== "")
            Qt.callLater(() => stage.play(scene))
    }

    onCurrentTabChanged: root.readForTab()
    Component.onCompleted: root.readForTab()

    // The lists are read when their tab opens (one read each time).
    function readForTab() {
        if (!root.hasOptions)
            return

        if (root.currentTab === "mouse" || root.currentTab === "touchpad")
            root.inputOptionsManager.readDevices()
        else if (root.currentTab === "cursor" && !root.inputOptionsManager.themesScanned)
            root.inputOptionsManager.scanCursorThemes()
    }

    // The words under the status of the last change.
    component StatusLine: Text {
        visible: root.hasOptions && root.inputOptionsManager.status.length > 0

        width: parent ? parent.width : 400
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasOptions ? root.inputOptionsManager.status : ""

        color:
            root.hasOptions && root.inputOptionsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight

        readonly property bool boxedByItself: true
    }

    SettingsHint {
        settings: root.settings
        visible: !root.hasOptions
        text: "Mouse and touchpad options are not available in this window."
    }

    // =================================
    // MOUSE
    // =================================

    SettingsTabPane {
        tab: "mouse"

        PointerStage {
            id: mouseStage

            visible: root.hasOptions
            settings: root.settings
            mode: "mouse"
            speed: root.number("mouseSpeed", 0)
            leftHanded: root.effective.mouseLeftHanded === true
            naturalScroll: root.effective.mouseNaturalScroll === true
            replayScene: "speed"
        }

        SettingsTabIntro {
            settings: root.settings
            text: "Only what you change here is sent to Hyprland. Everything else stays as " + (root.settings.hyprlandOurs ? "Hyprland has it" : "your hyprland.lua says") + ". Press Play to see a setting in action."
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Pointer"
            icon: "cursor"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Mouse speed"
                icon: "speed"
                description: "Left is slower, right is faster. Zero is Hyprland's normal speed."

                value: root.number("mouseSpeed", 0)
                minimum: -1
                maximum: 1
                stepSize: 0.1
                decimals: 1

                onValueEdited: nextValue => root.change("mouseSpeed", nextValue, mouseStage, "speed")
            }

            SettingsChoice {
                settings: root.settings

                title: "Mouse acceleration"
                icon: "cursor"
                description: "Adaptive goes further when you move fast. Flat moves the same for every speed (good for games)."
                options: [
                    { value: "adaptive", label: "Adaptive" },
                    { value: "flat", label: "Flat (none)" }
                ]
                value: root.effective.mouseAcceleration || "adaptive"

                onValueEdited: nextValue => root.change("mouseAcceleration", nextValue, mouseStage, "speed")
            }

            SettingsChoice {
                settings: root.settings

                title: "Focus follows mouse"
                icon: "focus"
                options: [
                    { value: "0", label: "Click to focus" },
                    { value: "1", label: "Follow the mouse" },
                    { value: "2", label: "Scroll only" }
                ].concat(root.number("focusFollowsMouse", 1) === 3 ? [{ value: "3", label: "Kept apart" }] : [])
                description: root.number("focusFollowsMouse", 1) === 2 ? "The window under the mouse scrolls; a click gives it the keyboard."
                    : root.number("focusFollowsMouse", 1) === 3 ? "The window under the mouse scrolls; the keyboard stays where it is, also after a click." : ""
                value: String(root.number("focusFollowsMouse", 1))

                onValueEdited: nextValue => root.change("focusFollowsMouse", Number(nextValue), null, "")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Buttons and wheel"
            icon: "mouse"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Mouse scroll speed"
                icon: "scroll"
                description: "How far one turn of the wheel scrolls."

                value: root.number("mouseScrollSpeed", 1)
                minimum: 0.1
                maximum: 5
                stepSize: 0.1
                decimals: 1
                unit: "x"

                onValueEdited: nextValue => root.change("mouseScrollSpeed", nextValue, mouseStage, "scroll")
            }

            SettingsToggle {
                settings: root.settings

                title: "Natural scrolling (mouse)"
                icon: "scroll"
                description: "Content follows the wheel, like on a phone."

                value: root.effective.mouseNaturalScroll === true

                onValueEdited: nextValue => root.change("mouseNaturalScroll", nextValue, mouseStage, "scroll")
            }

            SettingsToggle {
                settings: root.settings

                title: "Left-handed mouse"
                icon: "swap"
                description: "Swap the left and right buttons."

                value: root.effective.mouseLeftHanded === true

                onValueEdited: nextValue => root.change("mouseLeftHanded", nextValue, mouseStage, "buttons")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Each mouse"
            icon: "layers"
            description: root.mice.length === 0
                ? "No separate mouse is connected. Plug one in, then open this tab again."
                : "Give one mouse its own settings, for example a gaming mouse without acceleration."
        }

        Column {
            visible: root.hasOptions && root.mice.length > 0
            width: parent.width

            Repeater {
                model: root.mice

                PointerDeviceRow {
                    required property var modelData

                    settings: root.settings
                    manager: root.inputOptionsManager
                    device: modelData
                }
            }
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Reset mouse options"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.mouseOptions)
        }
    }

    // =================================
    // TOUCHPAD
    // =================================

    SettingsTabPane {
        tab: "touchpad"

        PointerStage {
            id: padStage

            visible: root.hasOptions
            settings: root.settings
            mode: "touchpad"
            naturalScroll: root.effective.touchpadNaturalScroll === true
            replayScene: "tap"
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Tapping"
            icon: "touchpad"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsToggle {
                settings: root.settings

                title: "Tap to click"
                icon: "touchpad"
                description: "Tap the touchpad instead of pressing it."

                value: root.effective.touchpadTapToClick === true

                onValueEdited: nextValue => root.change("touchpadTapToClick", nextValue, padStage, "tap")
            }

            SettingsToggle {
                settings: root.settings

                title: "Tap and drag"
                icon: "cursor"
                description: "Tap, then touch again and slide to drag."

                value: root.effective.touchpadTapAndDrag === true

                onValueEdited: nextValue => root.change("touchpadTapAndDrag", nextValue, padStage, "drag")
            }

            SettingsChoice {
                settings: root.settings

                title: "Drag lock"
                icon: "lock"
                description: "Keep dragging for a moment after the finger is lifted, so a long drag can be continued."
                options: [
                    { value: "0", label: "Off" },
                    { value: "1", label: "For a moment" },
                    { value: "2", label: "Until the next tap" }
                ]
                value: String(root.number("touchpadDragLock", 0))

                onValueEdited: nextValue => root.change("touchpadDragLock", Number(nextValue), padStage, "drag")
            }

            SettingsChoice {
                settings: root.settings

                title: "Two- and three-finger taps"
                icon: "touchpad"
                options: [
                    { value: "lrm", label: "Two = right, three = middle" },
                    { value: "lmr", label: "Two = middle, three = right" }
                ]
                value: root.effective.touchpadTapButtonMap || "lrm"

                onValueEdited: nextValue => root.change("touchpadTapButtonMap", nextValue, padStage, "tap")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Scrolling and typing"
            icon: "scroll"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsToggle {
                settings: root.settings

                title: "Natural scrolling (touchpad)"
                icon: "scroll"
                description: "Content follows your fingers, like on a phone."

                value: root.effective.touchpadNaturalScroll === true

                onValueEdited: nextValue => root.change("touchpadNaturalScroll", nextValue, padStage, "twofinger")
            }

            SettingsToggle {
                settings: root.settings

                title: "Ignore touchpad while typing"
                icon: "keyboard"
                description: "Stops the cursor from jumping when a palm brushes the touchpad."

                value: root.effective.touchpadDisableWhileTyping === true

                onValueEdited: nextValue => root.change("touchpadDisableWhileTyping", nextValue, null, "")
            }
        }

        // Less common touchpad options, folded away.
        SettingsExpander {
            visible: root.hasOptions
            settings: root.settings

            title: "More touchpad options"
            description: "Scroll speed, clicks by finger count, three-finger drag and middle button."
            icon: "touchpad"

            SettingsSlider {
                settings: root.settings

                title: "Touchpad scroll speed"
                icon: "speed"
                value: root.number("touchpadScrollSpeed", 1)
                minimum: 0.1
                maximum: 5
                stepSize: 0.1
                decimals: 1
                unit: "x"

                onValueEdited: nextValue => root.change("touchpadScrollSpeed", nextValue, padStage, "twofinger")
            }

            SettingsToggle {
                settings: root.settings

                title: "Click by number of fingers"
                icon: "touchpad"
                description: "Two fingers right-click and three fingers middle-click, instead of pressing in the corners."

                value: root.effective.touchpadClickFingers === true

                onValueEdited: nextValue => root.change("touchpadClickFingers", nextValue, null, "")
            }

            SettingsChoice {
                settings: root.settings

                title: "Three-finger drag"
                icon: "cursor"
                description: "Drag windows and text by sliding several fingers, without pressing."
                options: [
                    { value: "0", label: "Off" },
                    { value: "1", label: "Three fingers" },
                    { value: "2", label: "Four fingers" }
                ]
                value: String(root.number("touchpadThreeFingerDrag", 0))

                onValueEdited: nextValue => root.change("touchpadThreeFingerDrag", Number(nextValue), padStage, "drag")
            }

            SettingsToggle {
                settings: root.settings

                title: "Middle button emulation"
                icon: "mouse"
                description: "Press the left and right buttons together to middle-click."

                value: root.effective.touchpadMiddleEmulation === true

                onValueEdited: nextValue => root.change("touchpadMiddleEmulation", nextValue, null, "")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Each touchpad"
            icon: "layers"
            description: root.touchpads.length === 0
                ? "No touchpad was recognised. Hyprland lists it under its own name; a mouse with an unusual name may appear under Mouse instead."
                : "Give the touchpad its own speed or scrolling, apart from your mice."
        }

        Column {
            visible: root.hasOptions && root.touchpads.length > 0
            width: parent.width

            Repeater {
                model: root.touchpads

                PointerDeviceRow {
                    required property var modelData

                    settings: root.settings
                    manager: root.inputOptionsManager
                    device: modelData
                }
            }
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Reset touchpad options"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.touchpadOptions)
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: root.settings.hyprlandOurs ? "Options are applied at once, and Hyprland loads them itself, also when DynoShell does not run."
                : "Options are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/input-options.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config)."
        }
    }

    // =================================
    // GESTURES
    // =================================

    SettingsTabPane {
        tab: "gestures"

        PointerStage {
            id: gestureStage

            visible: root.hasOptions
            settings: root.settings
            mode: "touchpad"
            fingers: root.number("gestureFingers", 3)
            restFingers: true
            replayScene: "swipe"
            caption: root.number("gestureFingers", 3) + " fingers · "
                + (root.effective.gestureSwipe === "workspace" ? "swipe sideways for the next workspace" : "sideways swipe is off")
        }

        SettingsTabIntro {
            settings: root.settings
            text: root.settings.hyprlandOurs ? "Two gestures on the same fingers and direction cannot both work, so leave out those of your own custom.lua."
                : "Every gesture is off until you choose one. If your hyprland.lua already has gestures (hl.gesture), turn those off first: two gestures on the same fingers and direction cannot both work."
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Gestures"
            icon: "touchpad"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsChoice {
                settings: root.settings

                title: "Fingers for gestures"
                icon: "touchpad"
                description: "Two fingers stay free for scrolling."
                options: [{ value: "3", label: "Three fingers" }, { value: "4", label: "Four fingers" }]
                value: String(root.number("gestureFingers", 3))

                onValueEdited: nextValue => root.change("gestureFingers", Number(nextValue), gestureStage, "swipe")
            }

            SettingsChoice {
                settings: root.settings

                title: "Swipe left or right"
                icon: "layouts"
                options: [{ value: "off", label: "Nothing" }, { value: "workspace", label: "Switch workspace" }]
                value: root.effective.gestureSwipe || "off"

                onValueEdited: nextValue => root.change("gestureSwipe", nextValue, gestureStage, "swipe")
            }

            SettingsChoice {
                settings: root.settings

                title: "Swipe up"
                icon: "arrow-up"
                options: root.upDownChoices
                value: root.effective.gestureUp || "off"

                onValueEdited: nextValue => root.change("gestureUp", nextValue, gestureStage, "up")
            }

            SettingsChoice {
                settings: root.settings

                title: "Swipe down"
                icon: "arrow-down"
                options: root.upDownChoices
                value: root.effective.gestureDown || "off"

                onValueEdited: nextValue => root.change("gestureDown", nextValue, gestureStage, "down")
            }

            SettingsChoice {
                settings: root.settings

                title: "Pinch"
                icon: "size"
                description: "Zoom magnifies around the cursor while you pinch; pinch back to return."
                options: [
                    { value: "off", label: "Nothing" },
                    { value: "zoom", label: "Zoom the screen" },
                    { value: "fullscreen", label: "Fullscreen window" },
                    { value: "float", label: "Float window" }
                ]
                value: root.effective.gesturePinch || "off"

                onValueEdited: nextValue => root.change("gesturePinch", nextValue, gestureStage, "pinch")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Fine-tuning"
            icon: "speed"
            description: "How the workspace swipe feels."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings

                title: "Swipe distance"
                icon: "size"
                description: "How far the fingers travel for a whole workspace. Shorter is quicker."
                value: root.number("swipeDistance", 300)
                minimum: 100
                maximum: 1000
                stepSize: 25
                unit: " px"

                onValueEdited: nextValue => root.change("swipeDistance", nextValue, gestureStage, "swipe")
            }

            SettingsSlider {
                settings: root.settings

                title: "Swipe needed to switch"
                icon: "balance"
                description: "Let go before this part of the way and the workspace snaps back."
                value: Math.round(root.number("swipeCancelRatio", 0.5) * 100)
                minimum: 10
                maximum: 90
                stepSize: 5
                unit: "%"

                onValueEdited: nextValue => root.change("swipeCancelRatio", nextValue / 100, gestureStage, "swipe")
            }

            SettingsSlider {
                settings: root.settings

                title: "Flick speed"
                icon: "wind"
                description: "A flick faster than this always switches, however short. Lower switches more easily."
                value: root.number("swipeMinSpeed", 30)
                minimum: 0
                maximum: 200
                stepSize: 5

                onValueEdited: nextValue => root.change("swipeMinSpeed", nextValue, gestureStage, "swipe")
            }

            SettingsToggle {
                settings: root.settings

                title: "Invert swipe direction"
                icon: "swap"
                description: "On (Hyprland's normal): the workspaces follow your fingers."
                value: root.effective.swipeInvert === true

                onValueEdited: nextValue => root.change("swipeInvert", nextValue, gestureStage, "swipe")
            }

            SettingsToggle {
                settings: root.settings

                title: "New workspace at the end"
                icon: "layouts"
                description: "Swiping past the last workspace makes a new one."
                value: root.effective.swipeCreateNew === true

                onValueEdited: nextValue => root.change("swipeCreateNew", nextValue, null, "")
            }

            SettingsToggle {
                settings: root.settings

                title: "Swipe past several workspaces"
                icon: "repeat"
                description: "A long swipe keeps going instead of stopping at the next one."
                value: root.effective.swipeForever === true

                onValueEdited: nextValue => root.change("swipeForever", nextValue, null, "")
            }
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Turn off all gestures"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.gestureOptions)
        }
    }

    // =================================
    // CURSOR
    // =================================

    SettingsTabPane {
        tab: "cursor"

        PointerStage {
            id: cursorStage

            visible: root.hasOptions
            settings: root.settings
            mode: "mouse"
            cursorScale: root.hasOptions ? root.inputOptionsManager.cursorNow.size / 24 : 1
            cursorPicture: root.hasOptions ? root.inputOptionsManager.cursorPreviews[root.inputOptionsManager.cursorNow.theme] : undefined
            replayScene: "find"
            caption: root.hasOptions
                ? root.inputOptionsManager.cursorNow.theme + " · " + root.inputOptionsManager.cursorNow.size + " px"
                : ""
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Theme"
            icon: "palette"
            description: root.hasOptions && root.inputOptionsManager.scanningThemes
                ? "Looking for cursor themes…"
                : root.hasOptions && root.inputOptionsManager.themesScanned && root.inputOptionsManager.cursorThemes.length === 0
                ? "No cursor themes were found in your icon folders."
                : "Installed cursor themes. A click uses one at once."
        }

        CursorThemeGrid {
            visible: root.hasOptions
            settings: root.settings
            themes: root.hasOptions ? root.inputOptionsManager.cursorThemes : []
            previews: root.hasOptions ? root.inputOptionsManager.cursorPreviews : ({})
            current: root.hasOptions && root.inputOptionsManager.values.cursorTheme !== undefined
                ? root.inputOptionsManager.values.cursorTheme : ""
            sessionTheme: root.hasOptions ? root.inputOptionsManager.sessionCursorTheme : ""

            onPicked: name => {
                if (name === "")
                    root.inputOptionsManager.resetOption("cursorTheme")
                else
                    root.change("cursorTheme", name, cursorStage, "find")
            }
        }

        SettingsMovedLink {
            visible: root.hasOptions
            settings: root.settings
            name: "Cursor size, hiding and Find my cursor"
            verb: "have moved to"
            page: "accessibility"
            tab: "vision"
            target: "Cursor size"
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Reset cursor theme"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.cursorOptions)
        }
    }

    // =================================
    // TEST
    // =================================

    SettingsTabPane {
        tab: "test"

        SettingsTabIntro {
            settings: root.settings
            text: "Try your mouse or touchpad in the box: buttons light up on the mouse, a second click tells you if it counts as a double-click, and the wheel fills the meter."
        }

        PointerTestArea {
            id: testArea
            settings: root.settings
        }

        SettingsButton {
            settings: root.settings

            label: "Clear the test"
            icon: "reset"

            onClicked: testArea.reset()
        }
    }
}
