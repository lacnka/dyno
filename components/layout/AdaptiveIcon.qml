
import QtQuick
import QtQuick.Effects

Item {
    id: root

    required property var settings

    property url source: ""

    property color tintColor: settings.textOnSurfaceColor

    // A picture of your own (Settings > Look > Icons) keeps its colours
    // unless its tint is turned on.
    property bool tintEnabled: root.settings.iconTintedUrl
        ? root.settings.iconTintedUrl(root.source) : true
    property bool asynchronous: true
    property bool cache: true

    property int fillMode: Image.PreserveAspectFit

    property size sourceSize: Qt.size(Math.max(1, Math.ceil(width * 2)), Math.max(1, Math.ceil(height * 2)))

    readonly property alias status: iconImage.status

    Image {
        id: iconImage

        anchors.fill: parent

        source: root.source

        sourceSize: root.sourceSize

        fillMode: root.fillMode

        asynchronous: root.asynchronous
        cache: root.cache
        smooth: true

        // Only on tintEnabled, never on the image's status: a display
        // scale change makes Qt reload every image at the new sharpness
        // while it walks the window's items, and an effect switched off by
        // that reload was deleted in the middle of the walk and crashed
        // Quickshell (R48 crash report).
        layer.enabled: root.tintEnabled

        layer.effect: MultiEffect {
            // Colorization multiplies tintColor by the glyph's grey level,
            // and MultiEffect applies brightness and contrast first, without
            // clamping. The old "brightness 1" made a white glyph grey 2 and
            // washed every coloured tint out (orange became pale yellow).
            // contrast -1 flattens any glyph colour to grey 0.5 and
            // brightness 0.5 lifts it to exactly 1, so the result is exactly
            // tintColor for white, grey and dark icons alike (measured).
            contrast: -1.0
            brightness: 0.5

            colorization: 1.0

            colorizationColor: root.tintColor

            autoPaddingEnabled: false
        }
    }
}
