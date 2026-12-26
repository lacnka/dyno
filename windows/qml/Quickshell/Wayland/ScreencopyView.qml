import QtQuick
Image {
    property var captureSource: null
    property bool live: false
    property bool paintCursor: false
    readonly property bool hasContent: status === Image.Ready
    source: captureSource ? "image://dyno/screen/" + captureSource.name + "/" + Date.now() : ""
    cache: false
}
