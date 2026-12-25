pragma Singleton
import QtQuick

// Values of Quickshell's PamResult enum (services/pam/conversation.hpp).
QtObject {
    enum Values { Success = 0, Failed = 1, Error = 2, MaxTries = 3 }
}
