import QtQuick
import QtQuick.Effects

RectangularShadow {

    required property var shadowSettings

    property real cornerRadius: 0

    radius: cornerRadius

    blur: shadowSettings.blur

    spread: shadowSettings.spread

    color: shadowSettings.color

    offset: Qt.vector2d(shadowSettings.offsetX, shadowSettings.offsetY)

    visible: shadowSettings.enabled

    // Animated surfaces should not retain stale cache textures.
    cached: false
}