import QtQuick
import "../animations/behaviors"

// A tinted icon that fades out and back in once when `icon` changes, so an
// on/off pair (Wi-Fi and Wi-Fi off) swaps softly instead of jumping. With
// motion turned off the swap is instant.
AdaptiveIcon {
    id: root

    property url icon: ""

    // True while a swap is running, so tests can see it rests afterwards.
    readonly property bool swapping: swap.running

    Component.onCompleted: source = icon

    onIconChanged: {
        if (String(source) === "")
            source = icon
        else if (String(source) !== String(icon))
            swap.restart()
    }

    SequentialAnimation {
        id: swap

        TimedMotionAnimation {
            motion: root.settings.motion
            target: root
            property: "opacity"
            to: 0
            durationOverride: 90
        }

        ScriptAction {
            script: root.source = root.icon
        }

        TimedMotionAnimation {
            motion: root.settings.motion
            target: root
            property: "opacity"
            to: 1
            durationOverride: 150
        }
    }
}
