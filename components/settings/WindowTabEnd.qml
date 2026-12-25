import QtQuick

// Under the rows of a tab of the Windows group: what became of the last
// change, and the way back to the person's own config.
Column {
    id: root

    // The page (WindowPage).
    required property var page
    // Not `label`: the search looks for things by that name.
    required property string words
    required property var keys
    // Animations (WindowAnimations.js) that stand on the tab too.
    property var leaves: []

    // Buttons and words between the cards, not a row in one.
    readonly property bool boxedByItself: true

    readonly property var values: root.page.values
    readonly property var changedLeaves: root.leaves.filter(leaf => root.values.animations !== undefined && root.values.animations[leaf] !== undefined)
    readonly property int changed: root.keys.filter(k => Object.prototype.hasOwnProperty.call(root.values, k)).length + root.changedLeaves.length

    function reset() {
        const manager = root.page.inputOptionsManager

        if (root.changedLeaves.length > 0) {
            const all = Object.assign({}, root.values.animations)
            root.changedLeaves.forEach(leaf => delete all[leaf])
            manager.setBlock("animations", all)
        }
        manager.resetOptions(root.keys)
    }

    width: parent ? parent.width : 400
    spacing: 14

    WindowStatusLine { page: root.page }

    SettingsButton {
        visible: root.page.hasOptions
        settings: root.page.settings
        label: root.words
        icon: "reset"
        danger: true
        enabled: root.changed > 0
        onClicked: root.reset()
    }
}
