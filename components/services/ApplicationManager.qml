import QtQuick

QtObject {
    function launch(entry) {
        if (!entry || typeof entry.execute !== "function")
            return false

        try {
            entry.execute()
            return true
        } catch (error) {
            console.warn("[ApplicationManager]", String(error && error.message || error))
            return false
        }
    }
}
