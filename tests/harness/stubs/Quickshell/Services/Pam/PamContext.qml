import QtQuick

// Stub of Quickshell.Services.Pam PamContext, driven by FakePam. Follows the
// real order: a message updates message/messageIsError/responseRequired and
// then emits pamMessage; completed() ends the conversation (active false).
QtObject {
    id: root

    property bool active: false
    property string config: "login"
    property string configDirectory: "/etc/pam.d"
    property string user: ""
    property string message: ""
    property bool messageIsError: false
    property bool responseRequired: false
    property bool responseVisible: false

    signal completed(int result)
    signal error(int error)
    signal pamMessage()

    property int conversation: 0

    function say(text, isError, wantsResponse) {
        message = text
        messageIsError = isError
        responseRequired = wantsResponse
        pamMessage()
    }

    function end(result) {
        conversation++
        active = false
        responseRequired = false
        completed(result)
    }

    function start() {
        if (active)
            return true
        if (FakePam.mode === "start-fail")
            return false

        FakePam.starts++
        active = true
        FakePam.maxActive = Math.max(FakePam.maxActive, 1)
        const id = ++conversation

        Qt.callLater(() => {
            if (!root.active || root.conversation !== id)
                return
            if (FakePam.mode === "info-first")
                root.say("Place your finger on the reader", false, false)
            root.say("Password: ", false, true)
        })
        return true
    }

    function abort() {
        if (!active)
            return
        FakePam.aborts++
        conversation++
        active = false
        responseRequired = false
    }

    function respond(response) {
        if (!active || !responseRequired) {
            console.warn("PamContext.respond called while no response was wanted")
            return
        }

        FakePam.responses++
        responseRequired = false
        const id = conversation
        const right = String(response) === FakePam.password

        Qt.callLater(() => {
            if (!root.active || root.conversation !== id || FakePam.mode === "hang")
                return
            if (right)
                root.end(0)
            else if (FakePam.mode === "maxtries")
                root.end(3)
            else if (FakePam.mode === "locked-account") {
                root.say("The account is locked due to 3 failed logins.", true, false)
                root.end(1)
            } else
                root.end(1)
        })
    }
}
