import QtQuick

QtObject {
    id: root
    enum Precision { Hours, Minutes, Seconds }

    property bool enabled: true
    property int precision: SystemClock.Seconds
    property date date: new Date()
    readonly property int hours: date.getHours()
    readonly property int minutes: date.getMinutes()
    readonly property int seconds: date.getSeconds()

    function tick() {
        const now = new Date()
        root.date = now
        const second = 1000 - now.getMilliseconds()
        // Never more than 5 seconds late after sleep or a changed clock.
        timer.interval = root.precision === SystemClock.Seconds ? second + 5 : Math.min(5000, second + (59 - now.getSeconds()) * 1000 + 5)
        timer.restart()
    }

    readonly property Timer timer: Timer { onTriggered: root.tick() }
    onEnabledChanged: enabled ? tick() : timer.stop()
    onPrecisionChanged: tick()
    Component.onCompleted: if (enabled) tick()
}
