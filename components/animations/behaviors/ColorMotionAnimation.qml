
import QtQuick

ColorAnimation {

    required property var motion

    property string channel: "color"
    property int durationOverride: -1

    duration: durationOverride >= 0 ? motion.global.durationFor(durationOverride) : motion.durationFor(channel)

    easing.type: motion.easingFor(channel)
}
