import QtQuick
import ".."
import "../../layout"

Item {
    id: root

    required property var settings
    required property var controller

    // =================================
    // LIST CONFIGURATION
    // =================================

    readonly property int entryCount: root.controller.entries.length

    readonly property int rowHeight: root.settings.controlCentreDeviceRowHeight

    readonly property int rowSpacing: root.settings.controlCentreDeviceRowSpacing

    readonly property int visibleRowCount: Math.max(1, root.settings.controlCentreDeviceVisibleCount)

    readonly property real emptyStateHeight: root.settings.controlCentreDeviceEmptyStateHeight

    // =================================
    // CONTENT GEOMETRY
    // =================================

    readonly property real rowsContentHeight:
        root.entryCount * root.rowHeight
        + Math.max(0, root.entryCount - 1) * root.rowSpacing

    readonly property real maximumViewportHeight:
        root.visibleRowCount * root.rowHeight
        + Math.max(0, root.visibleRowCount - 1) * root.rowSpacing

    readonly property real contentExtent: root.entryCount > 0 ? root.rowsContentHeight : root.emptyStateHeight

    implicitHeight: Math.min(root.contentExtent, root.maximumViewportHeight)

    height: implicitHeight

    // =================================
    // SCROLL VIEW
    // =================================

    Flickable {
        id: listViewport

        layer.enabled: listViewportEdgeMask.active
        layer.effect: listViewportEdgeMask.effect

        anchors.fill: parent

        clip: true

        contentWidth: width

        contentHeight: root.entryCount > 0 ? listColumn.implicitHeight : root.emptyStateHeight

        boundsBehavior: Flickable.StopAtBounds

        flickableDirection: Flickable.VerticalFlick

        Column {
            id: listColumn

            width: listViewport.width

            spacing: root.rowSpacing

            Repeater {
                // Rows stay while the signal of a network changes (R75: all of
                // them were built anew, and the list jumped to its start).
                model: KeyedRows { keys: root.controller.entries.map(entry => entry.key) }

                delegate: ConnectivityDeviceRow {
                    width: listColumn.width
                    controller: root.controller
                }
            }
        }
    }

    // =================================
    // EMPTY STATE
    // =================================

    Text {
        textFormat: Text.PlainText
        anchors.fill: parent

        visible: root.entryCount === 0

        text: root.controller.isWifi ? "No networks found. Try scanning." : "No Bluetooth devices found."

        color: root.settings.islandColors.controlCentre.secondaryText

        font.family: root.settings.fontFamily

        font.pixelSize: 11

        horizontalAlignment: Text.AlignHCenter

        verticalAlignment: Text.AlignVCenter
    }

    // =================================
    // EDGE FADE
    // =================================

    // Alpha mask (R57): dissolves into any background, unlike the old
    // painted strips of one surface colour.
    ScrollEdgeMask {
        id: listViewportEdgeMask

        view: listViewport
        fadeSize: root.settings.controlCentreDeviceEdgeFadeSize
        strength: root.settings.controlCentreDeviceEdgeFadeStrength
    }
}
