import QtQuick

// One popup of the Island: which module opens it, how large it is, and what
// follows from that for the surface around it. Island.qml has one of these per
// popup and everything else asks them; IslandPopupLayer draws them.
QtObject {
    id: root

    required property var island
    readonly property var settings: island.settings

    // What shell.qml and `qs ipc` call it (data/IpcRoutes.js), and the button
    // of the module row that is lit while it is there ("" = none).
    required property string moduleId
    property string barModuleId: moduleId

    // The popup itself: its width (0 = as wide as the module row), its height,
    // the gap below the module row, the margin to the other three edges of the
    // surface and the corners (0 = those of a pill).
    required property real contentWidth
    required property real contentHeight
    required property real gap
    required property real outerInset
    required property real cornerRadius

    // The most room it can ever need: the window keeps that free up front, so
    // that opening a popup never resizes the window.
    property real greatestHeight: contentHeight

    // Closing: just closed, and the surface is still shrinking.
    readonly property bool open: island.openPopup === root
    readonly property bool closing: island.closingPopup === root

    // Below 1 on a screen that is too low for all of it.
    readonly property real fit: island.popupFit(contentHeight, gap, outerInset)

    // Never narrower than the module row above it.
    readonly property real viewportWidth: Math.max(contentWidth, island.moduleRowWidth)

    // From the popup to the side of the surface as it is drawn now.
    readonly property real horizontalInset: Math.max(0, (island.surfaceWidth - viewportWidth) / 2)

    readonly property real surfaceHeight: settings.moduleHeight + gap + contentHeight * fit + outerInset

    readonly property real reservedWidth: viewportWidth + outerInset * 2
    readonly property real reservedHeight:
        settings.moduleHeight + gap + greatestHeight * island.popupFit(greatestHeight, gap, outerInset) + outerInset
}
