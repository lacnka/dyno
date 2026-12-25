pragma Singleton
import QtQuick
QtObject {
    enum Value { None, Wired, Wifi }
    function toString(v) { return String(v) }
}
