import QtQuick
import "../layout"

// Wi-Fi and battery at the top right of the lock screen. Reads the shared
// services only; changes nothing.
Row {
    id: root

    required property var settings
    property var powerManager: null
    property var connectivityManager: null
    property string fontFamily: "sans-serif"

    readonly property bool wifiShown:
        connectivityManager !== null
        && connectivityManager.wifiAvailable
        && connectivityManager.wifiEnabled

    readonly property bool wifiConnected: wifiShown && connectivityManager.connectedWifiNetwork !== null

    readonly property bool batteryShown: powerManager !== null && powerManager.batteryAvailable

    spacing: 12

    AdaptiveIcon {
        settings: root.settings

        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18

        visible: root.wifiShown
        opacity: root.wifiConnected ? 1 : 0.45
        source: root.settings.iconUrl("control-centre/wifi")
        tintColor: "white"
    }

    Text {
        textFormat: Text.PlainText

        anchors.verticalCenter: parent.verticalCenter
        visible: root.batteryShown

        text: root.batteryShown ? root.powerManager.batteryPercentage + "%" : ""
        color: "white"

        font.family: root.fontFamily
        font.pixelSize: 13
        font.weight: Font.Medium
    }

    BatteryIcon {
        settings: root.settings

        anchors.verticalCenter: parent.verticalCenter
        height: 13

        visible: root.batteryShown
        percent: root.batteryShown ? root.powerManager.batteryPercentage : -1
        charging: root.batteryShown && root.powerManager.batteryStatus === "Charging"
        lowPower: root.batteryShown && root.powerManager.activeMode === "eco"
        showPercent: false
        tintColor: "white"
    }
}
