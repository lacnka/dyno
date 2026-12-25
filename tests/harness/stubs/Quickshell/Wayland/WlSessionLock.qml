import QtQuick
import Quickshell
import Quickshell.Io

// Stub of Quickshell.Wayland WlSessionLock (ext-session-lock-v1), modelled on
// Quickshell's session_lock.cpp:
//   * setting `locked` takes the lock at once; a refused lock (`refuse`, or no
//     surface component) leaves `locked` false and emits nothing;
//   * a taken lock creates one surface per screen in `screens` and emits
//     lockStateChanged; `secure` follows;
//   * releasing destroys the surfaces and emits lockStateChanged;
//   * compositorUnlock() is the compositor ending the lock on its own.
QtObject {
    id: root

    property bool locked: false
    property bool secure: false
    property Component surface: null

    // Test controls.
    property bool refuse: false
    // The compositor has not covered the screens yet: `secure` comes with cover().
    property bool slow: false
    function cover() { secure = locked }
    property var screens: Quickshell.screens
    property var surfaces: []
    property int lockCount: 0

    signal lockStateChanged()

    property bool reverting: false

    onLockedChanged: {
        if (reverting)
            return

        if (locked && (refuse || surface === null)) {
            reverting = true
            locked = false
            reverting = false
            return
        }

        if (locked) {
            lockCount++
            surfaces = screens.map(s => surface.createObject(null, { screen: s }))
            secure = !slow
        } else {
            surfaces.forEach(s => { if (s) s.destroy() })
            surfaces = []
            secure = false
        }

        lockStateChanged()
    }

    Component.onCompleted: FakeSystem.sessionLocks = FakeSystem.sessionLocks.concat([root])

    function compositorUnlock() {
        locked = false
    }
}
