import QtQuick
// A click outside DynoShell's windows closes what is open.
QtObject {
    id: root
    property bool active: false
    property var windows: []
    signal cleared()
    onActiveChanged: Native.grab(root.active)
    readonly property Connections link: Connections {
        target: Native
        function onClickedOutside() { if (root.active) root.cleared() }
    }
}
