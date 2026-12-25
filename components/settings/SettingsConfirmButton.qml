import QtQuick

// A button for something that cannot be taken back (R75). The first click only
// asks; "Keep" stands where the button was, so a double click changes nothing.
Row {
    id: root

    required property var settings
    required property string label
    // The words of the button that does it.
    required property string sure
    property string icon: ""

    property bool asking: false

    // A line of buttons: it stands between the cards.
    readonly property bool boxedByItself: true

    signal confirmed()

    spacing: 8

    onVisibleChanged: root.asking = false
    onEnabledChanged: root.asking = false

    SettingsButton {
        settings: root.settings
        label: root.asking ? "Keep" : root.label
        icon: root.asking ? "" : root.icon
        danger: !root.asking
        onClicked: root.asking = !root.asking
    }

    SettingsButton {
        visible: root.asking
        settings: root.settings
        label: root.sure
        danger: true
        onClicked: {
            root.asking = false
            root.confirmed()
        }
    }
}
