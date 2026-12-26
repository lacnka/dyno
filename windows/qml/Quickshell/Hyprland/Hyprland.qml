pragma Singleton
import QtQuick
QtObject {
    id: root
    signal rawEvent(var event)
    property var workspaces: ({ values: Native.desktops.map(d => ({ id: d.id, name: d.name, toplevels: { values: new Array(d.windows).fill(0) }, activate: () => Native.showDesktop(d.id) })) })
    property var focusedWorkspace: root.workspaces.values.filter(w => w.id === Native.desktop)[0] || null
    function monitorFor(screen) { return { activeWorkspace: root.focusedWorkspace } }
    function dispatch(request) {}
    readonly property Connections link: Connections {
        target: Native
        function onWindowEvent(name, data) { root.rawEvent({ name: name, data: data }) }
    }
}
