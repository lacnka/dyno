import QtQuick

// On Windows the picture is given to Windows itself: the icons of the desktop
// stay on top of it, and it is still there when DynoShell is closed.
Item {
    id: root

    property bool turnedOn: false
    property var manager: null
    property string fillName: "fill"
    property color backgroundColor: "#101014"
    property real dim: 0
    property bool animate: true
    property bool parallax: false
    property int parallaxAmount: 10
    property int parallaxWorkspaces: 10
    property string parallaxDirection: "horizontal"
    property int windowCount: 0

    visible: false

    readonly property string picture: root.turnedOn && root.manager && Native.screens.length > 0 ? String(root.manager.pathFor(Native.screens[0].name)) : ""

    onPictureChanged: later.restart()
    onFillNameChanged: later.restart()

    Timer {
        id: later
        interval: 300
        onTriggered: if (root.picture !== "") Native.setWallpaper(root.picture, root.fillName)
    }
}
