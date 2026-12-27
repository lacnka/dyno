import Quickshell
import QtQuick
import "idle"
import "pill"
import "animations"
import "island"
import "tray"
import "notifications"
import "media"
import "theme"
import "data/TrayMenu.js" as TrayMenuLogic

Item {
    id: root

    // ===============================
    // PROPERTY
    //================================

    required property var settings
    required property var powerManager
    required property var inputManager
    required property var weatherManager
    // World clocks' offsets for the calendar (TimeDateManager), or null.
    property var timeDateManager: null
    property var reminderManager: null
    required property var controlCentreService
    required property var notificationManager
    required property var systemInfoManager
    // R54: an update is ready; the dashboard's Settings button shows a dot.
    property bool updateAttention: false
    required property var commandManager
    required property var applicationManager

    // Optional: level HUD / mini media state (IdleTransientManager).
    property var idleTransient: null
    // AlarmManager: the clock pill's timer, stopwatch and ringing alarm.
    property var alarmManager: null

    // Privacy dots: an app uses the microphone; the screen is being recorded.
    property bool microphoneInUse: false
    property bool screenRecording: false

    // Workspaces for the pill module (WorkspaceManager.items / shown) and the
    // number of the workspace just switched to: while it is set, the resting
    // island turns into a circle that shows it.
    property var workspaceItems: []
    property bool workspacesShown: false
    property string workspaceBadge: ""

    signal workspaceRequested(int workspaceId)

    // For the window pill (R71): WindowManager and WindowModeManager.
    property var windowManager: null
    property var windowModes: null

    // The menu under a part of that pill, at a point of this item.
    signal windowMenuRequested(string kind, string address, real x, real y)
    signal windowRestoreRequested(string address)

    readonly property bool workspaceBadgeShown:
        settings.workspaceBadgeEnabled && workspaceBadge !== "" && !moduleOpen && !bannerShown

    // The circle is as tall as the resting island (not the hovered one).
    readonly property real workspaceBadgeSize: Math.round(settings.restingHeight)

    // One digit sits in a circle; two or more in a capsule as tall as the
    // circle, with the same air left and right as a single digit has.
    TextMetrics {
        id: badgeMetrics
        font.family: root.settings.fontFamily
        font.pixelSize: Math.round(root.settings.pillHeight * 0.5)
        font.weight: Font.DemiBold
        text: root.workspaceBadge
    }

    readonly property real workspaceBadgeWidth:
        workspaceBadge.length <= 1
        ? workspaceBadgeSize
        : Math.max(workspaceBadgeSize,
            Math.round(badgeMetrics.tightBoundingRect.width + workspaceBadgeSize * 0.7))

    // "hud" while a level change is shown, otherwise "".
    readonly property string idleTransientMode: idleTransient ? idleTransient.mode : ""

    signal moduleRequested(string moduleId)
    signal surfaceMorphFinished()

    // =================================
    // STATE
    // =================================

    property bool moduleOpen: false
    property bool systemTrayReady: true
    property bool systemTrayRevealPending: false

    // A new notification: the resting island grows into a banner card.
    readonly property var bannerNotification: notificationManager ? notificationManager.bannerNotification : null

    readonly property bool bannerShown:
        !moduleOpen
        && notificationManager !== null
        && notificationManager.bannerVisible === true
        && bannerNotification !== null

    readonly property real bannerTargetHeight: banner.bannerHeight

    property alias bannerInputRegion: banner
    readonly property alias bannerItem: banner

    property string contentMode: "idle"

    readonly property bool wifiPasswordDialogOpen:
    popupLayer.wifiPasswordDialogOpen

    readonly property bool calendarEditorOpen: popupLayer.calendarEditorOpen

    function closeCalendarEditor() {
        popupLayer.closeCalendarEditor()
    }

    property bool surfaceSyncReady: false

    // Exposed input regions for shell.qml.
    property alias surfaceInputRegion: surface

    // Only expose the actual interactive Idle hover area.
    property alias idleHoverInputRegion: idle.hoverInputRegion

    property alias systemTrayInputRegion:
    systemTrayPill

    // The themed menu of a tray icon.
    property alias trayMenuInputRegion: trayMenu
    readonly property alias trayMenuItem: trayMenu
    readonly property bool trayMenuOpen: trayMenu.open

    function closeTrayMenu() {
        trayMenu.close()
    }

    readonly property bool systemTrayHasItems: systemTrayPill.wanted

    property alias notificationCentreInputRegion: notificationCentrePill

    // The workspace pill left of the resting island.
    readonly property alias workspacePillItem: workspacePill
    readonly property bool workspacePillShown: workspacePill.enabled

    // The window pill, between that one and the island.
    readonly property alias windowPillItem: windowPill
    readonly property bool windowPillShown: windowPill.enabled

    // The clock pill (timer, stopwatch, ringing alarm) right of the resting island.
    readonly property alias clockPillItem: clockPill
    readonly property bool clockPillShown: clockPill.enabled
    readonly property real clockPillWidth: clockPill.width

    // The waveform pill right of the resting island (right of the clock pill).
    readonly property alias waveformPillItem: waveformPill
    readonly property bool waveformPillShown: waveformPill.enabled

    readonly property bool notificationCentreHasNotifications: notificationCentrePill.wanted

    property alias moduleHoverInputRegion: hoverLayer.moduleInputRegion

    // =================================
    // POPUPS
    // =================================

    // The popup that is asked for, by its module id ("" = none). shell.qml
    // sets it; the Island opens and closes accordingly.
    property string activePopup: ""

    readonly property IslandPopup dashboardPopup: IslandPopup {
        island: root
        moduleId: "dashboard"
        barModuleId: "system-info"
        contentWidth: settings.dashboardPopupWidth
        contentHeight: settings.dashboardPopupHeight
        gap: settings.dashboardPopupGap
        outerInset: settings.dashboardPopupOuterInset
        cornerRadius: settings.dashboardPopupRadius
    }

    readonly property IslandPopup spotlightPopup: IslandPopup {
        island: root
        moduleId: "spotlight"
        barModuleId: "system-info"
        contentWidth: settings.spotlightPopupMatchModuleWidth ? 0 : settings.spotlightPopupWidth
        contentHeight: settings.spotlightPopupHeight
        gap: settings.spotlightPopupGap
        outerInset: settings.spotlightPopupOuterInset
        cornerRadius: settings.spotlightPopupRadius
    }

    readonly property IslandPopup calendarPopup: IslandPopup {
        island: root
        moduleId: "calendar-clock"
        contentWidth: settings.calendarPopupWidth
        contentHeight: settings.calendarPopupHeight
        gap: settings.calendarPopupGap
        outerInset: settings.calendarPopupOuterInset
        cornerRadius: settings.calendarPopupRadius
    }

    readonly property IslandPopup weatherPopup: IslandPopup {
        island: root
        moduleId: "weather"
        contentWidth: settings.weatherPopupWidth
        contentHeight: settings.weatherPopupHeight
        gap: settings.weatherPopupGap
        outerInset: settings.weatherPopupOuterInset
        cornerRadius: settings.weatherPopupRadius
    }

    readonly property IslandPopup powerPopup: IslandPopup {
        island: root
        moduleId: "power-management"
        contentWidth: settings.powerPopupWidth
        contentHeight: settings.powerPopupHeight
        gap: settings.powerPopupGap
        outerInset: settings.powerPopupOuterInset
        cornerRadius: settings.powerPopupRadius
    }

    readonly property IslandPopup inputPopup: IslandPopup {
        island: root
        moduleId: "input-keyboard"
        contentWidth: settings.inputPopupWidth
        contentHeight: settings.inputPopupHeight
        gap: settings.inputPopupGap
        outerInset: settings.inputPopupOuterInset
        cornerRadius: settings.inputPopupRadius
    }

    // It grows while a dialog or the list of networks is open in it.
    readonly property IslandPopup controlCentrePopup: IslandPopup {
        island: root
        moduleId: "control-centre"
        contentWidth: settings.controlCentreWidth
        contentHeight: popupLayer.controlCentreContentTargetHeight
        greatestHeight:
            settings.controlCentreHeight
            + settings.controlCentrePowerActionSize
            + settings.controlCentreSectionSpacing
            + settings.controlCentreConnectivityDetailsHeight
            + settings.controlCentreSectionSpacing
        gap: settings.controlCentreGap
        outerInset: settings.controlCentreOuterInset
        cornerRadius: settings.controlCentreRadius
    }

    // As tall as its list.
    readonly property IslandPopup notificationsPopup: IslandPopup {
        island: root
        moduleId: "notifications"
        barModuleId: ""
        contentWidth: settings.notificationsPopupWidth
        contentHeight: popupLayer.notificationsContentHeight
        greatestHeight: popupLayer.notificationsMaximumHeight
        gap: settings.notificationsPopupGap
        outerInset: settings.notificationsPopupOuterInset
        cornerRadius: settings.notificationsPopupRadius
    }

    readonly property var popups: [
        dashboardPopup, spotlightPopup, calendarPopup, weatherPopup,
        powerPopup, inputPopup, controlCentrePopup, notificationsPopup
    ]

    // At most one is open. The one that was closed last stays "closing" until
    // the surface has settled, unless another opens first and takes its place.
    property IslandPopup openPopup: null
    property IslandPopup closingPopup: null

    readonly property bool anyPopupOpen: openPopup !== null
    readonly property bool anyPopupClosing: closingPopup !== null

    // The expanded Surface is needed for pointer input
    // only while a popup is opening, active or closing.
    readonly property bool popupSurfaceInputActive: anyPopupOpen || anyPopupClosing

    readonly property string activeModuleId: {
        const popup = openPopup || closingPopup

        return popup ? popup.barModuleId : ""
    }

    // How wide the module row and the surface are, for the popups.
    readonly property real moduleRowWidth: pillModule.implicitWidth
    readonly property real surfaceWidth: surface.width

    // =================================
    // UNIFIED POINTER STATE
    // =================================

    readonly property bool pointerWithinInteractiveArea:
        hoverLayer.hovered
        || (moduleOpen && moduleViewportHover.hovered)

    // Dedicated, stable Idle hover detection.
    readonly property bool idleHovered: idle.hovered

    // =================================
    // TARGET GEOMETRY
    // =================================

    readonly property real idleTargetWidth:
        bannerShown
        ? settings.notificationBannerWidth
        : workspaceBadgeShown
        ? workspaceBadgeWidth
        : idleTransientMode === "hud"
        ? Math.max(settings.idleHudWidth, idle.compactWidth)
        : idleHovered
        ? idle.expandedWidth
        : idle.compactWidth

    readonly property real idleTargetHeight:
        bannerShown
        ? bannerTargetHeight
        : workspaceBadgeShown
        ? workspaceBadgeSize
        : idleTransientMode === "hud"
        ? settings.restingHeight
        : idleHovered
        ? settings.hoveredHeight
        : settings.restingHeight


    // Natural content width or popup width,
    // whichever is larger.
    readonly property real moduleContentWidth: openPopup ? openPopup.viewportWidth : moduleRowWidth

    // Shared surface always includes equal
    // horizontal margins around its content.
    readonly property real targetSurfaceWidth:
        moduleOpen
        ? moduleContentWidth + (openPopup ? openPopup.outerInset * 2 : 0)
        : idleTargetWidth

    // =================================
    // LOW SCREENS
    // =================================

    // How high the screen is (logical pixels); 0 while not known.
    property real screenHeight: 0

    // A popup that is higher than the screen has room for is drawn smaller, so
    // that nothing of it is cut off (R75): a laptop of 1366 x 768, or a scale of
    // 150 %, has less than the Control Centre needs. 1 everywhere else.
    function popupFit(popupHeight, gap, outerInset) {
        if (screenHeight <= 0 || popupHeight <= 0)
            return 1

        const room = screenHeight - settings.islandTop - settings.moduleHeight - gap - outerInset - 8

        return Math.max(0.5, Math.min(1, room / popupHeight))
    }

    // Surface height
    readonly property real targetSurfaceHeight:
        moduleOpen
        ? (openPopup ? openPopup.surfaceHeight : settings.moduleHeight)
        : idleTargetHeight

    // =================================
    // TARGET SURFACE CORNER RADIUS
    // =================================

    readonly property real targetSurfaceRadius: {

        const targetWidth = Math.max(0, root.targetSurfaceWidth)

        const targetHeight = Math.max(0, root.targetSurfaceHeight)

        const popupRadius = root.moduleOpen && root.openPopup ? root.openPopup.cornerRadius : 0

        // Popup surface radius.
        if (popupRadius > 0) {
            return root.settings.concentricRadius(popupRadius * root.settings.popupCornerScale, 0, targetWidth, targetHeight)
        }

        // Banner: a rounded card, concentric with the application icon.
        if (root.bannerShown)
            return Math.min(root.settings.notificationBannerRadius * root.settings.popupCornerScale, targetHeight / 2, targetWidth / 2)

        // Workspace badge: a circle.
        if (!root.moduleOpen && root.workspaceBadgeShown)
            return Math.min(targetWidth, targetHeight) / 2

        // Hovered idle surface: a rounded rectangle, concentric with the cover
        // (or the header row without media).
        if (
            !root.moduleOpen
            && root.idleHovered
            && root.idleTransientMode === ""
        ) {
            return root.settings.hoverSurfaceRadius(
                root.idleTransient && root.idleTransient.mediaVisible,
                targetWidth,
                targetHeight
            )
        }

        // A resting notch has the corners of the pills beside it.
        if (!root.moduleOpen && root.settings.notch)
            return root.settings.pillHeight * root.settings.pillRadiusRatio

        // Compact / module surface radius.
        return Math.max(0, Math.min(targetHeight * root.settings.pillRadiusRatio, targetHeight / 2, targetWidth / 2))
    }

    // Expose the radius currently rendered by the morph controller.
    readonly property real surfaceCornerRadius: morphController.surfaceRadius
        
    // =================================
    // INTERACTION GEOMETRY
    // =================================

    readonly property real idleHitWidth: idle.expandedWidth + settings.hoverAreaPaddingX * 2

   readonly property real idleHitHeight: settings.hoveredHeight + settings.hoverAreaPaddingY * 2

    readonly property real moduleHitWidth: pillModule.implicitWidth + settings.hoverAreaPaddingX * 2

    readonly property real moduleHitHeight: settings.moduleHeight + settings.hoverAreaPaddingY

    
    // =================================
    // STABLE ROOT SIZE
    // =================================

    // The window keeps the largest popup's room free up front, so opening one
    // never resizes the window.
    readonly property real reservedSurfaceWidth:
        popups.reduce((widest, popup) => Math.max(widest, popup.reservedWidth),
                      Math.max(moduleRowWidth, settings.notificationBannerWidth))

    implicitWidth: Math.max(idleHitWidth, moduleHitWidth, reservedSurfaceWidth + settings.hoverAreaPaddingX * 2)

    readonly property real reservedIslandHeight:
        popups.reduce((tallest, popup) => Math.max(tallest, popup.reservedHeight),
                      Math.max(idleHitHeight, moduleHitHeight, banner.maximumHeight))
        + settings.hoverAreaPaddingY

    implicitHeight: reservedIslandHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // SHARED CLOCK
    // =================================

    SystemClock {
        id: systemClock
        // Every second only when the Island shows seconds.
        precision: root.settings.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // =================================
    // HOVER INTERACTION LAYER
    // =================================

    IslandHoverLayer {
        id: hoverLayer

        anchors.fill: parent
        z: 1

        controller: root
    }

    // =================================
    // SHARED SURFACE SHADOW
    // =================================

    GlobalShadow {

        x: surface.x
        y: surface.y - surface.shadowRise

        width: surface.width
        height: surface.height + surface.shadowRise

        z: 0

        visible: root.settings.shadowSettings.enabled && surface.glass <= 0
        shadowSettings: root.settings.shadowSettings

        cornerRadius: surface.roundRadius
    }

    // =================================
    // SHARED SURFACE
    // =================================

    IslandSurface {
        id: surface

        controller: root

        width: morphController.surfaceWidth
        height: morphController.surfaceHeight

        x: (root.width - width) / 2
        y: 0
    }

    // Settings > Accessibility > Hearing (R53): a new notification makes the
    // Island's edge flash twice in the accent colour, then it rests. Only an
    // outline over the surface; nothing moves, so it is also used with
    // reduced motion.
    SmoothRectangle {
        id: visualAlert

        objectName: "visualAlert"
        z: 4

        x: surface.x
        y: surface.y
        width: surface.width
        height: surface.height
        radius: surface.radius
        smoothness: surface.smoothness
        hang: surface.hang

        color: "transparent"
        border.width: 3
        border.color: root.settings.popupColors.common.accent
        opacity: 0
        visible: opacity > 0

        SequentialAnimation {
            id: visualAlertFlash

            loops: 2

            NumberAnimation { target: visualAlert; property: "opacity"; to: 1; duration: 140; easing.type: Easing.OutCubic }
            NumberAnimation { target: visualAlert; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic }
        }
    }

    // How many times the edge has flashed (read by the tests).
    property int visualAlertCount: 0
    readonly property real visualAlertOpacity: visualAlert.opacity

    onBannerNotificationChanged: {
        if (root.bannerNotification !== null && root.settings.visualAlert) {
            root.visualAlertCount++
            visualAlertFlash.restart()
        }
    }

    function requestSpotlightFocus() {
        popupLayer.requestSpotlightFocus()
    }

    // =================================
    // IDLE CONTENT
    // =================================

    Idle {
        id: idle

        settings: root.settings
        timeSource: systemClock
        surfaceHeight: morphController.surfaceHeight
        surfaceWidth: morphController.surfaceWidth
        liveState: root.idleTransient
        chargeMode: root.powerManager && root.settings.chargeIndicatorEnabled ? root.powerManager.chargeMode : ""
        microphoneInUse: root.settings.privacyDotsEnabled && root.microphoneInUse
        screenRecording: root.settings.privacyDotsEnabled && root.screenRecording
        badgeText: root.workspaceBadgeShown ? root.workspaceBadge : ""
        contentHidden: root.bannerShown || banner.visible

        expanded: root.idleHovered
        // Keep Idle hover separate from the nearest pill on each side.
        hoverLeftInset: root.nearestLeft ? Math.max(0, root.nearestLeft.x + root.nearestLeft.width - idle.x) : 0
        hoverRightInset: root.nearestRight ? Math.max(0, idle.x + idle.width - root.nearestRight.x) : 0

        tapBlocked: root.leftPills.concat(root.rightPills).some(pill => pill.pointerHovered)

        // Exact transparent container geometry.
        width: root.idleHitWidth
        height: root.idleHitHeight

        x: (root.width - width) / 2
        y: -root.settings.hoverAreaPaddingY

        enabled: root.contentMode === "idle"

        opacity: root.contentMode === "idle" ? 1 : 0

        onActivated: root.openModules()

        onDashboardRequested: root.moduleRequested("dashboard")

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "popup-reveal"
            }
        }
    }

    // =================================
    // PLACE OF THE PILLS
    // =================================

    // The pills stand beside the resting island: at its top edge, or centred on
    // a notch, clear of its shoulders. Those with nothing to show leave no gap.
    readonly property real pillsY: surface.y + settings.pillInset
    readonly property real pillsLeftEnd: surface.x - surface.shoulder
    readonly property real pillsRightStart: surface.x + surface.width + surface.shoulder

    // From the island outwards.
    readonly property var leftPills: [windowPill, workspacePill, systemTrayPill]
    readonly property var rightPills: [clockPill, waveformPill, notificationCentrePill]

    // Only the island while it rests (Settings > Island): the pills come with
    // the pointer and go a moment after it has left. A menu of theirs, the open
    // island and the pointer on one of them keep them.
    property bool pillMenuOpen: false
    property int pillsLingerMs: 2500

    readonly property bool pillsHeld: idleHovered || moduleOpen || trayMenu.open || pillMenuOpen
        || leftPills.concat(rightPills).some(pill => pill.pointerHovered)
    property bool pillsOut: false
    readonly property bool pillsTucked: settings.sidePillsTuckAway && !pillsOut

    onPillsHeldChanged: {
        if (pillsHeld) {
            pillsLinger.stop()
            pillsOut = true
        } else {
            pillsLinger.restart()
        }
    }

    Timer {
        id: pillsLinger

        interval: root.pillsLingerMs
        onTriggered: root.pillsOut = false
    }

    readonly property var nearestLeft: root.leftPills.find(pill => pill.enabled) ?? null
    readonly property var nearestRight: root.rightPills.find(pill => pill.enabled) ?? null

    function leftPillX(pill) {
        const inner = root.leftPills.slice(0, root.leftPills.indexOf(pill)).reverse().find(other => other.placed)

        return (inner ? inner.x : root.pillsLeftEnd) - root.settings.systemTrayGap - pill.width
    }

    function rightPillX(pill) {
        const inner = root.rightPills.slice(0, root.rightPills.indexOf(pill)).reverse().find(other => other.placed)

        return (inner ? inner.x + inner.width : root.pillsRightStart) + root.settings.notificationCentreGap
    }

    // =================================
    // WHERE THE LOCK PILL STARTS AND ENDS
    // =================================

    // The surface as it is now, in the window.
    function currentBox() {
        const at = surface.mapToItem(null, 0, 0)

        return { x: at.x, y: at.y, w: surface.width, h: surface.height, r: root.surfaceCornerRadius }
    }

    // The surface once everything is closed. The lock pill floats: a notch
    // hands over to one where the Island of the other shapes is.
    function restingBox() {
        const now = root.currentBox()

        return {
            x: now.x + (now.w - root.targetSurfaceWidth) / 2,
            y: now.y,
            w: root.targetSurfaceWidth,
            h: root.targetSurfaceHeight,
            r: root.targetSurfaceRadius,
            lockY: root.settings.topOffset,
            lockH: root.settings.notch ? root.settings.pillHeight : 0
        }
    }

    // The part of the window that the Island and its pills cover.
    function coveredArea() {
        const boxes = [surface].concat(root.leftPills, root.rightPills)
            .filter(item => item.visible && item.opacity > 0.01 && item.width > 0 && item.height > 0)
            .map(item => {
                const at = item.mapToItem(null, 0, 0)
                const wider = item === surface ? surface.shoulder : 0

                return { left: at.x - wider, top: at.y, right: at.x + item.width + wider, bottom: at.y + item.height }
            })

        if (boxes.length === 0)
            return { x: 0, y: 0, w: 0, h: 0 }

        const x = Math.min(...boxes.map(b => b.left))
        const y = Math.min(...boxes.map(b => b.top))

        return { x: x, y: y, w: Math.max(...boxes.map(b => b.right)) - x, h: Math.max(...boxes.map(b => b.bottom)) - y }
    }

    // =================================
    // WORKSPACE PILL
    // =================================

    WorkspacePill {
        id: workspacePill

        tucked: root.pillsTucked
        inward: 1

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        items: root.workspaceItems
        shown: root.settings.workspacePillEnabled && root.workspacesShown

        x: root.leftPillX(workspacePill)
        y: root.pillsY

        onWorkspaceRequested: workspaceId => root.workspaceRequested(workspaceId)
    }

    // =================================
    // WINDOW PILL
    // =================================

    WindowPill {
        id: windowPill

        tucked: root.pillsTucked
        inward: 1

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        manager: root.windowManager
        modeManager: root.windowModes

        shown: root.settings.windowPillEnabled
        stateShown: root.settings.windowPillState
        layoutShown: root.settings.windowPillLayout
        modeShown: root.settings.windowPillMode
        minimisedShown: root.settings.windowPillMinimised

        x: root.leftPillX(windowPill)
        y: root.pillsY

        onMenuRequested: (kind, address, item) => {
            const at = item.mapToItem(root, kind === "window" ? item.width / 2 + 10 : item.width / 2, item.height)
            root.windowMenuRequested(kind, address, at.x, at.y)
        }

        onRestoreRequested: address => root.windowRestoreRequested(address)
    }

    // =================================
    // SYSTEM TRAY PILL
    // =================================

    SystemTrayPill {
        id: systemTrayPill

        tucked: root.pillsTucked
        inward: 1

        settings: root.settings

        moduleOpen: root.moduleOpen

        systemTrayReady: root.systemTrayReady

        x: root.leftPillX(systemTrayPill)
        y: root.pillsY

        onMenuRequested: (menuHandle, anchorItem) => {
            if (trayMenu.open && trayMenu.menuHandle === menuHandle) {
                trayMenu.close()
                return
            }

            const corner = anchorItem.mapToItem(root, 0, anchorItem.height)
            const place = TrayMenuLogic.placeMenu(corner.x, corner.y, trayMenu.menuWidth, root.width, root.settings.systemTrayGap)
            trayMenu.x = place.x
            trayMenu.y = place.y
            trayMenu.openMenu(menuHandle)
        }
    }

    TrayMenu {
        id: trayMenu

        settings: root.settings
        z: 30

        onCloseRequested: trayMenu.close()
    }

    // =================================
    // CLOCK AND WAVEFORM PILLS
    // =================================

    ClockPill {
        id: clockPill

        tucked: root.pillsTucked
        inward: -1

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady
        alarms: root.alarmManager

        x: root.rightPillX(clockPill)
        y: root.pillsY

        onActivated: root.moduleRequested("calendar-clock")
    }

    WaveformPill {
        id: waveformPill

        tucked: root.pillsTucked
        inward: -1

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        mediaVisible: root.settings.waveformPillEnabled
            && !!root.idleTransient && root.idleTransient.mediaVisible
        mediaPlaying: !!root.idleTransient && root.idleTransient.mediaPlaying

        x: root.rightPillX(waveformPill)
        y: root.pillsY

        onActivated: root.moduleRequested("control-centre")
    }

    // =================================
    // NOTIFICATION CENTRE PILL
    // =================================

    NotificationCentrePill {
        id: notificationCentrePill

        tucked: root.pillsTucked
        inward: -1

        settings: root.settings
        manager: root.notificationManager

        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        x: root.rightPillX(notificationCentrePill)
        y: root.pillsY

        onActivated: root.toggleNotificationCentrePopup()

        onClearAllRequested: root.clearAllNotifications()
    }

    // =================================
    // PILL MODULE CONTENT VIEWPORT
    // =================================

    // Exposed for the harness: the part of the module that is visible.
    readonly property alias moduleViewportItem: moduleViewport

    // The idle content, so tests can measure where its parts really sit.
    readonly property alias idleContentItem: idle.contentItem
    readonly property alias surfaceShapeItem: surface
    readonly property alias pillModuleItem: pillModule
    readonly property real moduleRevealOpacity: pillModule.opacity
    readonly property real surfaceMorphProgress: morphController.morphProgress

    Item {
        id: moduleViewport

        visible: root.moduleOpen

        // Clipped to what the surface covers right now, so the module never
        // shows outside the surface while it is still growing. The module
        // keeps its final layout and is centred on the surface.
        width: Math.min(root.moduleContentWidth, surface.width)
        height: Math.min(root.settings.moduleHeight, surface.height)

        x: surface.x + (surface.width - width) / 2
        y: 0

        clip: true
        z: 2

        // Detect pointer across the entire PillModule viewport.
    HoverHandler {
        id: moduleViewportHover

        enabled: root.moduleOpen

        blocking: false
    }
        
        PillModule {
            id: pillModule

            settings: root.settings
            timeSource: systemClock
            inputManager: root.inputManager
            powerManager: root.powerManager
            activeModuleId: root.activeModuleId

            mediaPresent: !!root.idleTransient && root.idleTransient.mediaVisible

            mediaPlaying: root.idleTransient ? root.idleTransient.mediaPlaying : false
            mediaArtUrl: root.idleTransient ? root.idleTransient.mediaArtUrl : ""

            microphoneInUse: root.settings.privacyDotsEnabled && root.microphoneInUse
            screenRecording: root.settings.privacyDotsEnabled && root.screenRecording

            width: root.moduleContentWidth
            height: root.settings.moduleHeight

            x: (parent.width - width) / 2
            y: (parent.height - height) / 2

            enabled: root.moduleOpen

            // Follow the exact surface morph progress.
            opacity: morphController.moduleRevealProgress

            // Subtle scale reveal.
            scale:
                root.settings.motion.pill.resolvedRevealStartScale
                + (1.0 - root.settings.motion.pill.resolvedRevealStartScale) * morphController.moduleRevealProgress

            transformOrigin: Item.Center

            // Small vertical movement synchronized with morph.
            transform: Translate {
                y: root.settings.motion.pill.resolvedRevealDistance * (1.0 - morphController.moduleRevealProgress)
            }

            onModuleRequested: (requestedId) =>
                root.moduleRequested(requestedId)
        }
    }

    IslandPopupLayer {
        id: popupLayer

        anchors.fill: parent
        z: 3

        controller: root
        surfaceItem: surface
    }

    // =================================
    // NOTIFICATION BANNER
    // =================================

    IslandBanner {
        id: banner

        x: surface.x
        y: surface.y
        width: surface.width
        height: surface.height

        clip: true
        z: 3

        settings: root.settings
        notification: root.bannerNotification
        shown: root.bannerShown

        surfaceHeight: surface.height

        onOpenRequested: root.toggleNotificationCentrePopup()
        onCloseRequested: root.notificationManager.putBannerAway()
        onActionRequested: (notificationId, actionKey) => {
            root.notificationManager.invokeAction(notificationId, actionKey)
            root.notificationManager.closeBanner()
        }
    }

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    // The pill on the right of the island opens and closes the notification
    // centre; shell.qml routes it like every other popup.
    function toggleNotificationCentrePopup() {
        if (!notificationsPopup.open && !notificationManager.hasNotifications)
            return

        if (!notificationsPopup.open) {
            notificationManager.closeBanner()

            if (!moduleOpen)
                openModules()
        }

        moduleRequested("notifications")
    }

    function closeNotificationCentrePopup() {
        if (notificationsPopup.open)
            moduleRequested("notifications")
    }

    function clearAllNotifications() {
        closeNotificationCentrePopup()
        notificationManager.clearAll()
    }

    function openModules() {
        if (moduleOpen)
            return

        closeTimer.stop()

        contentMode = "transition"
        moduleOpen = true

        morphController.scheduleSurfaceSync()
    }

    function closeModules() {
        if (!moduleOpen)
            return

        // Reveal Idle as soon as the surface starts collapsing.
        contentMode = "idle"

        moduleOpen = false

        morphController.scheduleSurfaceSync()
    }


        Connections {
        target: root.notificationManager

        function onHasNotificationsChanged() {
            if (!root.notificationManager.hasNotifications)
                root.closeNotificationCentrePopup()
        }
    }
    // =================================
    // AUTOMATIC SYNCHRONIZATION
    // =================================

    onTargetSurfaceWidthChanged: morphController.scheduleSurfaceSync()

    onTargetSurfaceHeightChanged: morphController.scheduleSurfaceSync()
    
    onTargetSurfaceRadiusChanged: morphController.scheduleSurfaceSync()

    onModuleOpenChanged: {
        if (moduleOpen) {
            // Hide tray (and its menu) immediately when PillModule opens.
            trayMenu.close()
            systemTrayReady = false
            systemTrayRevealPending = false
        } else if (!systemTrayReady) {
            // Wait for the return morph to approach completion.
            systemTrayRevealPending = true
        }

        morphController.scheduleSurfaceSync()
    }

    onIdleHoveredChanged: morphController.scheduleSurfaceSync()

    // =================================
    // UNIFIED POINTER TIMER
    // =================================

    onPointerWithinInteractiveAreaChanged: {

        // Never collapse while Idle is active
        // or a popup remains open.
        if (!moduleOpen || anyPopupOpen) {
            closeTimer.stop()
            return
        }

        // Pointer is still inside the Island.
        if (pointerWithinInteractiveArea) {
            closeTimer.stop()
        } else {
            // Start delayed collapse only after
            // leaving all interaction areas.
            closeTimer.restart()
        }
    }

    // =================================
    // POPUP LIFECYCLE
    // =================================

    // Opening keeps the module open, and a popup that was still closing is gone
    // at once. Closing leaves the popup "closing", so that it can fade out while
    // the surface shrinks, and collapses the module after the usual delay when
    // the pointer is outside the island.
    function followActivePopup() {
        const wanted = popups.find(popup => popup.moduleId === activePopup) || null

        if (wanted === openPopup)
            return

        if (wanted) {
            openPopup = wanted
            closingPopup = null
            closeTimer.stop()
            return
        }

        closingPopup = moduleOpen ? openPopup : null
        openPopup = null

        if (moduleOpen && !pointerWithinInteractiveArea)
            closeTimer.restart()
    }

    onActivePopupChanged: followActivePopup()

    // Called when a morph settles.
    function clearSettledPopupClosingStates() {
        closingPopup = null
    }

    onBannerShownChanged: morphController.scheduleSurfaceSync()
    onBannerTargetHeightChanged: morphController.scheduleSurfaceSync()

    // =================================
    // MORPH ANIMATION
    // =================================

    IslandMorphController {
        id: morphController

        island: root
        surfaceItem: surface
    }

    Connections {
        target: morphController

        function onSurfaceMorphFinished() {
            root.surfaceMorphFinished()
        }
    }

    // =================================
    // DELAYED COLLAPSE
    // =================================

    Timer {
        id: closeTimer

        interval: root.settings.moduleCloseDelay
        repeat: false

        onTriggered: {
            if (
                !root.pointerWithinInteractiveArea
                && !root.anyPopupOpen
            ) {
                root.closeModules()
            }
        }
    }

    // =================================
    // INITIALIZATION
    // =================================

    Component.onCompleted: {
        followActivePopup()

        morphController.morphFromWidth = targetSurfaceWidth
        morphController.morphToWidth = targetSurfaceWidth

        morphController.morphFromHeight = targetSurfaceHeight
        morphController.morphToHeight = targetSurfaceHeight

        morphController.morphFromRadius = targetSurfaceRadius
        morphController.morphToRadius = targetSurfaceRadius

        morphController.morphProgress = 1

        contentMode = "idle"

        surfaceSyncReady = true
    }
}
