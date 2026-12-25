pragma Singleton
import QtQuick
QtObject {
    property var devices: ({ values: [] })
    property var displayDevice: null
    property bool onBattery: false
}
