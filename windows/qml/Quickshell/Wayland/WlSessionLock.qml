import QtQuick
// The password belongs to Windows, so its own lock screen does the locking.
QtObject {
    property bool locked: false
    property bool secure: false
    property Component surface: null
    signal lockStateChanged()
    onLockedChanged: if (locked) { Native.lockWindows(); Qt.callLater(() => { locked = false; lockStateChanged() }) }
}
