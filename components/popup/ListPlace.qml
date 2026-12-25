import QtQuick

// Gives a list its items and keeps the place in it. A ListView goes back to the
// top when its array is replaced, so removing one line far down lost the place
// (R75).
QtObject {
    id: root

    required property var view
    required property var items
    // What the list is about, such as a day: another one starts at the top.
    property string subject: ""

    onItemsChanged: root.apply()
    onSubjectChanged: root.view.positionViewAtBeginning()
    Component.onCompleted: root.apply()

    function apply() {
        const view = root.view
        const offset = view.contentY - view.originY

        view.model = root.items

        if (offset > 0) {
            view.forceLayout()
            view.contentY = view.originY + offset
            view.returnToBounds()
        }
    }
}
