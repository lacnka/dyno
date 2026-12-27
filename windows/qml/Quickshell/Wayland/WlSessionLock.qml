import QtQuick
import QtQuick.Window
import QtQml.Models

// One window over each screen. Staying above everything, the keyboard and Windows itself are in lock.py.
QtObject {
    id: root

    property bool locked: false
    property bool secure: false
    property Component surface: null

    signal lockStateChanged()

    onLockedChanged: {
        if (!locked)
            secure = false
        lockStateChanged()
    }

    readonly property Instantiator windows: Instantiator {
        active: root.locked
        model: Native.screens

        delegate: Window {
            id: cover

            required property var modelData
            property Item face: null
            readonly property bool leaving: face !== null && face.manager.phase === "unlocking"

            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            flags: Qt.FramelessWindowHint | Qt.Tool | Qt.NoDropShadowWindowHint | Qt.WindowStaysOnTopHint
            color: "transparent"
            transientParent: null
            visible: true

            onClosing: close => close.accepted = false
            onFrameSwapped: if (root.locked) root.secure = true

            // What lies behind it may be the wallpaper and not the desktop: the end of the unlocking blends into the real one.
            onLeavingChanged: if (leaving) fade.restart()
            SequentialAnimation {
                id: fade
                PauseAnimation { duration: cover.face ? cover.face.manager.unlockMs * 0.6 : 0 }
                NumberAnimation { target: cover.face; property: "opacity"; to: 0; duration: cover.face ? cover.face.manager.unlockMs * 0.4 : 0 }
            }

            Component.onCompleted: {
                face = root.surface.createObject(cover.contentItem, { screen: modelData })
                if (face) {
                    face.width = Qt.binding(() => cover.width)
                    face.height = Qt.binding(() => cover.height)
                }
                SecondLock.cover(cover)
            }
            Component.onDestruction: SecondLock.uncover(cover)
        }
    }
}
