import QtQuick
import "../data/TypingTest.js" as TypingTest

// Settings > Keyboard > Test & practice: a typing speed test.
//   * pick 30 or 60 seconds; the clock starts with the first letter typed;
//   * the words to type are shown above the field: green when typed right,
//     red when wrong, underlined while being typed;
//   * at the end the speed (words per minute) and accuracy are shown and the
//     result is kept (the last 20, in typingResultsJson);
//   * the bar chart shows those results, newest on the right.
// The only timer ticks once a second, and only while a test runs.
Column {
    id: root

    required property var settings
    property var preferences: null

    // Draws its own boxes; search skips it.
    readonly property bool boxedByItself: true
    readonly property bool skippedBySearch: true

    readonly property var colors: settings.popupColors.common

    width: parent ? parent.width : 400
    spacing: 12

    property int duration: 30
    property int seed: 1
    property var target: TypingTest.words(root.seed, 160)
    property string typed: ""

    // "ready" -> "running" -> "done"
    property string phase: "ready"
    property real startedAt: 0
    property int remaining: root.duration
    property var result: null
    readonly property bool clockRunning: clock.running

    readonly property string resultsText: root.preferences !== null ? root.preferences.typingResultsJson : "[]"
    readonly property var results: TypingTest.parseResults(root.resultsText)
    readonly property int bestWpm: TypingTest.best(root.resultsText)

    // The words around the one being typed (a short window keeps the
    // picture light; it moves on ten words at a time).
    readonly property var marks: TypingTest.marks(root.target, root.typed)
    readonly property int currentIndex: {
        for (let i = 0; i < root.marks.length; i++)
            if (root.marks[i].state === "current")
                return i
        return root.marks.length
    }
    readonly property int windowStart: Math.floor(root.currentIndex / 10) * 10
    readonly property var shownMarks: root.marks.slice(root.windowStart, root.windowStart + 24)

    function restart() {
        clock.stop()
        root.seed = TypingTest.nextSeed(root.seed + Date.now() % 997)
        root.target = TypingTest.words(root.seed, 160)
        root.phase = "ready"
        root.remaining = root.duration
        root.result = null
        root.typed = ""
        field.text = ""
    }

    function setDuration(seconds) {
        if (TypingTest.DURATIONS.indexOf(seconds) < 0 || root.phase === "running")
            return
        root.duration = seconds
        root.restart()
    }

    function takeTyping(text) {
        if (root.phase === "done")
            return

        root.typed = text

        if (root.phase === "ready" && text !== "") {
            root.phase = "running"
            root.startedAt = Date.now()
            root.remaining = root.duration
            clock.start()
        }
    }

    // Ends the test (the clock calls it at zero; a test calls it directly).
    function finish(seconds) {
        clock.stop()

        if (root.phase !== "running")
            return

        root.phase = "done"
        root.result = TypingTest.score(root.target, root.typed, seconds)

        if (root.preferences !== null && root.result.typedWords > 0)
            root.preferences.typingResultsJson = TypingTest.withResult(root.resultsText, root.result, Date.now())
    }

    function clearResults() {
        if (root.preferences !== null)
            root.preferences.typingResultsJson = "[]"
    }

    Timer {
        id: clock

        interval: 1000
        repeat: true

        onTriggered: {
            root.remaining = Math.max(0, root.duration - Math.round((Date.now() - root.startedAt) / 1000))
            if (root.remaining === 0)
                root.finish(root.duration)
        }
    }

    // ---- duration, clock and restart -------------------------------------

    Item {
        width: parent.width
        height: 30

        Row {
            spacing: 8

            Repeater {
                model: TypingTest.DURATIONS

                delegate: Rectangle {
                    id: durationPill

                    required property int modelData
                    readonly property bool on: root.duration === durationPill.modelData

                    objectName: "typingDuration" + durationPill.modelData

                    width: durationText.implicitWidth + 28
                    height: 30
                    radius: 15
                    opacity: root.phase === "running" && !durationPill.on ? 0.45 : 1

                    color: durationPill.on ? root.colors.accent : root.colors.surfaceContainerHigh

                    Text {
                        id: durationText

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: durationPill.modelData + " seconds"

                        color: durationPill.on ? root.colors.textOnAccent : root.colors.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.mediumFontWeight
                    }

                    TapHandler {
                        onTapped: root.setDuration(durationPill.modelData)
                    }
                }
            }

        }

        Row {
            anchors.right: parent.right
            spacing: 12

            Text {

                objectName: "typingClock"

                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.remaining + " s"

                color: root.phase === "running" ? root.colors.accent : root.colors.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(15)
                font.weight: root.settings.mediumFontWeight
                font.features: { "tnum": 1 }
            }

            Rectangle {

                width: restartText.implicitWidth + 28
                height: 30
                radius: 15

                color: root.colors.surfaceContainerHigh

                Text {
                    id: restartText

                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "Restart"

                    color: root.colors.text

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.mediumFontWeight
                }

                TapHandler {
                    onTapped: root.restart()
                }
            }
        }
    }

    // ---- the words and the field -----------------------------------------

    Rectangle {
        width: parent.width
        height: wordsFlow.height + fieldBox.height + 40
        radius: 18

        color: root.colors.surfaceContainer
        border.width: 1
        border.color: field.activeFocus ? root.colors.accent : root.colors.outlineVariant

        Flow {
            id: wordsFlow

            objectName: "typingWords"

            x: 16
            y: 14
            width: parent.width - 32
            spacing: 8

            Repeater {
                model: root.shownMarks

                delegate: Text {
                    id: word

                    required property var modelData

                    textFormat: Text.PlainText
                    text: word.modelData.text

                    color: word.modelData.state === "right" ? root.colors.success
                        : word.modelData.state === "wrong" ? root.colors.error
                        : word.modelData.state === "current" ? root.colors.text
                        : root.colors.secondaryText
                    font.underline: word.modelData.state === "current"
                    font.strikeout: word.modelData.state === "wrong"

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(15)
                    font.weight: word.modelData.state === "current"
                        ? root.settings.mediumFontWeight : root.settings.normalFontWeight
                }
            }
        }

        Rectangle {
            id: fieldBox

            x: 12
            y: wordsFlow.y + wordsFlow.height + 12
            width: parent.width - 24
            height: 38
            // Concentric with the card around it (12 px in at the sides).
            radius: root.settings.nestedRadius(parent.radius, fieldBox.x)

            color: root.colors.surfaceContainerHigh

            TextInput {
                id: field

                objectName: "typingField"

                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                readOnly: root.phase === "done"
                maximumLength: 2000

                color: root.colors.text
                selectionColor: root.colors.accent
                selectedTextColor: root.colors.textOnAccent

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(14)
                font.weight: root.settings.normalFontWeight

                onTextEdited: root.takeTyping(field.text)

                // It starts the test again; Settings stays open (R75).
                Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
                Keys.onEscapePressed: event => {
                    root.restart()
                    event.accepted = true
                }
            }

            Text {
                visible: field.text === "" && !field.activeFocus

                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.phase === "done" ? "Press Restart to try again" : "Click here and start typing: the clock starts with the first letter"

                color: root.colors.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight
            }
        }
    }

    // ---- the result -------------------------------------------------------

    Row {
        visible: root.result !== null
        spacing: 22

        Repeater {
            model: root.result === null ? [] : [
                { value: root.result.wpm, unit: "words per minute" },
                { value: root.result.accuracy + " %", unit: "accuracy" },
                { value: root.result.words + " / " + root.result.typedWords, unit: "words right" }
            ]

            delegate: Column {
                id: stat

                required property var modelData

                Text {
                    textFormat: Text.PlainText
                    text: String(stat.modelData.value)

                    color: root.colors.text

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(24)
                    font.weight: root.settings.mediumFontWeight
                    font.features: { "tnum": 1 }
                }

                Text {
                    textFormat: Text.PlainText
                    text: stat.modelData.unit

                    color: root.colors.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(11)
                    font.weight: root.settings.normalFontWeight
                }
            }
        }
    }

    // ---- the last results (bar chart) --------------------------------------

    Rectangle {
        id: chartBox

        width: parent.width
        height: 170
        radius: 18

        color: root.colors.surfaceContainer
        border.width: 1
        border.color: root.colors.outlineVariant

        readonly property int topValue: Math.max(20, Math.ceil(root.bestWpm / 20) * 20)
        property int hovered: -1

        Text {
            x: 16
            y: 12
            width: parent.width - 32 - clearText.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.results.length === 0 ? "Your last 20 results will show here."
                : chartBox.hovered >= 0 && chartBox.hovered < root.results.length
                  ? "Test " + (chartBox.hovered + 1) + ": " + root.results[chartBox.hovered].wpm + " words per minute, "
                    + root.results[chartBox.hovered].accuracy + " % accuracy, " + root.results[chartBox.hovered].seconds + " s"
                  : "Last " + root.results.length + " results  ·  best " + root.bestWpm + " words per minute"

            color: root.colors.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.mediumFontWeight
        }

        Text {
            id: clearText

            visible: root.results.length > 0
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 12
            textFormat: Text.PlainText
            text: "Clear"

            color: root.colors.accent

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.mediumFontWeight

            TapHandler {
                onTapped: root.clearResults()
            }
        }

        // Plot: a quiet top line with its value, bars from the baseline.
        Item {
            id: plot

            x: 40
            y: 40
            width: parent.width - 56
            height: parent.height - 56

            Rectangle {
                width: parent.width
                height: 1
                color: root.colors.outlineVariant
            }

            Text {
                x: -30
                y: -6
                width: 24
                horizontalAlignment: Text.AlignRight
                textFormat: Text.PlainText
                text: String(chartBox.topValue)

                color: root.colors.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(9)
                font.weight: root.settings.normalFontWeight
            }

            Rectangle {
                y: parent.height
                width: parent.width
                height: 1
                color: root.colors.outlineVariant
            }

            Text {
                x: -30
                y: parent.height - 6
                width: 24
                horizontalAlignment: Text.AlignRight
                textFormat: Text.PlainText
                text: "0"

                color: root.colors.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(9)
                font.weight: root.settings.normalFontWeight
            }

            Repeater {
                model: root.results

                delegate: Item {
                    id: slot

                    required property var modelData
                    required property int index

                    readonly property real step: plot.width / TypingTest.MAX_RESULTS

                    x: slot.index * slot.step
                    width: slot.step
                    height: plot.height

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: Math.max(4, slot.step - 6)
                        height: Math.max(3, plot.height * slot.modelData.wpm / chartBox.topValue)
                        radius: 4

                        color: slot.index === root.results.length - 1 || chartBox.hovered === slot.index
                            ? root.colors.accent : root.colors.accentContainer
                    }

                    HoverHandler {
                        onHoveredChanged: chartBox.hovered = hovered ? slot.index : (chartBox.hovered === slot.index ? -1 : chartBox.hovered)
                    }
                }
            }
        }
    }
}
