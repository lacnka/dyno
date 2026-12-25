import QtQuick
import Quickshell.Io

// Programs that run one after the other, each with a time limit (R75: several
// services had a copy of this, and two of them waited for ever when a program
// did not end).
//
// `run(command, timeoutMs, done)`: `done(code, output, errors)` comes once,
// whatever happens. A program that is not installed gives 127, one that did
// not end in time is stopped and gives 124, as in a shell.
QtObject {
    id: root

    // For the messages in the log.
    property string name: "Command"

    // The programs that wait, and the one that runs (or null).
    property var waiting: []
    property var current: null

    readonly property bool busy: root.current !== null

    function run(command, timeout, done) {
        root.waiting = root.waiting.concat([{ command: command, timeout: timeout, done: done }])

        if (root.current === null)
            root.next()
    }

    function next() {
        if (root.waiting.length === 0)
            return

        const job = root.waiting[0]
        root.waiting = root.waiting.slice(1)

        const program = template.createObject(root, { job: job })
        root.current = program

        root.watchdog.interval = job.timeout
        root.watchdog.restart()

        program.command = job.command
        program.running = true
    }

    // The answer of `program`; one that was given up on has no say any more.
    function finish(program, code, output, errors) {
        if (root.current !== program)
            return

        root.watchdog.stop()
        root.current = null

        try {
            if (program.job.done)
                program.job.done(code, String(output || ""), String(errors || ""))
        } catch (error) {
            console.warn("[" + root.name + "] The result of " + program.job.command[0] + " could not be used:", error)
        }

        program.destroy(2000)

        // The answer may have started the next one already.
        if (root.current === null)
            root.next()
    }

    readonly property var watchdog: Timer {
        repeat: false

        onTriggered: {
            const stuck = root.current

            if (stuck === null)
                return

            console.warn("[" + root.name + "] Took too long and was stopped: " + stuck.job.command[0])
            root.finish(stuck, 124, "", "timed out")
            stuck.running = false
        }
    }

    readonly property Component template: Component {
        Command {
            id: program

            property var job: null

            stdout: StdioCollector { id: collectedOutput }
            stderr: StdioCollector { id: collectedErrors }

            onExited: (exitCode, exitStatus) =>
                root.finish(program, exitCode, collectedOutput.text, collectedErrors.text)
        }
    }
}
