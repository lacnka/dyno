pragma Singleton
import QtQuick
import Quickshell.Io
QtObject {
    // One screen, named like the test window's own screen, so a PanelWindow's
    // screen and a lock surface's screen match as they do in Quickshell.
    property var screens: [{ name: (Qt.application.screens.length > 0 && Qt.application.screens[0].name) || "eDP-1", x: 0, y: 0, width: 1280, height: 800 }]

    function env(name) {
        if (name === "HOME")
            return "/tmp"
        if (name === "XDG_RUNTIME_DIR")
            return "/run/user/1000"
        return ""
    }
    function iconPath(name, fallback) { return "" }
    function shellPath(p) { return "/tmp/" + p }
    function execDetached(command) { FakeSystem.log.push("exec:" + command.join(" ")) }
}
