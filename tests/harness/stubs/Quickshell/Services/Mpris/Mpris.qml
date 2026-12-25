pragma Singleton
import QtQuick

// Stub of Quickshell.Services.Mpris: no players.
QtObject {
    property QtObject players: QtObject {
        property var values: []
    }
}
