import QtQuick

// The surface of a pill, a menu or a box of the shell: its shape, its shadow
// and its outline, solid or as a pane of liquid glass.
SmoothRectangle {
    id: root

    required property var settings

    // Its colour without glass.
    required property color solid

    // What it is, for GlassSettings: "pill" or "menu".
    property string place: "menu"

    readonly property bool isGlass: root.settings.glass.isGlass(root.place)

    color: root.isGlass ? root.settings.glass.pane(root.settings.glass.opacityOf(root.place)) : root.solid
    glass: root.settings.glass.lightOf(root.place)
    pane: root.settings.glass.rim
    shade: root.settings.shadowSettings
    smoothness: root.settings.cornerSmoothness

    border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

    // A pane casts its shadow itself: one under it would make it dark.
    GlobalShadow {
        anchors.fill: parent
        z: -1

        visible: root.settings.shadowSettings.enabled && !root.isGlass
        shadowSettings: root.settings.shadowSettings
        cornerRadius: root.roundRadius
    }
}
