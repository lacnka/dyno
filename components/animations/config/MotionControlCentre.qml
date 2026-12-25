
import QtQuick

QtObject {
    property bool enabled: true

    // Content reveal.
    property int revealDuration: 220
    property int fadeDuration: 160

    // Interaction colors.
    property int colorDuration: 160

    // Continuous connectivity scan indicator.
    property int scanRotationDuration: 900

    // Geometry.
    property real revealScale: 0.98
    property real revealOffsetY: 7

}
