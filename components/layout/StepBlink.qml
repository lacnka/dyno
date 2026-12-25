import QtQuick

import "../data/PowerRules.js" as PowerRules

// A slow blink for a small always-on indicator (the charging bolt or dot,
// the microphone and recording dots). `pulse` fades from 1 to
// PowerRules.BLINK_LOW and back, in steps PowerRules.BLINK_FRAME_MS apart
// rather than on every screen refresh: a slow fade looks the same, and the
// Island is redrawn about 10 times a second instead of 60 for as long as the
// indicator is shown. Bind `running` to when the blink should run; `pulse`
// is 1 whenever it does not.
Timer {
    id: root

    // Length of half a blink (dim, then bright again), in milliseconds.
    property int halfCycle: 1200

    property real pulse: 1.0
    property int step: 0

    interval: PowerRules.BLINK_FRAME_MS
    repeat: true

    onRunningChanged: {
        root.step = 0
        root.pulse = 1.0
    }

    onTriggered: {
        // One full blink is two halves; start again after it.
        const frames = Math.max(1, Math.round(2 * root.halfCycle / root.interval))
        root.step = (root.step + 1) % frames
        root.pulse = PowerRules.blinkPulse(root.step * root.interval, root.halfCycle)
    }
}
