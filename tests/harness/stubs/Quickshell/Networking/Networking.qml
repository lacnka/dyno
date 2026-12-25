pragma Singleton
import QtQuick
QtObject {
    property var devices: ({ values: [] })
    property bool wifiEnabled: false
    property bool wifiHardwareEnabled: true
    property int backend: 0
    property int connectivity: 0
    property bool canCheckConnectivity: true
    property bool connectivityCheckEnabled: true
    property int connectivityChecks: 0
    function checkConnectivity() { connectivityChecks++ }
}
