import QtQuick

// Stub of Quickshell's Region (window input mask).
QtObject {
    property var item: null
    property int intersection: 0
    property int shape: 0
    property real x: 0
    property real y: 0
    property real width: 0
    property real height: 0
    default property list<QtObject> regions

    signal changed()
}
