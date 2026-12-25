import QtQuick
import "../data/WindowOptions.js" as WindowOptions

// The sections of WindowOptions.js that stand on one tab of Settings >
// Windows (R70): a heading, its rows, and the rarely needed rows folded away
// under "Advanced". A section that counts for another layout than the one in
// use is folded away as a whole.
//
// The rows are built when the tab is first shown.
Column {
    id: root

    required property var settings
    required property var manager
    required property string tab

    // Leave a section out (its id), for a tab that places it itself.
    property var without: []

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    property bool built: false

    function build() {
        if (root.visible)
            root.built = true
    }

    onVisibleChanged: root.build()
    Component.onCompleted: root.build()

    width: parent ? parent.width : 400
    spacing: 14

    Repeater {
        model: root.built && root.manager ? WindowOptions.sectionsOf(root.tab).filter(s => root.without.indexOf(s.id) < 0) : []

        Column {
            id: section

            required property var modelData

            readonly property bool holdsSettingsRows: true
            readonly property bool counts: WindowOptions.met(modelData.needs, root.manager.effective)
            readonly property var plainRows: counts ? WindowOptions.rowsOf(modelData.id, false) : []
            readonly property var foldedRows: counts ? WindowOptions.rowsOf(modelData.id, true) : WindowOptions.allRowsOf(modelData.id)
            readonly property int changedFolded: foldedRows.filter(o => Object.prototype.hasOwnProperty.call(root.manager.values, o.key)).length

            width: root.width
            spacing: 14

            SettingsSection {
                settings: root.settings
                heading: section.modelData.heading
                icon: section.modelData.icon
                description: section.modelData.note || ""
            }

            Column {
                visible: section.plainRows.length > 0
                width: parent.width

                Repeater {
                    model: section.plainRows

                    WindowOptionRow {
                        required property var modelData

                        settings: root.settings
                        manager: root.manager
                        option: modelData
                    }
                }
            }

            SettingsExpander {
                visible: section.foldedRows.length > 0
                settings: root.settings
                title: section.counts ? "Advanced" : "Not used by your layout"
                icon: section.modelData.icon
                description: section.foldedRows.length + (section.foldedRows.length === 1 ? " more setting" : section.counts ? " more settings" : " settings")
                    + (section.changedFolded > 0 ? ", " + section.changedFolded + " changed here" : "")

                Repeater {
                    model: section.foldedRows

                    WindowOptionRow {
                        required property var modelData

                        settings: root.settings
                        manager: root.manager
                        option: modelData
                    }
                }
            }
        }
    }
}
