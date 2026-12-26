pragma Singleton
import QtQuick
QtObject {
    enum Value { Disconnected, Connecting, Connected, Disconnecting }
    function toString(v) { return String(v) }
}
