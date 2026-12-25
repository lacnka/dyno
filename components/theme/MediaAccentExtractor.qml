import QtQuick
import "../data/ColorExtract.js" as ColorExtract

// Reads a 32 x 32 copy of the cover image and publishes one accent colour
// (`accent`, "#rrggbb", or "" when the cover has no usable colour or none is
// loaded). The colour is already adjusted to be readable on `surface`.
// Pure QtQuick: no files, processes or network access beyond what the image
// URL itself needs.
Item {
    id: root

    visible: false
    width: 0
    height: 0

    property url source: ""
    property bool active: true
    // The surface the accent will sit on; the accent is made readable on it.
    property color surfaceColor: "#101114"
    readonly property string surface: hexOf(surfaceColor)
    property real minimumContrast: 4.5

    property string accent: ""
    readonly property bool valid: accent !== ""

    readonly property int sampleSize: 32

    property string loadedUrl: ""

    // How long a new cover may take to load before the old colour is let go.
    property int settleMs: 3000

    Timer {
        id: settle
        interval: root.settleMs
        onTriggered: root.accent = ""
    }

    function hexOf(color) {
        const part = value => Math.round(value * 255).toString(16).padStart(2, "0")

        return "#" + part(color.r) + part(color.g) + part(color.b)
    }

    function reload() {
        const url = root.active ? root.source.toString() : ""

        if (root.loadedUrl !== "" && root.loadedUrl !== url)
            canvas.unloadImage(root.loadedUrl)

        root.loadedUrl = url

        // A new cover keeps the last colour until its own is read, so the tint glides from one cover to the next
        // instead of dipping back to the theme on every track change (R67). Without a cover it clears at once; a
        // cover that never loads clears after settleMs.
        if (url === "") {
            root.accent = ""
            settle.stop()
            return
        }

        settle.restart()

        // A cached image may report loaded at once without a signal.
        if (!canvas.isImageLoaded(url))
            canvas.loadImage(url)

        if (canvas.isImageLoaded(url))
            canvas.requestPaint()
    }

    onSourceChanged: reload()
    onActiveChanged: reload()
    onSurfaceChanged: if (root.valid || root.loadedUrl !== "") canvas.requestPaint()
    Component.onCompleted: reload()

    Canvas {
        id: canvas

        width: root.sampleSize
        height: root.sampleSize

        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate

        onImageLoaded: requestPaint()

        onPaint: {
            const url = root.loadedUrl

            if (url === "" || !isImageLoaded(url))
                return

            const context = getContext("2d")

            context.clearRect(0, 0, width, height)
            context.drawImage(url, 0, 0, width, height)

            const pixels = context.getImageData(0, 0, width, height).data

            settle.stop()
            root.accent = ColorExtract.accentFor(pixels, root.surface, root.minimumContrast)
        }
    }
}
