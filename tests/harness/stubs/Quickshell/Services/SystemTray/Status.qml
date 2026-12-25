pragma Singleton
import QtQuick
QtObject {
    enum Value { Passive, Active, NeedsAttention }
    function toString(v) { return String(v) }
}
