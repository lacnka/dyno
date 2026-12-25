import QtQuick
import Quickshell.Io

QtObject {
    id: root

    // This service only runs an explicitly submitted user command.
    // It never elevates privileges and never runs commands automatically.
    property bool running: false
    property string output: ""
    property string error: ""
    property int exitCode: 0
    property string lastCommand: ""
    property int maximumCommandLength: 512
    property int maximumOutputLength: 32768

    // Set by stop() until the process has ended.
    property bool stopping: false

    // Ends a running command (R67: one that never ended, like ping, blocked every later command).
    function stop() {
        if (!root.running || root.stopping)
            return false
        root.stopping = true
        commandProcess.running = false
        return true
    }

    function clearOutput() {
        if (root.running)
            return

        root.output = ""
        root.error = ""
        root.exitCode = 0
        root.lastCommand = ""
    }

    // Keep retained output bounded while reading the process stream.
    // SplitParser emits chunks instead of buffering the entire stream.
    function appendOutput(target, chunk) {
        const value = String(chunk || "")
        if (!value)
            return

        const current = target === "stderr"
            ? root.error
            : root.output

        const remaining = root.maximumOutputLength - current.length
        if (remaining <= 0)
            return

        const bounded = (current + value).slice(0, root.maximumOutputLength)

        if (target === "stderr")
            root.error = bounded
        else
            root.output = bounded
    }

    function execute(commandText) {
        const command = String(commandText || "").trim()

        if (root.running) {
            root.error = "A command is already running."
            return false
        }

        if (!command) {
            root.error = "Enter a command first."
            return false
        }

        if (command.length > root.maximumCommandLength) {
            root.error = "Command is too long."
            return false
        }

        if (command.includes("\u0000")) {
            root.error = "Command contains an invalid character."
            return false
        }

        root.clearOutput()
        root.lastCommand = command
        root.running = true

        commandProcess.command = ["/bin/sh", "-lc", command]
        commandProcess.running = true
        return true
    }

    property var commandProcess: Command {

        stdout: SplitParser {
            // Empty delimiter emits chunks as data becomes available.
            splitMarker: ""

            onRead: data =>
                root.appendOutput("stdout", data)
        }

        stderr: SplitParser {
            splitMarker: ""

            onRead: data =>
                root.appendOutput("stderr", data)
        }

        onExited: (code, status) => {
            const stopped = root.stopping
            root.stopping = false
            root.running = false
            root.exitCode = code

            if (stopped) {
                root.error = "Stopped."
            } else if (code !== 0 && root.error.length === 0) {
                root.error = "Command failed with exit code " + code
            }

            if (
                code === 0
                && root.output.length === 0
                && root.error.length === 0
            ) {
                root.output = "Command completed."
            }
        }
    }

    Component.onDestruction: {
        if (commandProcess.running)
            commandProcess.running = false

        root.running = false
    }

}
