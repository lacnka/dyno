import QtQuick
import Quickshell
import Quickshell.Wayland

// Takes a still picture of every screen just before the lock starts, so the
// first frame of each lock surface already shows the desktop.
//
// Why: Hyprland treats the session as locked once every lock surface has drawn
// one frame, and from then on draws black under it instead of the desktop. A
// screen copy started by the lock surface itself arrives a frame later, so the
// lock showed one black frame (a flicker). Here the copy is made while the
// desktop is still shown, turned into a picture (grabToImage) and handed to the
// lock surfaces as an image they draw from their first frame.
//
// Lives in a visible window (grabToImage needs one) inside a 0x0 clipped item,
// so nothing of it is ever seen. The copies exist only while capturing.
// LockScreenManager drives it: capture(), then `finished`, urlFor(), clear().
Item {
    id: root

    width: 0
    height: 0
    clip: true

    property var screens: Quickshell.screens

    // Turns an item into a picture. Tests replace it (the test window is
    // never drawn, so a real grab would never answer).
    property var grabber: (item, size, done) => item.grabToImage(done, size)

    property bool capturing: false
    property int pending: 0

    // Screen name -> grab result. Kept in a plain object that is changed in
    // place: a lock surface reads its picture once, and clearing the pictures
    // after the unlock must not change what a surface still on screen shows.
    readonly property var pictures: ({})
    property int pictureCount: 0

    signal finished(bool complete)

    // Starts a copy of every screen. Returns false (and emits nothing) when
    // there is no screen to copy.
    function capture() {
        root.clear()

        if (!root.screens || root.screens.length === 0)
            return false

        root.pending = root.screens.length
        root.capturing = true

        return true
    }

    // Stops a capture that took too long; pictures already taken stay.
    function cancel() {
        root.capturing = false
        root.pending = 0
    }

    function urlFor(screenName) {
        const picture = root.pictures[String(screenName)]

        return picture && picture.url ? String(picture.url) : ""
    }

    // Lets go of the pictures (several megabytes each).
    function clear() {
        for (const name of Object.keys(root.pictures))
            delete root.pictures[name]

        root.pictureCount = 0
    }

    function store(screenName, picture) {
        if (!root.capturing)
            return

        if (picture && picture.url) {
            root.pictures[screenName] = picture
            root.pictureCount = Object.keys(root.pictures).length
        } else {
            console.warn("[LockScreen] Could not take a picture of screen", screenName)
        }

        root.pending -= 1

        // Finished a moment later: a grab refused at once arrives while the
        // copies are still being created, and ending then would change the
        // list being built.
        if (root.pending <= 0)
            Qt.callLater(root.complete)
    }

    function complete() {
        if (!root.capturing || root.pending > 0)
            return

        root.capturing = false
        root.finished(root.pictureCount === root.screens.length)
    }

    Repeater {
        model: root.capturing ? root.screens : []

        ScreencopyView {
            id: copy

            required property var modelData

            property bool asked: false

            captureSource: modelData
            live: false
            paintCursor: false

            // In logical pixels, like the screen; the picture itself is taken
            // at the copy's own (real pixel) size.
            readonly property size screenSize:
                Qt.size(Math.max(1, Number(modelData.width) || 1), Math.max(1, Number(modelData.height) || 1))

            width: screenSize.width
            height: screenSize.height

            onHasContentChanged: copy.takePicture()
            // A moment later: a Repeater sets modelData (and so the size) only
            // after the copy reports itself complete.
            Component.onCompleted: Qt.callLater(copy.takePicture)

            function takePicture() {
                if (!copy.hasContent || copy.asked)
                    return

                copy.asked = true

                const name = String(copy.modelData.name)
                const size = copy.sourceSize && copy.sourceSize.width >= 1 && copy.sourceSize.height >= 1
                    ? Qt.size(Math.round(copy.sourceSize.width), Math.round(copy.sourceSize.height))
                    : Qt.size(Math.round(copy.screenSize.width), Math.round(copy.screenSize.height))

                // Held here: a late answer can arrive after this copy is gone
                // (capture cancelled), when `root` no longer resolves from it.
                const capture = root
                let started = false

                try {
                    started = root.grabber(copy, size, picture => capture.store(name, picture))
                } catch (error) {
                    console.warn("[LockScreen] Picture of screen", name, "failed:", error)
                }

                if (!started)
                    root.store(name, null)
            }
        }
    }
}
