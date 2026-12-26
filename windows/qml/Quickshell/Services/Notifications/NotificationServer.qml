import QtQuick
QtObject {
    id: root
    property bool keepOnReload: true
    property bool persistenceSupported: false
    property bool actionsSupported: false
    property bool imageSupported: false
    property var all: []
    readonly property var trackedNotifications: ({ get values() { return root.all.filter(n => n.tracked) } })
    signal notification(var notification)

    function signalOf() {
        const slots = []
        return { connect: slot => slots.push(slot), emit: (...args) => slots.forEach(slot => slot(...args)) }
    }

    function post(fields) {
        // `transient` stands for one that is shown and not kept.
        const n = Object.assign({ tracked: false, lastGeneration: false, appName: "", appIcon: "", image: "", desktopEntry: "", summary: "",
            body: "", urgency: 1, "transient": false, actions: [], expireTimeout: -1 }, fields)
        for (const name of ["closed", "summaryChanged", "bodyChanged", "actionsChanged", "urgencyChanged"])
            n[name] = root.signalOf()
        n.actions = n.actions.map(a => ({ identifier: a.identifier, text: a.text, invoke: () => { Native.notificationAction(n.id, a.identifier); n.close(2) } }))
        n.close = reason => {
            if (!n.tracked) return
            n.tracked = false
            root.all = root.all.filter(x => x !== n)
            Native.notificationClosed(n.id)
            n.closed.emit(reason)
        }
        n.dismiss = () => n.close(2)
        n.expire = () => n.close(1)
        root.all = root.all.concat([n])
        root.notification(n)
    }

    readonly property Connections link: Connections {
        target: Native
        function onNotificationPosted(fields) { root.post(fields) }
        function onNotificationRemoved(id) { root.all.filter(n => n.id === id).forEach(n => n.close(3)) }
    }
    Component.onCompleted: Native.notificationsReady()
}
