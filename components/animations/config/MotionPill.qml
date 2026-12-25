import QtQuick

QtObject {
    property int hoverDuration: 110
    property int colorDuration: 100
    property int pressedDuration: 90

    // Visible but controlled magnification.
    property real hoverScale: 1.12

    // Keep the existing pressed response.
    property real pressedScale: 0.985

    // Content reveal.
    property real revealStartScale: 0.965
    property real revealDistance: 3

    // The module content stays hidden until the surface morph has covered this
    // share of its way, then fades in and is complete when the morph reaches
    // its target. 0 would fade in from the first frame.
    property real revealStartProgress: 0.35

    // Global performance policy.
    property bool lowResourceMode: false

    readonly property real resolvedHoverScale: lowResourceMode ? 1.0 : hoverScale

    readonly property real resolvedPressedScale: lowResourceMode ? 1.0 : pressedScale

    readonly property real resolvedRevealStartScale: lowResourceMode ? 1.0 : revealStartScale

    readonly property real resolvedRevealDistance: lowResourceMode ? 0 : revealDistance

}