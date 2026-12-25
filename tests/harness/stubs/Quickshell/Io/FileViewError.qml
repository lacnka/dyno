pragma Singleton
import QtQuick

// Stub of Quickshell.Io FileViewError (a singleton enum, values as in
// Quickshell's fileview.hpp).
QtObject {
    enum Values { Success, Unknown, FileNotFound, PermissionDenied, NotAFile }

    function toString(value) {
        return ["Success", "Unknown", "FileNotFound", "PermissionDenied", "NotAFile"][value] || "Unknown"
    }
}
