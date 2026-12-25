import QtQuick
import "../popup"

// The island's popups, each in its own PopupViewport: the part of the
// growing or shrinking island surface below the module row.
Item {
    id: root

    anchors.fill: parent

    required property var controller
    required property var surfaceItem

    readonly property var settings: controller.settings

    readonly property bool wifiPasswordDialogOpen: controlCentreContent.wifiPasswordDialogOpen

    // The Calendar popup's reminder form is open (it takes the keyboard).
    readonly property bool calendarEditorOpen: calendarContent.editing

    function closeCalendarEditor() {
        calendarContent.closeEditor()
    }

    readonly property real controlCentreContentTargetHeight: controlCentreContent.targetHeight

    // The notification centre is as tall as its list (up to a maximum).
    readonly property real notificationsContentHeight: notificationsContent.implicitHeight

    readonly property real notificationsMaximumHeight: notificationsContent.maximumHeight

    function requestSpotlightFocus() {
        if (
            !controller.spotlightPopup.open
            || !spotlightViewport.visible
            || !spotlightViewport.enabled
        )
            return

        spotlightContent.requestSearchFocus()
    }

    // =================================
    // SYSTEM DASHBOARD
    // =================================

    PopupViewport {
        id: dashboardViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.dashboardPopup
        waitsForRoom: true

        // As wide as the surface; the popup is centred in it.
        width: surfaceItem.width

        SystemDashboardPopup {

            settings: root.settings

            systemInfo: controller.systemInfoManager
            powerManager: controller.powerManager
            updateAttention: controller.updateAttention

            sharedSurfaceParentRadius: dashboardViewport.surfaceRadius
            sharedSurfaceSideInset: dashboardViewport.sideInset

            active: controller.dashboardPopup.open

            width: controller.dashboardPopup.viewportWidth
            height: root.settings.dashboardPopupHeight

            x: (dashboardViewport.innerWidth - width) / 2
            y: 0

            onSpotlightRequested: controller.moduleRequested("spotlight")
            onSettingsRequested: controller.moduleRequested("settings")
        }
    }

    // =================================
    // SPOTLIGHT
    // =================================

    PopupViewport {
        id: spotlightViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.spotlightPopup

        // As wide as the surface; the popup is centred in it.
        width: surfaceItem.width

        SpotlightPopup {
            id: spotlightContent

            settings: root.settings
            commandManager: controller.commandManager
            applicationManager: controller.applicationManager

            sharedSurfaceParentRadius: spotlightViewport.surfaceRadius
            sharedSurfaceSideInset: spotlightViewport.sideInset

            active: controller.spotlightPopup.open

            width: controller.spotlightPopup.viewportWidth
            height: root.settings.spotlightPopupHeight

            x: (spotlightViewport.innerWidth - width) / 2
            y: 0

            onCloseRequested: controller.moduleRequested("spotlight")
        }

        onEnabledChanged: {
            if (!enabled || !controller.spotlightPopup.open)
                return

            Qt.callLater(() => {
                if (enabled && controller.spotlightPopup.open)
                    spotlightContent.requestSearchFocus()
            })
        }
    }

    // =================================
    // CALENDAR
    // =================================

    PopupViewport {
        id: calendarViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.calendarPopup
        waitsForRoom: true

        CalendarPopup {
            id: calendarContent

            settings: root.settings
            timeDate: controller.timeDateManager || null
            reminders: controller.reminderManager || null
            alarms: controller.alarmManager || null

            active: controller.calendarPopup.open

            sharedSurfaceParentRadius: calendarViewport.surfaceRadius
            sharedSurfaceSideInset: calendarViewport.sideInset

            width: calendarViewport.innerWidth
            height: root.settings.calendarPopupHeight
        }
    }

    // =================================
    // WEATHER
    // =================================

    PopupViewport {
        id: weatherViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.weatherPopup
        waitsForRoom: true

        WeatherPopup {
            settings: root.settings
            manager: controller.weatherManager

            sharedSurfaceParentRadius: weatherViewport.surfaceRadius
            sharedSurfaceSideInset: weatherViewport.sideInset

            // Fetch weather only when opened.
            active: controller.weatherPopup.open

            width: weatherViewport.innerWidth
            height: root.settings.weatherPopupHeight
        }
    }

    // =================================
    // POWER MANAGEMENT
    // =================================

    PopupViewport {
        id: powerViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.powerPopup
        waitsForRoom: true

        PowerPopup {
            settings: root.settings
            powerManager: controller.powerManager

            sharedSurfaceParentRadius: powerViewport.surfaceRadius
            sharedSurfaceSideInset: powerViewport.sideInset

            active: controller.powerPopup.open

            width: powerViewport.innerWidth
            height: root.settings.powerPopupHeight
        }
    }

    // =================================
    // INPUT & KEYBOARD
    // =================================

    PopupViewport {
        id: inputViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.inputPopup
        waitsForRoom: true

        InputPopup {
            settings: root.settings
            inputManager: controller.inputManager

            sharedSurfaceParentRadius: inputViewport.surfaceRadius
            sharedSurfaceSideInset: inputViewport.sideInset

            active: controller.inputPopup.open

            width: inputViewport.innerWidth
            height: root.settings.inputPopupHeight
        }
    }

    // =================================
    // CONTROL CENTRE
    // =================================

    PopupViewport {
        id: controlCentreViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.controlCentrePopup

        ControlCentrePopup {
            id: controlCentreContent

            settings: root.settings
            manager: controller.controlCentreService

            sharedSurfaceRadius: controlCentreViewport.surfaceRadius

            active: controller.controlCentrePopup.open
        }
    }

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    PopupViewport {
        id: notificationsViewport

        island: root.controller
        surfaceItem: root.surfaceItem
        popup: controller.notificationsPopup

        NotificationsPopup {
            id: notificationsContent

            settings: root.settings
            manager: controller.notificationManager

            sharedSurfaceParentRadius: notificationsViewport.surfaceRadius
            sharedSurfaceSideInset: notificationsViewport.sideInset

            active: controller.notificationsPopup.open

            width: notificationsViewport.innerWidth

            onClearAllRequested: controller.clearAllNotifications()
        }
    }
}
