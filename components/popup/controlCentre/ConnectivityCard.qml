
import QtQuick
import "../../layout"
import "../../theme"

Item {
    id: root

    // =================================
    // REQUIRED SETTINGS
    // =================================

    required property var settings

    property real sharedSurfaceRadius: settings.controlCentreRadius

    // =================================
    // CARD DATA
    // =================================

    property string title: ""
    property string statusText: ""

    property url iconSource: ""
    // Drawn while the radio is off.
    property url offIconSource: ""

    property bool available: false
    property bool radioEnabled: false
    property bool connected: false
    property bool selected: false

    signal activated()

    // =================================
    // GEOMETRY
    // =================================

    implicitWidth: Math.max(
        0,
        (settings.controlCentreWidth - settings.controlCentrePadding * 2 - settings.controlCentreCardSpacing) / 2
    )
    implicitHeight: settings.controlCentreConnectivityHeight

    // Radius derived from the existing
    // Control Centre geometry tokens.
    readonly property real cardRadius:
        settings.popupContentRadius(root.sharedSurfaceRadius, settings.controlCentrePadding, 0, width, height)

    // =================================
    // VISUAL STATES
    // =================================

    readonly property color currentCardColor:
        pointerTap.pressed
        ? settings.islandColors.common.pressed
        : pointerHover.hovered
            ? settings.islandColors.controlCentre.card
            : settings.islandColors.controlCentre.elevated

    readonly property color currentStatusColor:
        connected
        ? settings.islandColors.common.success
        : radioEnabled
            ? settings.islandColors.controlCentre.accent
            : settings.islandColors.common.outline

    // =================================
    // CARD SURFACE
    // =================================

    SmoothRectangle {

        anchors.fill: parent

        radius: root.cardRadius
        smoothness: root.settings.cornerSmoothness

        color: root.currentCardColor

        antialiasing: true

        border.width: root.selected ? 1 : root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

        border.color:
            root.selected
            ? root.settings.islandColors.controlCentre.accent
            : root.settings.islandColors.controlCentre.outline

        // =================================
        // CARD CONTENT
        // =================================

        // Icon badge, name and one status line, centred in the card: the
        // badge is filled while the radio is on (R55).
        Row {

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.settings.controlCentrePadding
            anchors.rightMargin: root.settings.controlCentrePadding
            anchors.verticalCenter: parent.verticalCenter

            spacing: 10

            Rectangle {
                id: badge

                width: 36
                height: 36
                radius: 18
                anchors.verticalCenter: parent.verticalCenter

                color: root.radioEnabled && root.available
                    ? root.settings.islandColors.controlCentre.accent
                    : root.settings.islandColors.common.hover

                Behavior on color { ColorAnimation { duration: 150 } }

                SwapIcon {

                    settings: root.settings
                    anchors.centerIn: parent
                    width: 20
                    height: 20

                    icon: root.radioEnabled || String(root.offIconSource) === "" ? root.iconSource : root.offIconSource

                    tintColor: root.radioEnabled && root.available
                        ? root.settings.islandColors.common.textOnAccent
                        : root.settings.islandColors.controlCentre.secondaryText

                }
            }

            Column {
                width: Math.max(0, parent.width - badge.width - parent.spacing)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    text: root.title
                    color: root.settings.islandColors.controlCentre.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.controlCentreMediaTitleFontSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Row {
                    width: parent.width
                    spacing: 5

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.connected
                        color: root.currentStatusColor
                    }

                    Text {
                        textFormat: Text.PlainText
                        width: Math.max(0, parent.width - (root.connected ? 11 : 0))

                        text: {
                            if (!root.available)
                                return "Unavailable"
                            if (!root.radioEnabled)
                                return "Off"
                            if (root.connected)
                                return root.statusText.length > 0 ? root.statusText : "Connected"
                            return "Not connected"
                        }

                        color: root.settings.islandColors.controlCentre.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }
        }

        TapHandler {
            id: pointerTap


            onTapped: root.activated()
        }
    
    }
    
    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        id: pointerHover

        cursorShape: Qt.PointingHandCursor
    }
}
