pragma Singleton
import QtQuick
QtObject {
    enum Value { Disconnected, Connected, Disconnecting, Connecting }
    function toString(v) { return String(v) }
}
