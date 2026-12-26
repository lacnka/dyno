pragma Singleton
import QtQuick
QtObject {
    enum Value { Unknown, None, Portal, Limited, Full }
    function toString(v) { return String(v) }
}
