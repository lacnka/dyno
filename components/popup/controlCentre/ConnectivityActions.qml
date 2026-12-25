
import QtQuick
import "../../layout"

Item {
    id: root

    required property var settings
    required property var manager
    required property bool isWifi

    readonly property bool available: isWifi ? manager.wifiAvailable : manager.bluetoothAvailable

    readonly property bool radioEnabled: isWifi ? manager.wifiEnabled : manager.bluetoothEnabled

    readonly property bool scanning: isWifi ? manager.wifiScanning : manager.bluetoothScanning

    function toggleScan() {
        if (!available || !radioEnabled)
            return

        if (isWifi) {
            if (manager.wifiScanning)
                manager.stopWifiScan()
            else
                manager.startWifiScan()
        } else {
            if (manager.bluetoothScanning)
                manager.stopBluetoothScan()
            else
                manager.startBluetoothScan()
        }
    }

    // =================================
    // RADIO TOGGLE
    // =================================

    ConnectivityToggle {

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        settings: root.settings

        checked: root.radioEnabled
        available: root.available

        onToggled: function(nextValue) {
            if (root.isWifi)
                root.manager.setWifiEnabled(nextValue)
            else
                root.manager.setBluetoothEnabled(nextValue)
        }
    }

    // =================================
    // SCAN BUTTON
    // =================================

    Item {

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        width: root.settings.controlCentreScanButtonSize

        height: parent.height

        opacity: root.available && root.radioEnabled ? 1 : root.settings.controlCentreUnavailableOpacity

        AdaptiveIcon {
            id: scanIcon

            settings: root.settings

            anchors.centerIn: parent

            width: root.settings.controlCentreScanIconSize

            height: width

            source: root.settings.controlCentreAssetIconSource(root.scanning ? "spinner" : "scan")

            tintColor:
                root.scanning
                ? root.settings.islandColors.controlCentre.accent
                : root.settings.islandColors.controlCentre.text
        }

        RotationAnimation {
            target: scanIcon
            property: "rotation"

            from: 0
            to: 360

            duration: root.settings.motion.controlCentre.scanRotationDuration

            loops: Animation.Infinite

            running:
                root.scanning
                && root.settings.motion.global.motionEnabled
                && root.settings.motion.controlCentre.enabled

            onStopped: scanIcon.rotation = 0
        }

        HoverHandler {
            cursorShape: root.available && root.radioEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: root.available && root.radioEnabled


            onTapped: root.toggleScan()
        }
    }
}
