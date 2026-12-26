import QtQuick
import QtQml.Models

// A list model over `values` that keeps the rows that stay, as Quickshell's does.
ListModel {
    id: root
    property var values: []
    property string objectProp: ""
    dynamicRoles: true

    onValuesChanged: root.sync()
    Component.onCompleted: root.sync()

    property var held: []

    function same(a, b) {
        return a === b || (objectProp !== "" && a && b && a[objectProp] === b[objectProp])
    }

    function sync() {
        const next = Array.from(values || [])
        for (let i = held.length - 1; i >= 0; --i) {
            if (!next.some(v => same(v, held[i]))) {
                held.splice(i, 1)
                remove(i)
            }
        }
        for (let i = 0; i < next.length; ++i) {
            let at = -1
            for (let j = i; j < held.length; ++j)
                if (same(held[j], next[i])) { at = j; break }
            if (at < 0) {
                held.splice(i, 0, next[i])
                insert(i, { modelData: next[i] })
            } else {
                if (at !== i) {
                    held.splice(i, 0, held.splice(at, 1)[0])
                    move(at, i, 1)
                }
                if (held[i] !== next[i]) {
                    held[i] = next[i]
                    setProperty(i, "modelData", next[i])
                }
            }
        }
    }
}
