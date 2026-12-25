import QtQuick
import ".."
import "../../data/MakoConfig.js" as MakoConfig
import "../../data/NotificationModel.js" as NotificationModel
import "../../data/TimeWindow.js" as TimeWindow

Column {
    id: root

    required property var settings
    required property var preferences
    property var notificationManager: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "banners", label: "Banners" }, { id: "quiet", label: "Quiet hours" }, { id: "muted", label: "Muted apps" }]
    property string currentTab: "banners"

    // Applications that can be muted: the ones already muted plus the ones
    // seen in the notification history.
    // An app that is heard again here stays in the list while the page is open,
    // to be muted again after a wrong click (R75).
    property var heardAgain: []
    readonly property var knownApps: root.notificationManager
        ? NotificationModel.knownApps(root.notificationManager.mutedAppsText,
            root.notificationManager.notifications.concat(root.heardAgain.map(name => ({ app: name }))))
        : []

    // What is wrong with a typed quiet-hours time; empty when it is fine.
    property string startProblem: ""

    // Mako was running already, so the notifications come from there.
    readonly property bool withMako: !root.notificationManager || root.notificationManager.usesMako !== false
    // Another program that DynoShell cannot read (Dunst, SwayNC).
    readonly property string otherDaemon:
        root.withMako || root.notificationManager.program === "none" ? "" : root.notificationManager.program

    property string endProblem: ""

    function timeProblem(text) {
        return "\"" + text + "\" is not a time. Use 24-hour HH:MM, for example 22:00."
    }

    SettingsTabPane {
        tab: "banners"

        PageStage {
            settings: root.settings
            mode: "notifications"
            on: false
            count: root.knownApps.filter(a => a.muted).length
        }

        SettingsTabIntro {
            settings: root.settings
            text: "Notifications appear as banners from the Island."
        }

        SettingsToggle {
            settings: root.settings
            visible: root.withMako

            title: "Hide Mako's own banners"
            icon: "banner"
            description: "Stops each notification appearing twice. Needs the dynoshell mode in your Mako config (docs/MAKO.md)."

            value: root.preferences.notificationSuppressDaemonBanners

            onValueEdited: value =>
                root.preferences.notificationSuppressDaemonBanners = value
        }

        SettingsHint {
            settings: root.settings
            visible: !root.withMako
            text: root.otherDaemon === ""
                ? "DynoShell receives the notifications itself. No other notification program is needed."
                : root.otherDaemon + " is running and receives the notifications. Close it, and remove it from what starts "
                  + "with Hyprland, and DynoShell does it by itself."
            color: root.otherDaemon === "" ? root.settings.popupColors.common.secondaryText : root.settings.popupColors.common.error
        }

        Column {
            id: makoConfigBox

            width: parent.width
            spacing: 8
            visible: root.notificationManager !== null && root.withMako

            // Checked each time this page opens: the page is created when it
            // opens, so the check runs on creation, and again if the box shows
            // later.
            function check() {
                if (visible && root.notificationManager)
                    root.notificationManager.checkMakoConfig()
            }

            Component.onCompleted: makoConfigBox.check()
            onVisibleChanged: makoConfigBox.check()

            SettingsHint {
                settings: root.settings
                // Not called `state`: every Item already has a `state` property.
                readonly property string makoState:
                    root.notificationManager ? root.notificationManager.makoConfigState : "unknown"
                text: makoState === "ok"
                    ? "Mako config: ready (dynoshell and do-not-disturb modes found)."
                    : makoState === "missing"
                      ? "Mako config: " + MakoConfig.missingWords(root.notificationManager.makoConfigMissing)
                      : makoState === "nofile"
                        ? "Mako config: no file found, so Mako still draws a second banner."
                        : "Mako config: checking..."
                color: makoState === "missing" || makoState === "nofile"
                    ? root.settings.popupColors.common.error
                    : root.settings.popupColors.common.secondaryText
            }

            SettingsButton {
                settings: root.settings

                label: "Add to Mako config"
                prominent: true

                visible: root.notificationManager
                    && root.notificationManager.makoConfigState !== "ok"
                    && root.notificationManager.makoConfigState !== "unknown"

                onClicked: root.notificationManager.installMakoConfig()
            }

            SettingsHint {
                settings: root.settings
                size: 10
                visible: text !== ""
                text: root.notificationManager ? root.notificationManager.makoConfigMessage : ""
            }
        }
    }

    SettingsTabPane {
        tab: "quiet"

        PageStage {
            settings: root.settings
            mode: "notifications"
            on: root.preferences.dndScheduleEnabled
            count: root.knownApps.filter(a => a.muted).length
        }

        SettingsTabIntro {
            settings: root.settings
            text: "Do Not Disturb holds banners back, except urgent ones. Notifications that arrive meanwhile are still kept in the list."
        }

        SettingsToggle {
            settings: root.settings

            title: "Do Not Disturb schedule"
            icon: "dnd"
            description: "Turn Do Not Disturb on and off automatically. Do Not Disturb you switched on yourself is left alone when the window ends."

            value: root.preferences.dndScheduleEnabled

            onValueEdited: value =>
                root.preferences.dndScheduleEnabled = value
        }

        SettingsTextField {
            settings: root.settings

            title: "Schedule starts at"
            icon: "clock"
            description: "24-hour time, e.g. 22:00."
            placeholder: "22:00"
            maximumLength: 5

            value: root.preferences.dndScheduleStart
            problem: root.startProblem

            onValueEdited: nextValue => {
                const time = TimeWindow.normal(nextValue)

                root.startProblem = time === "" ? root.timeProblem(nextValue) : ""

                if (time !== "")
                    root.preferences.dndScheduleStart = time
            }
        }

        SettingsTextField {
            settings: root.settings

            title: "Schedule ends at"
            icon: "clock"
            description: "If this is earlier than the start, the window crosses midnight."
            placeholder: "07:00"
            maximumLength: 5

            value: root.preferences.dndScheduleEnd
            problem: root.endProblem

            onValueEdited: nextValue => {
                const time = TimeWindow.normal(nextValue)

                root.endProblem = time === "" ? root.timeProblem(nextValue) : ""

                if (time !== "")
                    root.preferences.dndScheduleEnd = time
            }
        }
    }

    SettingsTabPane {
        tab: "muted"

        PageStage {
            settings: root.settings
            mode: "notifications"
            on: false
            count: root.knownApps.filter(a => a.muted).length
        }

        SettingsTabIntro {
            settings: root.settings
            text: "A muted app raises no banner. Its notifications are still kept in the list."
        }

        SettingsHint {
            settings: root.settings
            visible: root.notificationManager !== null && root.knownApps.length === 0
            text: "No apps have sent a notification yet. They appear here after the first one."
        }

        Repeater {
            model: root.knownApps

            SettingsToggle {
                required property var modelData

                settings: root.settings

                title: modelData.name
                value: modelData.muted

                onValueEdited: {
                    if (modelData.muted && root.heardAgain.indexOf(modelData.name) < 0)
                        root.heardAgain = root.heardAgain.concat([modelData.name])
                    root.notificationManager.toggleMuteApp(modelData.name)
                }
            }
        }
    }
}
