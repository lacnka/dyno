import QtQuick

QtObject {
    id: root
    property var item: null
    property int intersection: 0
    property int shape: 0
    property real x: 0
    property real y: 0
    property real width: 0
    property real height: 0
    default property list<QtObject> regions

    signal changed()

    // Asked while the pointer moves, so it is always where the item is now.
    function contains(px, py) {
        if (root.item) {
            const p = root.item.mapFromItem(null, px, py)
            if (p.x >= 0 && p.y >= 0 && p.x < root.item.width && p.y < root.item.height)
                return true
        } else if (root.width > 0 && px >= root.x && py >= root.y && px < root.x + root.width && py < root.y + root.height) {
            return true
        }
        for (let i = 0; i < root.regions.length; ++i)
            if (root.regions[i].contains(px, py))
                return true
        return false
    }
}
