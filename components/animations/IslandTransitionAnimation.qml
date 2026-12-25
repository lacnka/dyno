
import QtQuick
import "behaviors"

TimedMotionAnimation {
    required property var settings

    motion: settings.motion

    channel: "global"
}
