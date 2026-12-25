import QtQuick
import "../../animations"
import "../../animations/containers"
import ".."
import "../../theme"

// A box over the Control Centre, with the popup dimmed behind it: a title, the
// dialog's own content, a line for an error, and buttons at the right. The box
// is as high as what is in it.
//
// The owner keeps the state: `open`, then `closing` until closeAnimationFinished.
FocusScope {
    id: root

    required property var settings
    required property real sharedSurfaceRadius

    required property bool open
    required property bool closing

    property string title: ""
    property string errorText: ""
    property int maximumWidth: 320

    // A click beside the box asks to close it. Off while something runs, and
    // where typed text would be lost.
    property bool closesOnOutsideClick: true

    default property alias content: contentColumn.data
    property alias buttons: buttonRow.data
    readonly property alias card: card

    signal outsideClicked()
    signal closeAnimationFinished()

    visible: root.open || root.closing

    SurfaceScrim {
        color: root.settings.popupColors.common.scrim

        opacity: root.open ? root.settings.controlCentreDialogBackdropOpacity : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                id: backdropFade

                settings: root.settings
                channel: "dialog-fade"
            }
        }

        TapHandler {
            enabled: root.open && root.closesOnOutsideClick

            onTapped: eventPoint => {
                // Inside the box, beside its buttons, is not outside (R75).
                if (!card.contains(card.mapFromItem(null, eventPoint.scenePosition)))
                    root.outsideClicked()
            }
        }
    }

    MotionReveal {
        anchors.fill: parent

        settings: root.settings
        active: root.open
        profile: "dialog"

        externalTransitionRunning: backdropFade.running

        onTransitionFinished: function(isActive) {
            if (!isActive && root.closing)
                root.closeAnimationFinished()
        }

        SmoothRectangle {
            id: card

            readonly property int inset: root.settings.controlCentreDialogContentInset

            anchors.centerIn: parent

            width: Math.min(root.maximumWidth, Math.max(0, parent.width - root.settings.controlCentreDialogInset * 2))
            height: box.implicitHeight + inset * 2

            radius: root.settings.popupContentRadius(root.sharedSurfaceRadius, inset, 0, width, height)
            smoothness: root.settings.cornerSmoothness

            color: root.settings.popupColors.controlCentre.elevated

            border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
            border.color: root.settings.popupColors.controlCentre.outline

            Column {
                id: box

                x: card.inset
                y: card.inset
                width: parent.width - card.inset * 2

                spacing: root.settings.controlCentreDialogSpacing

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text: root.title
                    color: root.settings.popupColors.controlCentre.text

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.controlCentreDialogTitleFontSize
                    font.weight: Font.Medium

                    elide: Text.ElideRight
                }

                Column {
                    id: contentColumn

                    width: parent.width
                    spacing: parent.spacing
                }

                DialogText {
                    settings: root.settings
                    visible: root.errorText !== ""
                    text: root.errorText
                    color: root.settings.popupColors.common.error
                }

                Item {
                    width: parent.width
                    height: root.settings.controlCentreDialogButtonHeight

                    Row {
                        id: buttonRow

                        anchors.right: parent.right
                        height: parent.height
                        spacing: root.settings.controlCentreDialogSpacing
                    }
                }
            }
        }
    }
}
