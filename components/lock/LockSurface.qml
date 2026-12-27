import QtQuick
import Quickshell
import Quickshell.Wayland

// One lock surface per screen (created by LockScreenManager's WlSessionLock).
// Behind the blur lies a still copy of this screen: the picture taken just
// before the lock, or else a copy made here as the lock starts.
WlSessionLockSurface {
    id: root

    required property var settings
    required property var manager

    property var mediaManager: null
    property var powerManager: null
    property var connectivityManager: null
    property var updateManager: null

    // See-through until the content draws: the first frame then shows the
    // desktop the compositor still draws (or its own black once locked), not
    // a dark frame before the copy of the desktop arrives. Quickshell advises
    // a transparent surface with coloured content, as done here.
    color: "transparent"

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // For tests.
    readonly property alias content: content

    LockScreenContent {
        id: content

        anchors.fill: parent

        settings: root.settings
        manager: root.manager
        mediaManager: root.mediaManager
        powerManager: root.powerManager
        connectivityManager: root.connectivityManager
        updateManager: root.updateManager

        now: clock.date

        showIsland:
            root.screen !== null
            && root.manager.islandScreenName !== ""
            && root.screen.name === root.manager.islandScreenName

        backdrop: root.stillPicture !== "" && !root.stillPictureFailed ? stillCopy : liveCopy
    }

    // The picture of this screen taken just before the lock (see
    // LockBackdropCapture): drawn from the first frame, loaded at once.
    readonly property string stillPicture: root.screen ? root.manager.backdropUrl(root.screen.name) : ""
    property bool stillPictureFailed: false

    Component {
        id: stillCopy

        Image {
            source: root.stillPicture
            asynchronous: false
            cache: false
            smooth: true

            onStatusChanged: {
                if (status === Image.Error) {
                    console.warn("[LockScreen] The picture of the screen could not be shown; copying the screen again.")
                    root.stillPictureFailed = true
                }
            }
        }
    }

    // Without a picture: a copy of the screen made by the surface itself. It
    // arrives a frame or two later (the content waits for it).
    Component {
        id: liveCopy

        ScreencopyView {
            captureSource: root.screen
            live: false
            paintCursor: false
        }
    }
}
