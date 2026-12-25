import QtQuick

// Stub of Quickshell.Io FileView: setText records the text in FakeSystem.
// Reading: a path that FakeSystem.files holds "loads" (loaded), any other
// path fails to load (loadFailed), one event loop turn after the path is set.
QtObject {
    id: root

    property string path: ""
    property bool atomicWrites: false
    property bool printErrors: true

    signal loaded()
    signal loadFailed(int error)
    signal saveFailed(int error)
    signal saved()
    signal fileChanged()
    signal adapterUpdated()

    property bool blockLoading: false
    property bool blockWrites: false
    property bool preload: true

    // A JsonAdapter child (shell.qml): filled from the JSON text on load,
    // written back by writeAdapter().
    default property QtObject adapter: null
    property bool watchChanges: false

    function writeAdapter() {
        if (!adapter)
            return
        const values = {}
        for (const key in adapter) {
            const value = adapter[key]
            if (typeof value === "boolean" || typeof value === "number" || typeof value === "string")
                values[key] = value
        }
        delete values.objectName
        setText(JSON.stringify(values, null, 2))
    }

    // Like JsonAdapter: a change to any of its values is reported, so the
    // shell saves the file.
    onAdapterChanged: {
        if (!adapter)
            return
        for (const key in adapter) {
            const changed = adapter[key + "Changed"]
            if (key !== "objectName" && typeof changed === "function" && typeof changed.connect === "function")
                changed.connect(root.adapterUpdated)
        }
    }

    function fillAdapter() {
        if (!adapter)
            return
        let values = {}
        try {
            values = JSON.parse(text())
        } catch (error) {
            return
        }
        for (const key in values) {
            if (key in adapter && key !== "objectName")
                adapter[key] = values[key]
        }
    }

    function text() {
        return Object.prototype.hasOwnProperty.call(FakeSystem.files, path) ? FakeSystem.files[path] : ""
    }

    function setText(text) {
        if (FakeSystem.saveFails) {
            Qt.callLater(() => root.saveFailed(3))   // FileViewError.PermissionDenied
            return
        }
        const next = Object.assign({}, FakeSystem.files)
        next[path] = String(text)
        FakeSystem.files = next
        FakeSystem.fileWrites++
        // Only a blocking write is on the disk when this returns.
        const where = path
        const write = () => { const disk = Object.assign({}, FakeSystem.disk); disk[where] = String(text); FakeSystem.disk = disk }
        if (blockWrites)
            write()
        Qt.callLater(() => { write(); root.saved() })
    }

    // One event loop turn later, like a real read; a Timer (not a closure)
    // so a FileView destroyed in the meantime reads nothing.
    property string pendingPath: ""

    property Timer pendingRead: Timer {
        interval: 0
        repeat: false
        onTriggered: {
            const wanted = root.pendingPath
            if (wanted === "" || root.path !== wanted)
                return
            if (Object.prototype.hasOwnProperty.call(FakeSystem.files, wanted)) {
                root.fillAdapter()
                root.loaded()
            }
            else
                root.loadFailed(2)   // FileViewError.FileNotFound
        }
    }

    function reload() {
        if (path === "")
            return
        root.pendingPath = path
        root.pendingRead.restart()
    }

    onPathChanged: {
        if (path === "")
            return
        root.pendingPath = path
        root.pendingRead.restart()
    }
}
