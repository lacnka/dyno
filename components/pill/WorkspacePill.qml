import QtQuick

// The workspaces as their own small pill, left of the resting island: the
// focused one as its number in a capsule, the others as dots. A click
// switches workspace. Shown with two or more workspaces; it fades out while
// the pill module is open (the module has no workspace list of its own).
SidePill {
    id: root

    // WorkspaceManager.items / shown.
    property var items: []
    property bool shown: false

    signal workspaceRequested(int workspaceId)

    readonly property alias indicator: indicator

    wanted: root.shown && root.items.length >= 2

    // The indicator carries its own concentric end air (R59).
    width: indicator.implicitWidth

    WorkspaceIndicator {
        id: indicator

        anchors.verticalCenter: parent.verticalCenter

        settings: root.settings
        items: root.items
        shown: root.wanted
        rowHeight: root.height

        onWorkspaceRequested: workspaceId => root.workspaceRequested(workspaceId)
    }
}
