pragma Singleton
import QtQuick
QtObject {
    enum Value { Unknown, Charging, Discharging, Empty, FullyCharged, PendingCharge, PendingDischarge }
    function toString(v) { return String(v) }
}
