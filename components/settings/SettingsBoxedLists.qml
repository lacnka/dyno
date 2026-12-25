import QtQuick
import "../data/BoxedList.js" as BoxedList

// Rounded cards behind the rows of a Settings page, with thin lines between
// the rows, as in GNOME Settings. It reads the page's own layout (headings,
// settings, groups of devices) and draws behind it, so the pages need no
// change. The cards reach `padding` past the page on the left and right,
// which gives the rows their inner margin.
Item {
    id: root

    required property var settings

    // The page (a Column of headings and settings).
    property Item page: null

    property real padding: 14
    property real radius: 14

    // Re-read when the page lays itself out again (a row opens, hides...).
    property int revision: 0

    readonly property var shape: {
        root.revision
        return BoxedList.layout(root.entries())
    }

    function kindOf(item) {
        if (item.heading !== undefined)
            return "section"

        const name = String(item)

        // An empty spacer only makes room; it gets no card.
        if (name.indexOf("QQuickItem") === 0 && item.title === undefined
                && item.children.every(c => !c.visible || c.width <= 0 || c.height <= 0))
            return "plain"

        // A notice that draws its own box (a problem banner).
        if (item.boxedByItself === true)
            return "plain"

        // A page shown inside another (Keyboard shows the Shortcuts page)
        // that boxes its own rows gets no card around all of it.
        if (item.item && item.item.drawsOwnRows === true)
            return "plain"

        // Notes and lines of buttons sit between cards.
        if (item.title === undefined && (name.indexOf("QQuickText") === 0 || item.clicked !== undefined
                || name.indexOf("QQuickRow") === 0 || name.indexOf("QQuickFlow") === 0))
            return "plain"

        // A column of settings (devices, networks) is one group; a column
        // of anything else (a caption over a row of buttons) stays plain.
        if (name.indexOf("QQuickColumn") === 0 && item.title === undefined) {
            const shown = item.children.filter(c => c.visible && c.height > 0)
            return shown.length > 0 && shown.every(c => root.kindOf(c) === "row") ? "group" : "plain"
        }

        return "row"
    }

    function entries() {
        if (!root.page)
            return []

        const found = []
        root.collect(root.page, 0, found)
        return found
    }

    // The rows of `container`, at `offset` from the page's top. The rows of a
    // tab's pane, and of anything that says it `holdsSettingsRows`, count as
    // the page's own.
    function collect(container, offset, found) {
        for (const child of container.children) {
            if (!child.visible || child.height <= 0 || String(child).indexOf("QQuickRepeater") === 0)
                continue

            if (child.isSettingsTabPane === true || child.holdsSettingsRows === true) {
                root.collect(child, offset + child.y, found)
                continue
            }

            // The same for a list that a Loader made.
            if (child.item && child.item.holdsSettingsRows === true) {
                root.collect(child.item, offset + child.y + child.item.y, found)
                continue
            }

            const kind = root.kindOf(child)
            const entry = { kind: kind, y: offset + child.y, height: child.height, rows: [] }

            if (kind === "group") {
                for (const row of child.children) {
                    if (row.visible && row.height > 0)
                        entry.rows.push({ y: offset + child.y + row.y, height: row.height })
                }
            }

            found.push(entry)
        }
    }

    // Layout changes arrive in bursts; one re-read per frame is enough.
    function touch() {
        relayout.restart()
    }

    Timer {
        id: relayout
        interval: 0
        onTriggered: root.revision++
    }

    Connections {
        target: root.page
        ignoreUnknownSignals: true
        function onHeightChanged() { root.touch() }
        function onChildrenChanged() { root.touch() }
        function onCurrentTabChanged() { root.touch() }
    }

    onPageChanged: root.touch()

    Repeater {
        model: root.shape.cards

        Rectangle {
            required property var modelData

            x: -root.padding
            y: modelData.y - 4
            width: root.width + root.padding * 2
            height: modelData.height + 8

            radius: root.radius
            color: root.settings.popupColors.common.surfaceContainer

            border.width: root.settings.surfaceOutlineEnabled ? 1 : 0
            border.color: root.settings.popupColors.common.outlineVariant
        }
    }

    Repeater {
        model: root.shape.lines

        Rectangle {
            required property var modelData

            x: 0
            y: modelData
            width: root.width
            height: 1

            color: root.settings.popupColors.common.surfaceContainerHigh
        }
    }
}
