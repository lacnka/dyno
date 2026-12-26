import QtQuick

QtObject {
    id: root

    property string path: ""
    property bool atomicWrites: true
    property bool printErrors: true
    property bool blockLoading: false
    property bool blockWrites: false
    property bool preload: true
    property bool watchChanges: false
    default property QtObject adapter: null

    signal loaded()
    signal loadFailed(int error)
    signal saveFailed(int error)
    signal saved()
    signal fileChanged()
    signal adapterUpdated()

    property string content: ""
    property bool read: false
    property bool filling: false

    onAdapterChanged: {
        if (!adapter) return
        for (const key in adapter) {
            const changed = adapter[key + "Changed"]
            if (key !== "objectName" && typeof changed === "function" && typeof changed.connect === "function")
                changed.connect(() => { if (!root.filling) root.adapterUpdated() })
        }
    }

    function writeAdapter() {
        if (!adapter) return
        const values = {}
        for (const key in adapter) {
            const value = adapter[key]
            if (key !== "objectName" && (typeof value === "boolean" || typeof value === "number" || typeof value === "string"))
                values[key] = value
        }
        setText(JSON.stringify(values, null, 2))
    }

    function fillAdapter() {
        if (!adapter) return
        let values = {}
        try { values = JSON.parse(content) } catch (error) { return }
        root.filling = true
        for (const key in values)
            if (key in adapter && key !== "objectName")
                adapter[key] = values[key]
        root.filling = false
    }

    function load() {
        const got = Native.readFile(root.path)
        root.content = got.error === 0 ? got.text : ""
        root.read = true
        return got.error
    }

    // Reading `content` makes a binding on text() follow the file.
    function text() {
        if (!root.read && root.path !== "")
            Qt.callLater(root.reload)
        return root.content
    }

    function setText(text) {
        const where = root.path
        const failed = Native.writeFile(where, String(text))
        root.content = String(text)
        root.read = true
        Qt.callLater(() => failed === 0 ? root.saved() : root.saveFailed(failed))
    }

    property Timer pending: Timer {
        interval: 0
        onTriggered: {
            if (root.path === "") return
            const error = root.load()
            if (error === 0) {
                root.fillAdapter()
                root.loaded()
            } else
                root.loadFailed(error)
        }
    }

    function reload() { if (path !== "") pending.restart() }
    function waitForJob() { return true }

    onPathChanged: {
        read = false
        if (path === "") return
        if (blockLoading) load()
        if (preload) pending.restart()
    }
}
