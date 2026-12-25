import QtQuick
import Quickshell.Services.Notifications
import "../data/NotificationModel.js" as NotificationModel

// DynoShell as the notification program of the desktop, so that no other one
// (Mako, Dunst) has to be installed. Loaded by NotificationManager when no other
// runs. If another one has the name on D-Bus all the same, Quickshell takes over
// as soon as that one ends.
Item {
    id: root

    visible: false

    // Something came, went or was replaced by its application.
    signal changed()

    // The same shape as `makoctl list -j`, so NotificationModel reads both.
    function list() {
        return root.all().map(NotificationModel.fromServer)
    }

    function all() {
        return Array.from(server.trackedNotifications.values)
    }

    function find(id) {
        return root.all().find(n => n.id === Number(id)) || null
    }

    function dismiss(id) {
        const n = root.find(id)
        if (n)
            n.dismiss()
    }

    // A copy of the list: it shrinks with every one that goes.
    function dismissAll() {
        root.all().forEach(n => n.dismiss())
    }

    function invoke(id, key) {
        const n = root.find(id)
        const action = n ? Array.from(n.actions).find(a => a.identifier === key) : null
        if (!action)
            return false
        action.invoke()
        return true
    }

    // The application asked that it is not kept once it was shown.
    function dropTransient(id) {
        const n = root.find(id)
        if (n && n.transient)
            n.expire()
    }

    function follow(n) {
        n.closed.connect(() => root.changed())
        n.summaryChanged.connect(() => root.changed())
        n.bodyChanged.connect(() => root.changed())
        n.actionsChanged.connect(() => root.changed())
        n.urgencyChanged.connect(() => root.changed())
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true
            // After a hot reload the ones from before come here once more.
            root.follow(n)

            NotificationModel.surplus(root.all()).forEach(old => old.expire())
            root.changed()
        }
    }
}
