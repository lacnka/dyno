import QtQuick
QtObject {
    enum Precision { Hours, Minutes, Seconds }
    property int precision: SystemClock.Minutes
    property date date: new Date(2026, 11, 18, 10, 30, 0)
    property int hours: 10
    property int minutes: 30
    property int seconds: 0
}
