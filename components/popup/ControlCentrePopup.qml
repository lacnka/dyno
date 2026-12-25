import QtQuick
import "../layout"
import "../animations"
import "controlCentre"
import "../animations/containers"


Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceRadius: settings.controlCentreRadius

    property string expandedSection: ""

    // Keeps the last active section during closing animation.
    property string connectivityDetailsSection: "wifi"

    property bool connectivityDetailsVisible: false

    property bool active: false

    onExpandedSectionChanged: {
        if (expandedSection !== "") {

            // Close Power Actions when Connectivity opens.
            powerMenuExpanded = false

            connectivityDetailsSection = expandedSection

            connectivityDetailsVisible = true
        }
    }

    property bool powerMenuExpanded: false

    // =================================
    // POWER ACTION DIALOG STATE
    // =================================

    property string pendingSystemAction: ""

    property bool powerActionDialogOpen: false
    property bool powerActionDialogClosing: false
    property bool recordingOptionsOpen: false
    property bool recordingOptionsClosing: false

    property string powerActionDialogError: ""

    readonly property bool modalDialogOpen:
        connectivityDetails.modalDialogOpen
        || powerActionDialogOpen
        || powerActionDialogClosing
        || recordingOptionsOpen
        || recordingOptionsClosing

    readonly property real powerActionsProgress: Math.max(
        0,
        Math.min(1, powerActionsRow.height / Math.max(1, settings.controlCentrePowerActionSize))
    )

    readonly property real connectivityDetailsProgress: Math.max(
        0,
        Math.min(1, connectivityDetailsReveal.height / Math.max(1, settings.controlCentreConnectivityDetailsHeight))
    )    

    // =================================
    // FINAL TARGET GEOMETRY
    // =================================

    // Final Power Actions height.
    // Independent from the running animation.

    readonly property real powerActionsTargetHeight: powerMenuExpanded ? settings.controlCentrePowerActionSize : 0

    // Target spacing follows the Power Actions state,
    // not its intermediate animated height.

    readonly property real powerActionsTargetSpacing: powerMenuExpanded ? settings.controlCentreSectionSpacing : 0

    // Stable final height for Shared Surface morph.
    // Actual content animation continues independently.

    readonly property real targetHeight:
        settings.controlCentreHeight
        + powerActionsTargetHeight
        + powerActionsTargetSpacing
        + settings.controlCentreSectionSpacing
        + settings.controlCentreQuickToggleHeight
        + (expandedSection !== "" ? settings.controlCentreConnectivityDetailsHeight + settings.controlCentreSectionSpacing : 0)

    // =================================
    // SYSTEM ACTION REQUEST
    // =================================

    function requestPowerAction(action) {

        if (
            !root.active
            || !root.powerMenuExpanded
            || root.modalDialogOpen
        ) {
            return
        }

        // Lock executes immediately. If it cannot start, the dialog opens
        // with the reason (otherwise the button would seem to do nothing).
        if (action === "lock") {
            if (root.manager.runSystemAction("lock"))
                return

            root.pendingSystemAction = "lock"
            root.powerActionDialogError = root.manager.systemActionError || "Unable to lock the screen."
            root.powerActionDialogClosing = false
            root.powerActionDialogOpen = true
            return
        }

        // All destructive/session actions
        // require explicit confirmation.
        root.pendingSystemAction = action

        root.powerActionDialogError = ""

        root.powerActionDialogClosing = false
        root.powerActionDialogOpen = true
    }

    function confirmPowerAction() {

        if (
            root.pendingSystemAction === ""
            || root.manager.systemActionBusy
        ) {
            return
        }

        const accepted = root.manager.runSystemAction(root.pendingSystemAction)

        if (!accepted) {
            root.powerActionDialogError = root.manager.systemActionError || "Unable to start system action."
        } else if (root.pendingSystemAction === "lock") {
            // DynoShell's lock screen reports no "dispatched".
            root.closePowerActionDialog()
        }
    }

    function cancelPowerAction() {

        if (
            !root.powerActionDialogOpen
            || root.manager.systemActionBusy
        ) {
            return
        }

        root.powerActionDialogOpen = false
        root.powerActionDialogClosing = true
    }

    function closePowerActionDialog() {

        root.powerActionDialogOpen = false
        root.powerActionDialogClosing = true
    }

    function finishPowerActionDialog() {

        root.powerActionDialogClosing = false
        root.pendingSystemAction = ""
        root.powerActionDialogError = ""
    }

    Connections {
        target: root.manager

        function onSystemActionFinished(
            action,
            success,
            message
        ) {

            if (action !== root.pendingSystemAction)
                return

            if (success) {
                root.closePowerActionDialog()
            } else {
                root.powerActionDialogError = message
            }
        }

        function onSystemActionDispatched(action) {

            if (action !== root.pendingSystemAction)
                return

            root.closePowerActionDialog()
        }
    }
    
    onActiveChanged: {
        if (!active) {
            powerMenuExpanded = false
            expandedSection = ""

            if (recordingOptionsOpen) {
                recordingOptionsOpen = false
                recordingOptionsClosing = true
            }

            // Closing the Control Centre (Escape, a click outside) cancels a
            // power confirmation, so reopening it never shows an armed
            // Shut Down button. An action already running is left alone.
            if ((powerActionDialogOpen || powerActionDialogClosing) && !manager.systemActionBusy) {
                powerActionDialogOpen = false
                finishPowerActionDialog()
            }
        }
    }

    readonly property bool wifiPasswordDialogOpen:
        connectivityDetails.wifiPasswordDialogVisible
        || connectivityDetails.wifiPasswordDialogClosing

    width: settings.controlCentreWidth

    height:
        settings.controlCentreHeight
        + powerActionsRow.height
        + settings.controlCentreSectionSpacing
            * powerActionsProgress
        + connectivityDetailsReveal.height
        + settings.controlCentreSectionSpacing
            * connectivityDetailsProgress
        + settings.controlCentreSectionSpacing
        + settings.controlCentreQuickToggleHeight

    // =================================
    // CONTROL CENTRE MOTION
    // =================================

    MotionReveal {

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "control-centre"

    // =================================
    // HEADER
    // =================================

    Row {
        id: header

        enabled: !root.modalDialogOpen

        x: root.settings.controlCentrePadding
        y: root.settings.controlCentrePadding

        width: root.width
            - root.settings.controlCentrePadding * 2

        
        height: root.settings.controlCentreHeaderHeight
        spacing: 8

        opacity: root.expandedSection !== "" ? root.settings.controlCentreExpandedDimOpacity : 1

        Text {
            textFormat: Text.PlainText
            id: title

            text: "Control Centre"

            color: root.settings.islandColors.controlCentre.text

            font.family: root.settings.fontFamily
            font.pixelSize: 20
            font.weight: Font.Medium

            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            width: Math.max(0, header.width - title.implicitWidth - powerButton.width - header.spacing * 2)

            height: 1
        }

        Rectangle {
            id: powerButton

            width: root.settings.controlCentrePowerButtonSize
            height: width

            radius: width / 2

            color:
                powerButtonHover.hovered
                ? root.settings.islandColors.controlCentre.card
                : root.settings.islandColors.controlCentre.elevated

            ControlCentreColorBehavior on color { settings: root.settings }

            AdaptiveIcon {
                anchors.centerIn: parent

                width: root.settings.controlCentreIconSize
                height: width

                settings: root.settings

                source: root.settings.controlCentreAssetIconSource("shutdown")

                tintColor: root.settings.islandColors.controlCentre.text
            }

            HoverHandler {
                id: powerButtonHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: {
                    if (!root.powerMenuExpanded)
                        root.expandedSection = ""

                    root.powerMenuExpanded = !root.powerMenuExpanded
                }
            }
        }
    }

    // =================================
    // POWER ACTIONS
    // =================================

    Item {
        id: powerActionsRow

        x: root.settings.controlCentrePadding

        y: header.y
            + header.height
            + root.settings.controlCentreSectionSpacing

        width: root.width - root.settings.controlCentrePadding * 2

        height: root.powerMenuExpanded ? root.settings.controlCentrePowerActionSize : 0

        visible: true
        enabled:
        root.powerMenuExpanded
        && !root.modalDialogOpen

        opacity: root.powerMenuExpanded ? 1 : 0

        clip: true

        Behavior on height {

            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.controlCentre.enabled

            IslandMorphAnimation {
                settings: root.settings
            }
        }

        Behavior on opacity {

            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.controlCentre.enabled

            IslandTransitionAnimation {
                settings: root.settings

                channel: "control-centre-fade"
            }
        }

        Row {

            anchors.centerIn: parent

            width: root.settings.controlCentrePowerActionSize * 4 + root.settings.controlCentrePowerActionSpacing * 3

            height: root.settings.controlCentrePowerActionSize

            spacing: root.settings.controlCentrePowerActionSpacing

            Repeater {
                model: ["shutdown", "reboot", "logout", "lock"]

                delegate: Rectangle {
                    required property string modelData

                    enabled: root.active && root.powerMenuExpanded && !root.modalDialogOpen

                    width: root.settings.controlCentrePowerActionSize

                    height: width

                    radius: width / 2

                    readonly property color actionBackground: {
                        switch (modelData) {
                        case "shutdown":
                            return root.settings.islandColors.common.error

                        case "reboot":
                            return root.settings.islandColors.common.warning

                        case "logout":
                            return root.settings.islandColors.common.success

                        default:
                            return root.settings.islandColors.controlCentre.elevated
                        }
                    }

                    readonly property color actionForeground: {
                        switch (modelData) {
                        case "shutdown":
                            return root.settings.islandColors.common.textOnError

                        case "reboot":
                            return root.settings.islandColors.common.textOnWarning

                        case "logout":
                            return root.settings.islandColors.common.textOnSuccess

                        default:
                            return root.settings.islandColors.controlCentre.text
                        }
                    }

                    color: actionHover.hovered ? Qt.darker(actionBackground, 1.08) : actionBackground

                    AdaptiveIcon {
                        anchors.centerIn: parent

                        width: root.settings.controlCentrePowerActionIconSize

                        height: width

                        settings: root.settings

                        source: root.settings.controlCentreAssetIconSource(modelData)

                        tintColor: parent.actionForeground
                    }

                    HoverHandler {
                        id: actionHover

                        enabled: parent.enabled

                        blocking: false

                        cursorShape: Qt.PointingHandCursor
                    }
                    
                    TapHandler {

                        enabled: parent.enabled


                        onTapped: root.requestPowerAction(modelData)
                    }

                    ControlCentreColorBehavior on color { settings: root.settings }
                }
            }
        }
    }

    // =================================
    // MEDIA PLAYER
    // =================================

    MediaPlayerCard {
        id: mediaPlayerCard

        enabled: !root.modalDialogOpen

        x: root.settings.controlCentrePadding

        y:
            powerActionsRow.y
            + powerActionsRow.height
            + root.settings.controlCentreSectionSpacing
                * root.powerActionsProgress

        width: root.width
            - root.settings.controlCentrePadding * 2

        height: root.settings.controlCentreMediaHeight

        opacity: root.expandedSection !== "" ? root.settings.controlCentreExpandedDimOpacity : 1

        settings: root.settings
        manager: root.manager

        sharedSurfaceRadius: root.sharedSurfaceRadius
    }


    // =================================
    // VOLUME AND BRIGHTNESS
    // =================================

    LevelSliders {
        id: levelSliders

        enabled: !root.modalDialogOpen

        x: root.settings.controlCentrePadding

        y: mediaPlayerCard.y
            + mediaPlayerCard.height
            + root.settings.controlCentreSectionSpacing

        width: root.width
            - root.settings.controlCentrePadding * 2

        opacity: root.expandedSection !== "" ? root.settings.controlCentreExpandedDimOpacity : 1

        settings: root.settings
        manager: root.manager

        sharedSurfaceRadius: root.sharedSurfaceRadius
    }

    // =================================
    // CONNECTIVITY CARDS
    // =================================

    Row {
        id: connectivityRow

        enabled: !root.modalDialogOpen

        visible: true

        x: root.settings.controlCentrePadding

        y: levelSliders.y
            + levelSliders.height
            + root.settings.controlCentreSectionSpacing

        width: root.width
            - root.settings.controlCentrePadding * 2

        height: root.settings.controlCentreConnectivityHeight

        spacing: root.settings.controlCentreCardSpacing

        // ---------------------------------
        // WI-FI
        // ---------------------------------

        ConnectivityCard {

            settings: root.settings

            sharedSurfaceRadius: root.sharedSurfaceRadius

            width: Math.max(0, (connectivityRow.width - connectivityRow.spacing) / 2)

            height: connectivityRow.height

            title: "Wi-Fi"

            iconSource: root.settings.controlCentreAssetIconSource("wifi")

            offIconSource: root.settings.controlCentreAssetIconSource("wifi-off")

            available: root.manager.connectivityService.wifiAvailable

            radioEnabled: root.manager.connectivityService.wifiEnabled

            connected: root.manager.connectivityService.connectedWifiNetwork !== null

            statusText: root.manager.connectivityService.connectedWifiNetwork ? root.manager.connectivityService.connectedWifiNetwork.name : ""

            selected: root.expandedSection === "wifi"

            opacity: root.expandedSection === "bluetooth" ? root.settings.controlCentreExpandedDimOpacity : 1

            onActivated: {
                root.expandedSection = root.expandedSection === "wifi" ? "" : "wifi"
            }

        }

        // ---------------------------------
        // BLUETOOTH
        // ---------------------------------

        ConnectivityCard {

            settings: root.settings

            sharedSurfaceRadius: root.sharedSurfaceRadius

            width: Math.max(0, (connectivityRow.width - connectivityRow.spacing) / 2)

            height: connectivityRow.height

            title: "Bluetooth"

            iconSource: root.settings.controlCentreAssetIconSource("bluetooth")

            offIconSource: root.settings.controlCentreAssetIconSource("bluetooth-off")

            available: root.manager.connectivityService.bluetoothAvailable

            radioEnabled: root.manager.connectivityService.bluetoothEnabled

            connected: root.manager.connectivityService.connectedBluetoothDevices.length > 0

            statusText:
                root.manager.connectivityService.connectedBluetoothDevices.length > 0
                ? root.manager.connectivityService.connectedBluetoothDevices[0].name
                : ""

            selected: root.expandedSection === "bluetooth"

            opacity: root.expandedSection === "wifi" ? root.settings.controlCentreExpandedDimOpacity : 1

            onActivated: {
                root.expandedSection = root.expandedSection === "bluetooth" ? "" : "bluetooth"
            }
        
        
        
        }
    }    
    // =================================
    // CONNECTIVITY DETAILS VIEW
    // =================================

        
    Item {
        id: connectivityDetailsReveal

        x: root.settings.controlCentrePadding

        y: connectivityRow.y + connectivityRow.height + root.settings.controlCentreSectionSpacing

        width: root.width - root.settings.controlCentrePadding * 2

        height: root.expandedSection !== "" ? root.settings.controlCentreConnectivityDetailsHeight : 0

        visible: root.connectivityDetailsVisible

        // The list is cut off while it opens and closes. A dialog in it dims the
        // whole popup, so then nothing is cut, and it lies over the tiles (R75:
        // only a box around the list was dimmed).
        readonly property bool dialogShown: connectivityDetails.modalDialogOpen && root.expandedSection !== ""

        clip: !dialogShown
        z: dialogShown ? 1 : 0

        opacity: root.expandedSection !== "" ? 1 : 0

        // =================================
        // GEOMETRY ANIMATION
        // Same as Power Actions
        // =================================

        Behavior on height {
            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.controlCentre.enabled

            IslandMorphAnimation {
                settings: root.settings
            }
        }

        // =================================
        // OPACITY ANIMATION
        // Same as Power Actions
        // =================================

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled && root.settings.motion.controlCentre.enabled

            IslandTransitionAnimation {
                settings: root.settings

                channel: "control-centre-fade"
            }
        }

        // Hidden once its height has really reached zero.
        onHeightChanged: {
            if (
                root.expandedSection === ""
                && height <= 0.5
            ) {
                root.connectivityDetailsVisible = false
            }
        }

        // =================================
        // CONNECTIVITY DETAILS
        // =================================

        ConnectivityDetails {
            id: connectivityDetails

            x: 0
            y: 0

            width: parent.width

            // The full height; the parent cuts it off while it opens.
            height: root.settings.controlCentreConnectivityDetailsHeight

            settings: root.settings
            manager: root.manager.connectivityService

            sharedSurfaceRadius: root.sharedSurfaceRadius

            active: root.active && root.expandedSection !== ""

            section: root.connectivityDetailsSection
        }
    }


        // =================================
        // QUICK TOGGLES
        // =================================

        QuickToggleGrid {

            x: root.settings.controlCentrePadding

            width: root.width - root.settings.controlCentrePadding * 2

            height: root.settings.controlCentreQuickToggleHeight

            // Always positioned below Connectivity.
            // When details are open, the grid moves below them.

            y: connectivityRow.y
                + connectivityRow.height
                + root.settings.controlCentreSectionSpacing
                + connectivityDetailsReveal.height
                + root.settings.controlCentreSectionSpacing
                    * root.connectivityDetailsProgress

            settings: root.settings

            manager: root.manager

            onRecordingOptionsRequested: {
                root.recordingOptionsClosing = false
                root.recordingOptionsOpen = true
            }

            enabled: root.active && !root.modalDialogOpen

        }
    }


    // =================================
    // POWER ACTION CONFIRMATION
    // =================================

    PowerActionDialog {

        anchors.fill: parent

        z: 50

        settings: root.settings

        sharedSurfaceRadius: root.sharedSurfaceRadius

        action: root.pendingSystemAction

        open: root.powerActionDialogOpen

        closing: root.powerActionDialogClosing

        busy: root.manager.systemActionBusy

        errorText: root.powerActionDialogError

        onConfirmRequested: root.confirmPowerAction()

        onCancelRequested: root.cancelPowerAction()

        onCloseAnimationFinished: root.finishPowerActionDialog()
    }

    // SCREEN RECORDING FEATURES DIALOG
    ScreenRecordingDialog {

        anchors.fill: parent

        settings: root.settings
        sharedSurfaceRadius: root.sharedSurfaceRadius

        open: root.recordingOptionsOpen
        closing: root.recordingOptionsClosing

        microphoneEnabled: root.manager.quickToggleRecordingMicEnabled

        recordingBusy: root.manager.quickToggleRecordingBusy

        onMicrophoneToggled: function(enabled) {
            root.manager.setQuickToggleRecordingMicEnabled(enabled)
        }

        onCloseRequested: {
            root.recordingOptionsOpen = false
            root.recordingOptionsClosing = true
        }

        onCloseAnimationFinished: {
            root.recordingOptionsClosing = false
        }
    }
}