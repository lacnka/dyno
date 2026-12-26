pragma Singleton
import QtQuick

// Values of Quickshell's PamError enum (services/pam/conversation.hpp).
QtObject {
    enum Values { StartFailed = 1, TryAuthFailed = 2, InternalError = 3 }

    function toString(value) {
        return ["", "StartFailed", "TryAuthFailed", "InternalError"][value] || "Unknown"
    }
}
