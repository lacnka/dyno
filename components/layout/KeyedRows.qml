import QtQuick

// The model of a list whose rows hold something being edited (R70). A
// Repeater builds every row anew when its array or number changes, and a
// half-typed text, an open group or a slider being dragged is gone; with this
// model only the rows that come or go are built or removed.
//
// `keys` are texts, each once; a row gets its own as `key`.
ListModel {
    id: root

    property var keys: []

    onKeysChanged: root.sync()
    Component.onCompleted: root.sync()

    function indexOfKey(key, from) {
        for (let i = from; i < root.count; i++)
            if (root.get(i).key === key)
                return i

        return -1
    }

    function sync() {
        for (let i = root.count - 1; i >= 0; i--)
            if (root.keys.indexOf(root.get(i).key) < 0)
                root.remove(i)

        root.keys.forEach((key, i) => {
            const at = root.indexOfKey(key, i)

            if (at < 0)
                root.insert(i, { key: key })
            else if (at > i)
                root.move(at, i, 1)
        })
    }
}
