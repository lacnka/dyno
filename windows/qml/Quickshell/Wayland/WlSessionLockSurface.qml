import QtQuick

// An item the size of a screen, inside the window that WlSessionLock.qml makes.
// `screen` is one of Native.screens.
Item {
    property var screen: null
    property color color: "black"

    width: 1280
    height: 800
}
