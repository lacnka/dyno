import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below), R53: the page was one long list.
    readonly property var tabs: [{ id: "layout", label: "Position" }, { id: "shape", label: "Shape" }, { id: "idle", label: "Idle display" }, { id: "around", label: "Around the Island" }, { id: "popups", label: "Popups" }]
    property string currentTab: "layout"

    SettingsTabPane {
        tab: "layout"

        SettingsSection {
            settings: root.settings
            heading: "Position and spacing"
            icon: "spacing"
        }

        SettingsSlider {
            settings: root.settings

            title: "Island top offset"
            icon: "size"
            description: root.settings.notch
                ? "Not used while the shape is Notch: it hangs from the top edge."
                : "Distance between the Island and the top edge."
            enabled: !root.settings.notch

            value: root.preferences.topOffset

            minimum: 8
            maximum: 48
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.topOffset = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Window spacing"
            icon: "spacing"
            description: "Distance between the Island and tiled application windows."

            value: root.preferences.idleWindowGap

            minimum: 0
            maximum: 32
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.idleWindowGap = Math.round(value)
        }
    }

    // R72: the corners of everything that floats.
    SettingsTabPane {
        tab: "shape"

        IslandShapeStage {
            settings: root.settings
        }

        SettingsSection {
            settings: root.settings
            heading: "Shape"
            icon: "island"
            description: "For the Island, its pills, its popups and the cards inside them. Buttons and switches stay round."
        }

        SettingsChoice {
            settings: root.settings

            title: "Shape of the Island"
            icon: "island"
            description: root.preferences.cornerStyle === "round"
                ? "Corners are parts of a circle."
                : root.settings.notch
                ? "The Island hangs from the top edge of the screen and popups come down from there. The pills float beside it."
                : "Corners curve in slowly, like the icons of a phone."

            options: [
                { value: "round", label: "Round" },
                { value: "squircle", label: "Squircle" },
                { value: "notch", label: "Notch" }
            ]
            value: root.settings.cornerStyle

            onValueEdited: value => root.preferences.cornerStyle = value
        }

        SettingsSlider {
            settings: root.settings

            title: "Corner smoothness"
            icon: "wind"
            description: root.settings.cornerStyle === "round"
                ? "For Squircle and Notch."
                : "0 % is a circle. Higher values start the curve earlier and flatten the sides."
            enabled: root.settings.cornerStyle !== "round"

            value: root.preferences.cornerSmoothness

            minimum: 0
            maximum: 100
            stepSize: 5
            unit: " %"

            onValueEdited: value =>
                root.preferences.cornerSmoothness = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Popup corner size"
            icon: "size"
            description: "For all popups and notifications. The cards inside follow; nothing else moves."

            value: root.preferences.popupCornerSize

            minimum: 40
            maximum: 130
            stepSize: 5
            unit: " %"

            onValueEdited: value =>
                root.preferences.popupCornerSize = Math.round(value)
        }
    }

    SettingsTabPane {
        tab: "idle"

        SettingsSection {
            settings: root.settings
            heading: "Idle display"
            icon: "island"
            description: "What the Island shows while nothing is open."
        }

        SettingsSlider {
            settings: root.settings

            title: "Hover magnification"
            icon: "focus"
            description: "Content scale when the Idle surface is hovered."

            value: root.preferences.hoverContentScale

            minimum: 1.0
            maximum: 1.4
            stepSize: 0.01
            decimals: 2
            unit: "×"

            onValueEdited: value =>
                root.preferences.hoverContentScale = value
        }

        SettingsSlider {
            settings: root.settings

            title: "Vertical content inset"
            icon: "size"
            value: root.preferences.hoverContentVerticalInset

            minimum: 0
            maximum: 12
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.hoverContentVerticalInset = Math.round(value)
        }

        SettingsToggle {
            settings: root.settings

            title: "Volume and brightness HUD"
            icon: "hud"
            description: "Show a level bar in the idle Island when volume or brightness changes."

            value: root.preferences.idleHudEnabled

            onValueEdited: value =>
                root.preferences.idleHudEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Mini media player"
            icon: "media"
            description: "While a player has a track (playing or paused), the idle Island shows its round cover left of the clock. The pill module shows the cover on its left end; the waveform has its own pill (below)."

            value: root.preferences.idleMediaMiniEnabled

            onValueEdited: value =>
                root.preferences.idleMediaMiniEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Waveform pill"
            icon: "media"
            description: "A small pill right of the Island with a waveform that moves while music plays. Click it to open the Control Centre."

            enabled: root.preferences.idleMediaMiniEnabled
            value: root.preferences.waveformPillEnabled

            onValueEdited: value =>
                root.preferences.waveformPillEnabled = value
        }
    }

    SettingsTabPane {
        tab: "around"

        SettingsSection {
            settings: root.settings
            heading: "Around the Island"
            icon: "layers"
            description: "The small pills beside the resting Island and the signs inside it. Turn off what you do not use; the preview follows."
        }

        IslandPartsPreview {
            settings: root.settings
            preferences: root.preferences
        }

        SettingsToggle {
            settings: root.settings

            title: "Only the Island at rest"
            icon: "island"
            description: "The pills beside it come when you point at the Island and go a moment after you leave. A ringing alarm always shows."

            value: root.preferences.sidePillsTuckAway

            onValueEdited: value =>
                root.preferences.sidePillsTuckAway = value
        }

        SettingsToggle {
            settings: root.settings

            title: "System tray"
            icon: "apps"
            description: "Icons of background apps in a pill left of the Island."

            value: root.preferences.systemTrayEnabled

            onValueEdited: value =>
                root.preferences.systemTrayEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Workspace pill"
            icon: "layouts"
            description: "The workspaces as dots and the current number, left of the Island. Click a dot to switch."

            value: root.preferences.workspacePillEnabled

            onValueEdited: value =>
                root.preferences.workspacePillEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Window pill"
            icon: "windows"
            description: "How the active window stands, the layout and the minimised windows, left of the Island. Click a part to change it."

            value: root.preferences.windowPillEnabled

            onValueEdited: value =>
                root.preferences.windowPillEnabled = value
        }

        SettingsExpander {
            settings: root.settings
            visible: root.preferences.windowPillEnabled

            title: "What the window pill shows"
            icon: "eye"

            Repeater {
                model: [
                    { key: "windowPillState", title: "State of the window", icon: "layers", note: "Floating, in the layout, maximised or fullscreen. A click opens the menu of the window." },
                    { key: "windowPillLayout", title: "Layout of the workspace", icon: "layouts", note: "A click opens the list of layouts." },
                    { key: "windowPillMode", title: "Gaming and Power saver", icon: "bolt", note: "A mark while one of them counts." },
                    { key: "windowPillMinimised", title: "Minimised windows", icon: "apps", note: "The first three as app icons, the rest as dots; all of them under the pointer. A click brings the window back." }
                ]

                SettingsToggle {
                    required property var modelData

                    settings: root.settings
                    title: modelData.title
                    icon: modelData.icon
                    description: modelData.note
                    value: root.preferences[modelData.key]
                    onValueEdited: value => root.preferences[modelData.key] = value
                }
            }
        }

        SettingsToggle {
            settings: root.settings

            title: "Number on workspace switch"
            icon: "swap"
            description: "For a moment after a switch, the Island turns into the number of the new workspace."

            value: root.preferences.workspaceBadgeEnabled

            onValueEdited: value =>
                root.preferences.workspaceBadgeEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Microphone and recording dots"
            icon: "mic"
            description: "A red dot while an app uses the microphone, an orange one while the screen is recorded."

            value: root.preferences.privacyDotsEnabled

            onValueEdited: value =>
                root.preferences.privacyDotsEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Charging sign"
            icon: "bolt"
            description: "A bolt next to the clock while charging, a dot while plugged in and full."

            value: root.preferences.chargeIndicatorEnabled

            onValueEdited: value =>
                root.preferences.chargeIndicatorEnabled = value
        }

        // Fine-tuning of the idle layout, folded away.
        SettingsExpander {
            settings: root.settings

            title: "Fine-tuning"
            description: "Cover padding and date spacing."
            icon: "size"

            SettingsSlider {
                settings: root.settings

                title: "Cover padding"
                icon: "artwork"
                description: "Gap between the round cover and the edge of the surface. Smaller values give a bigger cover."

                value: root.preferences.idleMediaArtPadding

                minimum: 0
                maximum: 8
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.idleMediaArtPadding = Math.round(value)
            }

            SettingsSlider {
                settings: root.settings

                title: "Date spacing"
                icon: "calendar"
                value: root.preferences.dateSpacing

                minimum: 0
                maximum: 12
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.dateSpacing = Math.round(value)
            }
        }
    }

    // Popups (was its own page until R54): how they sit around the Island.
    SettingsTabPane {
        tab: "popups"

        PageStage {
            settings: root.settings
            mode: "popups"
            gap: root.preferences.dashboardPopupGap
            widthFraction: (root.preferences.dashboardPopupWidth - 360) / 280
            closeDelay: root.preferences.moduleCloseDelay
        }

        SettingsSection {
            settings: root.settings
            heading: "Distance from the Island"
            icon: "spacing"
        }

        SettingsSlider {
            settings: root.settings

            title: "Dashboard gap"
            icon: "spacing"
            value: root.preferences.dashboardPopupGap
            minimum: 0
            maximum: 40
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.dashboardPopupGap = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Spotlight gap"
            icon: "search"
            value: root.preferences.spotlightPopupGap
            minimum: 0
            maximum: 40
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.spotlightPopupGap = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Other popups gap"
            icon: "popups"
            description: "Calendar, weather, notifications, Control Centre, power and keyboard popups."
            value: root.preferences.popupGap
            minimum: 0
            maximum: 40
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.popupGap = Math.round(value)
        }


        SettingsSection {
            settings: root.settings
            heading: "Width"
            icon: "size"
        }

        SettingsSlider {
            settings: root.settings

            title: "Dashboard width"
            icon: "size"
            value: root.preferences.dashboardPopupWidth
            minimum: 360
            maximum: 640
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.dashboardPopupWidth = Math.round(value)
        }

        SettingsToggle {
            settings: root.settings

            title: "Match Pill Module width"
            icon: "island"
            description: "Use the same width as the active Pill Module."

            value: root.preferences.spotlightPopupMatchModuleWidth

            onValueEdited: value =>
                root.preferences.spotlightPopupMatchModuleWidth = value
        }

        SettingsSlider {
            settings: root.settings

            enabled: !root.preferences.spotlightPopupMatchModuleWidth

            opacity: enabled ? 1.0 : 0.45

            title: "Spotlight width"
            icon: "search"
            value: root.preferences.spotlightPopupWidth
            minimum: 420
            maximum: 800
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.spotlightPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Spotlight height"
            icon: "search"
            value: root.preferences.spotlightPopupHeight
            minimum: 360
            maximum: 900
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.spotlightPopupHeight = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Notification centre width"
            icon: "notifications"
            value: root.preferences.notificationsPopupWidth
            minimum: 340
            maximum: 520
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.notificationsPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Calendar width"
            icon: "calendar"
            value: root.preferences.calendarPopupWidth
            minimum: 340
            maximum: 460
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.calendarPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Weather width"
            icon: "sun"
            value: root.preferences.weatherPopupWidth
            minimum: 340
            maximum: 460
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.weatherPopupWidth = Math.round(value)
        }


        SettingsSection {
            settings: root.settings
            heading: "Closing"
            icon: "speed"
        }

        SettingsSlider {
            settings: root.settings

            title: "Close delay"
            icon: "clock"
            description: "How long the open Island waits after the pointer leaves before it closes. Longer is more forgiving, shorter feels snappier."
            value: root.preferences.moduleCloseDelay
            minimum: 150
            maximum: 2000
            stepSize: 50
            unit: " ms"

            onValueEdited: value =>
                root.preferences.moduleCloseDelay = Math.round(value)
        }
    }
}
