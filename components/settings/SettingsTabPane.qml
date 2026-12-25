import QtQuick

// The settings of one tab of a Settings page. A page with tabs declares
//
//     readonly property var tabs: [{ id: "output", label: "Output" }, ...]
//     property string currentTab: "output"
//
// and puts each tab's rows in a SettingsTabPane { tab: "output" }. Rows above
// the first pane (a main switch, a problem banner) show on every tab. The
// window draws the tab bar; the cards behind the rows read the pane's rows as
// if they were the page's own, so padding and alignment stay the same.
Column {
    id: root

    property string tab: ""
    readonly property bool isSettingsTabPane: true

    width: parent ? parent.width : 400
    spacing: parent && parent.spacing !== undefined ? parent.spacing : 18

    visible: parent !== null && parent.currentTab === root.tab
}
