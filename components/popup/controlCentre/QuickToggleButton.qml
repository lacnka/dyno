
import QtQuick
import "../../animations"
import "../../layout"

Item {
    id: root

    required property var settings

    required property string iconName
    // Drawn while the toggle is off, when the icon has an off variant.
    property string offIconName: ""
    required property string accessibleName

    // The words under it ("" = only the icon).
    property string label: ""

    property bool active: false
    property bool busy: false
    property int countdown: 0

    // Why the toggle cannot be used (a required program is missing); "" = usable.
    property string note: ""

    signal activated()
    signal contextRequested()

    implicitHeight: settings.controlCentreQuickToggleHeight

    implicitWidth: 64

    Accessible.name: root.accessibleName
    Accessible.description: root.note

    readonly property color currentSurfaceColor:
        active
        ? settings.islandColors.controlCentre.accent
        : pointerHover.hovered
            ? settings.islandColors.common.hover
            : settings.islandColors.controlCentre.elevated

    readonly property color currentIconColor:
        active
        ? settings.islandColors.common.textOnAccent
        : settings.islandColors.controlCentre.text

    readonly property int nameHeight: root.label !== "" ? settings.controlCentreQuickToggleNameHeight : 0

    Text {
        anchors.top: tile.bottom
        anchors.topMargin: 5
        width: parent.width
        height: root.nameHeight - 5

        visible: root.label !== ""

        textFormat: Text.PlainText
        text: root.label
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 8
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter

        color: root.settings.islandColors.controlCentre.secondaryText
        opacity: tile.opacity

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }

    // =================================
    // TILE SURFACE
    // =================================

    Rectangle {
        id: tile

        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.height - root.nameHeight - height) / 2

        width: Math.min(root.width, root.height - root.nameHeight)
        height : width

        radius: width / 2

        color: root.currentSurfaceColor

        antialiasing: true

        opacity: root.note !== "" ? 0.35 : root.busy ? 0.65 : 1

        // ---------------------------------
        // ICON ONLY
        // ---------------------------------

        SwapIcon {
            anchors.centerIn: parent

            settings: root.settings

            width: root.settings.controlCentreQuickToggleIconSize

            height: width

            icon:
                root.settings.controlCentreAssetIconSource(
                    root.active || root.offIconName === ""
                    ? root.iconName
                    : root.offIconName
                )

            tintColor: root.currentIconColor

            visible: root.countdown <= 0
        }

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            visible: root.countdown > 0

            text: String(root.countdown)

            color: root.currentIconColor

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.controlCentreQuickToggleIconSize

            font.weight: Font.Bold
        }

        // ---------------------------------
        // INTERACTION
        // ---------------------------------

        HoverHandler {
            id: pointerHover

            enabled: root.enabled && !root.busy

            blocking: false

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {

            enabled: root.enabled && !root.busy


            onTapped: root.activated()
        }

        TapHandler {

            enabled: root.enabled && !root.busy

            acceptedButtons: Qt.RightButton

            onTapped: root.contextRequested()
        }

        // ---------------------------------
        // COLOR MOTION
        // ---------------------------------

        ControlCentreColorBehavior on color { settings: root.settings }
    }
}
