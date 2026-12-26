pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    readonly property var screens: Native.screens

    function env(name) { return Native.env(String(name)) }
    function iconPath(name, fallback) { return Native.iconPath(String(name || ""), fallback === true ? "" : String(fallback || "")) }
    function shellPath(p) { return Native.shellPath(String(p)) }
    function execDetached(command) { Native.detached(command) }
}
