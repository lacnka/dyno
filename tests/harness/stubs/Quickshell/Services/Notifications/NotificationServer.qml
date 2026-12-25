import QtQuick

// Stub of Quickshell's notification server: `post` plays the application. The
// notifications are plain objects, because QML itself cannot declare a property
// called "transient".
QtObject {
    id: root

    property bool keepOnReload: true
    property bool persistenceSupported: false
    property bool actionsSupported: false
    property bool imageSupported: false
    property var all: []
    readonly property var trackedNotifications: ({ get values() { return root.all.filter(n => n.tracked) } })

    signal notification(var notification)

    function fakeSignal() {
        const slots = []
        return { connect: slot => slots.push(slot), emit: (...args) => slots.forEach(slot => slot(...args)) }
    }

    function post(fields) {
        const n = Object.assign({ tracked: false, lastGeneration: false, appIcon: "", image: "", desktopEntry: "",
            body: "", urgency: 1, transient: false, actions: [] }, fields)
        for (const name of ["closed", "summaryChanged", "bodyChanged", "actionsChanged", "urgencyChanged"])
            n[name] = root.fakeSignal()
        n.close = reason => { n.tracked = false; n.closed.emit(reason) }
        n.dismiss = () => n.close(2)
        n.expire = () => n.close(1)
        all = all.concat([n])
        notification(n)
        return n
    }
}
