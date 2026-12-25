import QtQuick
import "../data/WindowOptions.js" as WindowOptions

// A group of rows from a table (WindowRules.js, WindowPlaces.js) that folds
// out inside a rule or a place of Settings > Windows (R70): the plain rows,
// then "Advanced" with the rest. The rows are built when it is first opened.
SettingsExpander {
    id: root

    // InputOptionsManager.
    required property var manager
    required property var plainRows
    required property var foldedRows
    // What was chosen, as { key: value }, and what every row shows.
    required property var chosenValues
    required property var shownValues

    // (option) -> whether the row does something now.
    property var usable: option => true
    // What it says about itself, after how much is chosen.
    property string hint: ""
    // What the button that takes a choice back says.
    property string undoWords: "Not in this rule"

    signal edited(string key, var next)

    function chosenIn(rows) {
        return rows.filter(o => Object.prototype.hasOwnProperty.call(root.chosenValues, o.key)).length
    }

    readonly property int chosen: root.chosenIn(root.plainRows) + root.chosenIn(root.foldedRows)

    description: (root.chosen > 0 ? root.chosen + " chosen. " : "") + root.hint

    component Rows: Column {
        id: rows

        required property var table

        width: parent ? parent.width : 400

        Repeater {
            model: rows.table

            OptionRow {
                id: row

                required property var modelData

                readonly property string missing: WindowOptions.missing(modelData, root.manager.hyprInfo)

                settings: root.settings
                option: modelData
                now: root.shownValues[modelData.key]
                changed: Object.prototype.hasOwnProperty.call(root.chosenValues, modelData.key)
                usable: row.missing === "" && root.usable(modelData)
                note: row.missing !== "" ? row.missing : modelData.help || ""
                undoWords: root.undoWords
                info: root.manager.hyprInfo
                context: root.manager.colourContext
                onEdited: next => root.edited(modelData.key, next)
                onUndone: root.edited(modelData.key, undefined)
            }
        }
    }

    Loader {
        id: body

        width: parent.width
        active: root.expanded || body.item !== null

        sourceComponent: NestedRows {
            width: body.width
            settings: root.settings
            spacing: 4

            Rows {
                table: root.plainRows
            }

            SettingsExpander {
                id: more

                readonly property int chosen: root.chosenIn(root.foldedRows)

                visible: root.foldedRows.length > 0
                settings: root.settings
                title: "Advanced"
                icon: root.icon
                description: root.foldedRows.length + (root.foldedRows.length === 1 ? " more setting" : " more settings") + (more.chosen > 0 ? ", " + more.chosen + " chosen" : "")

                Loader {
                    id: moreBody

                    width: parent.width
                    active: more.expanded || moreBody.item !== null
                    sourceComponent: Rows {
                        width: moreBody.width
                        table: root.foldedRows
                    }
                }
            }
        }
    }
}
