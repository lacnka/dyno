
import QtQuick

NumberAnimation {

    required property var motion

    property string channel: "global"
    property int durationOverride: -1
    property int easingOverride: -1

    duration: durationOverride >= 0 ? motion.global.durationFor(durationOverride) : motion.durationFor(channel)

    easing.type: easingOverride >= 0 ? easingOverride : motion.easingFor(channel)
    
    easing.overshoot:
    motion.overshootFor(channel)
}
