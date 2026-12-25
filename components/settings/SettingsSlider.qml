import QtQuick

Item {
    id: root

    required property var settings
    required property string title
    required property real value
    required property real minimum
    required property real maximum

    property string description: ""

    // Optional Settings icon name, shown in a tile before the title.
    property string icon: ""
    property string unit: ""
    property real stepSize: 1
    // As many as the steps have.
    property int decimals: root.stepSize >= 1 || root.stepSize <= 0 ? 0
        : Math.min(3, (String(Number(root.stepSize.toFixed(3))).split(".")[1] || "").length)

    signal valueEdited(real nextValue)

    width: parent ? parent.width : 360
    // The same 8 px of air above and below the content as every other row:
    // the title's line box starts 2 px above its letters and the track's
    // knob ends 5 px above the track's bottom, hence 6 and 3.
    readonly property real topInset: 6
    readonly property real bottomInset: 3

    // The air above the content as drawn: the title's line box, whose height
    // depends on the font, or the icon tile if that is higher. A row that puts
    // something under the slider gives it the same air below.
    readonly property real topAir:
        Math.min(controls.y + titleLine.y + titleText.y,
                 iconTile.visible ? iconTile.y : Infinity)

    implicitHeight: Math.max(controls.implicitHeight + topInset + bottomInset,
                             iconTile.visible ? iconTile.height + 16 : 0)
    height: implicitHeight

    // Dimmed while the setting has no effect (the page turns it off).
    opacity: enabled ? 1 : 0.45

    readonly property real progress:
        maximum > minimum
        ? Math.max(0, Math.min(1, (value - minimum) / (maximum - minimum)))
        : 0

    function updateFromPosition(position) {

        if (maximum <= minimum)
            return

        const ratio = Math.max(0, Math.min(1, position / sliderTrack.width))

        const rawValue = minimum + (maximum - minimum) * ratio

        const steps = Math.round((rawValue - minimum) / Math.max(stepSize, 0.0001))

        const nextValue = Math.max(minimum, Math.min(maximum, minimum + steps * stepSize))

        root.valueEdited(Number(nextValue.toFixed(3)))
    }

    // One step with the keyboard, counted from where the value is.
    function step(by) {
        const next = Math.max(root.minimum, Math.min(root.maximum, root.value + by * root.stepSize))

        if (next !== root.value)
            root.valueEdited(Number(next.toFixed(3)))
    }

    SettingsRowIcon {
        id: iconTile

        settings: root.settings
        icon: root.icon

        anchors.verticalCenter: parent.verticalCenter
    }

    Column {
        id: controls

        x: iconTile.visible ? iconTile.width + 12 : 0
        y: root.topInset + Math.max(0, (root.height - root.topInset - root.bottomInset - implicitHeight) / 2)
        width: parent.width - x
        spacing: 4

        Item {
            id: titleLine

            width: parent.width
            height: 20

            Text {
                id: titleText

                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.right: valueText.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                text: root.title
                elide: Text.ElideRight

                color: root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: Font.Medium
            }

            Text {
                id: valueText

                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                text: Number(root.value).toFixed(root.decimals) + root.unit

                color: root.settings.popupColors.common.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: root.settings.normalFontWeight
            }
        }

        SettingsHint {
            settings: root.settings
            size: 10
            // A Column skips a hidden child, so no height is set here. (Reading
            // `visible` for the height made a binding loop whenever the whole
            // slider was hidden and shown again.)
            visible: root.description.length > 0
            text: root.description
        }

        Item {
            id: sliderTrack

            width: parent.width
            height: 24

            Rectangle {
                x: 0
                y: 10

                width: parent.width
                height: 4

                radius: 2

                color: root.settings.popupColors.common.surfaceContainerHigh
            }

            Rectangle {
                x: 0
                y: 10

                width: parent.width * root.progress
                height: 4

                radius: 2

                color: root.settings.popupColors.common.accent
            }

            Rectangle {
                width: 14
                height: 14
                radius: 7

                x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))

                y: 5

                color: root.settings.popupColors.common.accent

                KeyFocus {
                    settings: root.settings
                    role: Accessible.Slider
                    rising: true
                    words: root.title
                    onStepped: by => root.step(by)
                }
            }

            MouseArea {
                anchors.fill: parent

                cursorShape: Qt.PointingHandCursor

                // A sideways drag belongs to the slider, not to the page
                // scrolling underneath it.
                preventStealing: true

                onPressed: mouse =>
                    root.updateFromPosition(mouse.x)

                onPositionChanged: mouse => {
                    if (pressed)
                        root.updateFromPosition(mouse.x)
                }
            }
        }
    }
}