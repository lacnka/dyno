import QtQuick

// Stub of Quickshell.Io Process: runs nothing, asks FakeSystem what a command
// would do. Only what the services under test use is implemented.
QtObject {
    id: root

    property var command: []
    property bool running: false
    property var environment: ({})
    property var stdout: null
    property var stderr: null
    property bool stdinEnabled: false
    property string written: ""      // what was sent to standard input

    function write(text) { written += text }

    signal exited(int exitCode, int exitStatus)

    function signal(number) { FakeSystem.signal(root, number) }
    function startDetached() { FakeSystem.log.push("detached:" + command.join(" ")) }

    // Like Quickshell's startProcessIfReady: a process with no command yet
    // waits for one (QML may set `running` before `command`).
    property bool started: false

    function startIfReady() {
        if (!running || started || !command || command.length === 0)
            return
        written = ""
        started = true
        FakeSystem.start(root)
    }

    onCommandChanged: startIfReady()

    onRunningChanged: {
        if (running) {
            startIfReady()
        } else {
            started = false
            FakeSystem.stop(root)
        }
    }
}
