pragma Singleton
import QtQuick
QtObject {
    enum Value { Unknown, NoSecrets, WifiAuthTimeout, WifiClientDisconnected, WifiClientFailed, WifiNetworkLost }
    function toString(v) { return String(v) }
}
