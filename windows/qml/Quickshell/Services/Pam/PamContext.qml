import QtQuick

// Asks for DynoShell's own passcode (lock.py). Without one, Enter is enough.
QtObject {
    id: root

    property bool active: false
    property string config: ""
    property string configDirectory: ""
    property string user: ""
    property string message: ""
    property bool messageIsError: false
    property bool responseRequired: false
    property bool responseVisible: false
    property string typed: ""
    signal completed(int result)
    signal error(int error)
    signal pamMessage()

    function start() {
        active = true
        Qt.callLater(ask)
        return true
    }

    function ask() {
        if (!active || responseRequired || check.running)
            return
        message = SecondLock.passcodeSet ? "Enter Passcode" : "Press Enter to open"
        messageIsError = false
        responseRequired = true
        pamMessage()
    }

    function abort() {
        check.stop()
        typed = ""
        responseRequired = false
        active = false
    }

    function respond(response) {
        responseRequired = false
        typed = response
        check.restart()
    }

    function end(good, text) {
        abort()
        message = text
        messageIsError = text !== ""
        completed(good ? 0 : 1)
    }

    // A moment later: the check takes one frame, and the field shows first that it was sent.
    readonly property Timer check: Timer {
        interval: 120
        onTriggered: {
            const answer = SecondLock.check(root.typed)
            root.end(answer.good, answer.message)
        }
    }

    readonly property Connections forgotten: Connections {
        target: SecondLock
        function onLetIn() { if (root.active) root.end(true, "") }
    }
}
