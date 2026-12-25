import QtQuick

// The clipped area one island popup lives in. The island's surface grows
// and shrinks around it, and this area follows the surface.
//
// On close the content fades out and lifts a little, fast, at the start
// of the close. Without that the shrinking surface edge cut through the
// cards while they were still fully visible.
Item {
    id: root

    // The Island, its surface, and the popup that lives here.
    required property var island
    required property var surfaceItem
    required property IslandPopup popup

    readonly property var motion: island.settings.motion.global

    // Below 1 the popup is drawn smaller, for a screen that is too low for it
    // (Island.popupFit). It is laid out in `innerWidth` and then scaled.
    readonly property real fit: popup.fit
    readonly property real innerWidth: width / fit

    // From the edge of the popup, as it is laid out, to the surface's.
    readonly property real sideInset: popup.horizontalInset / fit

    // The popup takes no clicks until there is room for all of it.
    property bool waitsForRoom: false

    // There is room for all of a popup of this height.
    function holds(popupHeight) {
        return height >= popupHeight * fit - 1
    }

    // Below the module row, centred on the surface, which grows around it.
    x: surfaceItem.x + (surfaceItem.width - width) / 2
    y: island.settings.moduleHeight + popup.gap
    width: popup.viewportWidth
    height: Math.max(0, surfaceItem.height - y - popup.outerInset)

    visible: island.moduleOpen && (popup.open || popup.closing)
    enabled: popup.open && (!waitsForRoom || holds(popup.contentHeight))

    // What the popup makes the corners of its cards from. Popups stay loaded, so
    // a closed one must not work them out again at every step of the Island's
    // morph: it hears of the corners when it is shown.
    readonly property real surfaceRadius: visible ? surfaceItem.radius / fit : 0

    default property alias content: body.data

    readonly property bool fading: popup.closing

    // For tests: how far the content has faded, and how tall it is.
    readonly property real contentOpacity: body.opacity
    readonly property real contentHeight: body.childrenRect.height

    // A dialog's SurfaceScrim turns this on so its dim reaches the island's
    // edges (R57); nothing moves while a dialog is up.
    property bool dialogShown: false

    clip: !dialogShown

    Item {
        id: body

        width: root.innerWidth
        height: root.height / root.fit

        scale: root.fit
        transformOrigin: Item.TopLeft

        // The Control Centre grows and shrinks while it is open.
        Behavior on scale {
            enabled: root.visible && root.motion.motionEnabled

            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        opacity: root.fading ? 0 : 1

        Behavior on opacity {
            enabled: root.motion.motionEnabled

            NumberAnimation {
                duration: 90
                easing.type: Easing.OutCubic
            }
        }

        transform: Translate {
            y: root.fading && root.motion.motionEnabled ? -8 : 0

            Behavior on y {
                enabled: root.motion.motionEnabled

                NumberAnimation {
                    duration: 90
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
