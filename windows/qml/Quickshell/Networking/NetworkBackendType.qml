pragma Singleton
import QtQuick
QtObject {
    enum Value { None, NetworkManager, Iwd }
    function toString(v) { return String(v) }
}
