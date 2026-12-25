import QtQuick
import Quickshell.Io

// A program that is run, for whoever waits for its answer.
//
// Quickshell's Process says nothing with `exited` about a program that cannot
// be started (not installed): it only stops running, and what waits for an
// answer would wait for ever. Here such a run ends with code 127, as it does in
// a shell, and `missing` is true (R75).
Process {
    id: root

    property bool missing: false

    // This run sent `exited`.
    property bool ended: false

    onExited: root.ended = true

    onRunningChanged: {
        if (root.running) {
            root.ended = false
            root.missing = false
        } else {
            // One turn later: `exited` and the end of `running` come together.
            Qt.callLater(root.settle)
        }
    }

    function settle() {
        // Started again already.
        if (root.running)
            return

        if (root.ended) {
            root.ended = false
            return
        }

        root.missing = true
        root.exited(127, 1)
        root.ended = false
    }
}
