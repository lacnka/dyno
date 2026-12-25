import QtQuick

// What became of the last change on a page of the Windows group.
Text {
    id: root

    // The page (WindowPage).
    required property var page

    readonly property var manager: root.page.inputOptionsManager
    readonly property var colors: root.page.settings.popupColors.common

    // "Applied." is about the tab it was said on; a problem stays (R75).
    function done() {
        if (root.manager !== null && !root.manager.statusIsError && root.manager.status !== "")
            root.manager.report("", false)
    }

    Component.onDestruction: root.done()

    Connections {
        target: root.page
        ignoreUnknownSignals: true

        function onCurrentTabChanged() { root.done() }
    }

    // Words between the cards, not a row in one.
    readonly property bool boxedByItself: true

    visible: root.manager !== null && root.manager.status.length > 0

    width: parent ? parent.width : 400
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    text: root.manager !== null ? root.manager.status : ""
    color: root.manager !== null && root.manager.statusIsError ? root.colors.error : root.colors.accent

    font.family: root.page.settings.fontFamily
    font.pixelSize: root.page.settings.textSize(11)
    font.weight: root.page.settings.normalFontWeight
}
