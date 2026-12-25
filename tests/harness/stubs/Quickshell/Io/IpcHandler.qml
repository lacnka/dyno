import QtQuick

// Stub of Quickshell.Io IpcHandler: registers itself in FakeSystem.ipc by
// target, so a test can call its functions as `qs ipc call` would.
QtObject {
    id: root

    property string target: ""
    property bool enabled: true

    Component.onCompleted: {
        const next = Object.assign({}, FakeSystem.ipc)
        next[root.target] = root
        FakeSystem.ipc = next
    }
}
