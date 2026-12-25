import QtQuick

// A small waveform: bars that rise and fall while `playing`, and settle to a
// flat row of dots when paused. Decorative (no audio data is analysed).
Item {
    id: root

    required property var settings

    property bool playing: false
    property color color: settings.idleColors.clockColor

    property int barCount: 7
    property real barWidth: 3
    property real barSpacing: 3
    property real maxHeight: 18
    property real restHeight: 3

    // Animate only while something can be seen and motion is allowed; the
    // low-resource mode keeps the bars still (they redraw every frame, R53).
    readonly property bool animating:
        playing && visible && settings.motion.global.motionEnabled
        && !settings.motion.global.lowResourceMode

    implicitWidth: barCount * barWidth + (barCount - 1) * barSpacing
    implicitHeight: maxHeight

    Row {
        anchors.centerIn: parent
        spacing: root.barSpacing

        Repeater {
            model: root.barCount

            delegate: Rectangle {
                id: bar

                required property int index

                // Taller in the middle, like a spectrum.
                readonly property real envelope:
                    1.0 - Math.abs(index - (root.barCount - 1) / 2)
                          / Math.max(1, root.barCount / 2) * 0.55

                // 0..1, driven by the animation below.
                property real level: 0

                width: root.barWidth
                radius: width / 2
                color: root.color

                anchors.verticalCenter: parent ? parent.verticalCenter : undefined

                height: root.playing
                    ? root.restHeight + (root.maxHeight - root.restHeight) * envelope * (0.25 + 0.75 * level)
                    : root.restHeight

                Behavior on height {
                    enabled: !root.animating && root.settings.motion.global.motionEnabled

                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                SequentialAnimation on level {
                    running: root.animating
                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 1
                        duration: 260 + (bar.index * 97) % 340
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        to: 0.05
                        duration: 300 + (bar.index * 131) % 320
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }
}
