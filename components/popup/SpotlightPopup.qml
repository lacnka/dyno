import QtQuick
import Quickshell
import "../animations/containers"
import "../layout"
import "../data/Calculator.js" as Calculator
import "../data/SpotlightSelection.js" as SpotlightSelection
import "../theme"

FocusScope {
    id: root

    focus: root.active

    required property var settings
    required property var commandManager
    required property var applicationManager

    property bool active: false

    property real sharedSurfaceParentRadius: settings.spotlightPopupRadius

    property real sharedSurfaceSideInset: settings.spotlightPopupOuterInset

    signal closeRequested()

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    implicitWidth: settings.spotlightPopupWidth

    implicitHeight: settings.spotlightPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // SEARCH STATE
    // =================================

    property string query: ""

    property string selectedCategory: "All"

    property int applicationRevision: 0

    // Arrow-key selection in the results. -1 = none: it starts with the first
    // arrow press (see SpotlightSelection.js). A new search, another category
    // or a changed result list drops it.
    property int selectedIndex: -1

    onQueryChanged: root.selectedIndex = -1
    onSelectedCategoryChanged: root.selectedIndex = -1

    onFilteredApplicationsChanged:
        root.selectedIndex = SpotlightSelection.clamp(root.selectedIndex, root.filteredApplications.length)

    function moveSelection(key) {
        if (root.commandMode || root.filteredApplications.length === 0)
            return

        root.selectedIndex = SpotlightSelection.move(root.selectedIndex, key, root.filteredApplications.length)

        // Clear of the edge fades (R57), not parked under one.
        const rowStart = root.selectedIndex * (root.settings.spotlightPopupResultHeight + resultsList.spacing)
        resultsEdgeMask.reveal(rowStart, rowStart + root.settings.spotlightPopupResultHeight)
    }

    readonly property var categories: [
        "All",
        "Internet",
        "Development",
        "Graphics",
        "Multimedia",
        "Office",
        "System",
        "Utilities"
    ]

    readonly property bool commandMode: query.trim().startsWith(">")

    readonly property string commandText: commandMode ? query.trim().slice(1).trim() : ""

    readonly property var calculationResult: Calculator.evaluate(query)

    // =================================
    // SEARCH NORMALIZATION
    // =================================

    function normalizeSearchText(value) {

        let text = String(value || "").toLowerCase()

        if (typeof text.normalize === "function") {
            text = text.normalize("NFD")
                .replace(/[\u0300-\u036f]/g, "")
        }

        return text
            .replace(/[._\/-]+/g, " ")
            .replace(/\s+/g, " ")
            .trim()
    }
    
    
    // =================================
    // APPLICATION CATEGORY FILTER
    // =================================

    function matchesCategory(entry) {

        if (root.selectedCategory === "All")
            return true

        const categories = entry.categories || []

        const categoryMap = {

            "Internet": ["Network", "WebBrowser"],

            "Development": ["Development", "IDE", "Debugger"],

            "Graphics": ["Graphics", "2DGraphics", "3DGraphics"],

            "Multimedia": ["AudioVideo", "Audio", "Video"],

            "Office": ["Office", "WordProcessor", "Spreadsheet", "Presentation"],

            "System": ["System", "Settings", "PackageManager", "TerminalEmulator"],

            "Utilities": ["Utility", "Accessories", "FileManager"]
        }

        const accepted = categoryMap[root.selectedCategory] || []

        return accepted.some(category =>
            categories.includes(category)
        )
    }

    // =================================
    // FUZZY FIELD SCORING
    // Root-level function.
    // =================================

    function fuzzyFieldScore(value, query) {

        const text = root.normalizeSearchText(value)

        if (!text)
            return Infinity

        // 1. Exact match.
        if (text === query)
            return 0

        // 2. Prefix match.
        if (text.startsWith(query)) {
            return 10
                + (text.length - query.length) * 0.01
        }

        // 3. Substring match.
        const substringIndex = text.indexOf(query)

        if (substringIndex >= 0) {
            return 20
                + substringIndex * 2
                + (text.length - query.length) * 0.01
        }

        // 4. Consecutive word-prefix match.
        const words = text.split(" ")
        const terms = query.split(" ")

        let wordIndex = 0
        let wordScore = 30
        let allWordsMatched = true

        for (const term of terms) {

            let foundIndex = -1

            for (
                let i = wordIndex;
                i < words.length;
                i++
            ) {
                if (words[i].startsWith(term)) {
                    foundIndex = i
                    break
                }
            }

            if (foundIndex < 0) {
                allWordsMatched = false
                break
            }

            wordScore += foundIndex * 5 + (words[foundIndex].length - term.length) * 0.1

            wordIndex = foundIndex + 1
        }

        if (allWordsMatched)
            return wordScore

        // 5. Fuzzy subsequence match.
        const candidate = text.replace(/\s/g, "")

        const fuzzyQuery = query.replace(/\s/g, "")

        let cursor = 0
        let gaps = 0

        for (const character of fuzzyQuery) {

            const position = candidate.indexOf(character, cursor)

            if (position < 0)
                return Infinity

            gaps += position - cursor

            cursor = position + 1
        }

        return 80
            + gaps * 2
            + (candidate.length - fuzzyQuery.length) * 0.01
    }

    // =================================
    // APPLICATION SEARCH SCORE
    // =================================

    function applicationSearchScore(entry, query) {

        const keywordText = Array.isArray(entry.keywords) ? entry.keywords.join(" ") : String(entry.keywords || "")

        const scores = [

            // Application name.
            root.fuzzyFieldScore(entry.name, query),

            // Desktop entry ID.
            root.fuzzyFieldScore(entry.id, query) + 4,

            // Startup class.
            root.fuzzyFieldScore(entry.startupClass, query) + 8,

            // Generic name.
            root.fuzzyFieldScore(entry.genericName, query) + 15,

            // Keywords.
            root.fuzzyFieldScore(keywordText, query) + 20,

            // Description.
            root.fuzzyFieldScore(entry.comment, query) + 30
        ]

        return Math.min(...scores)
    }


    // =================================
    // APPLICATION SEARCH
    // =================================

    readonly property var filteredApplications: {

        // React to changes in the desktop application index.
        const revision = root.applicationRevision

        const entries = [...DesktopEntries.applications.values]

        const search = normalizeSearchText(root.query)

        if (root.commandMode)
            return []

        const rankedResults = []

        for (const entry of entries) {

            // Preserve selected category.
            if (!root.matchesCategory(entry))
                continue

            // Keep all applications when search is empty.
            if (!search) {

                rankedResults.push({
                    entry: entry,
                    score: 100
                })

                continue
            }

            const score = root.applicationSearchScore(entry, search)

            if (Number.isFinite(score)) {

                rankedResults.push({
                    entry: entry,
                    score: score
                })
            }
        }

        // Best result first.
        rankedResults.sort((a, b) => {

            const scoreDifference = a.score - b.score

            if (scoreDifference !== 0)
                return scoreDifference

            return String(a.entry.name || "")
                .localeCompare(String(b.entry.name || ""))
        })

        return rankedResults
            .slice(0, root.settings.spotlightPopupMaxResults)
            .map(result => result.entry)
    }

    // =================================
    // APPLICATION MODEL
    // =================================

    ScriptModel {
        id: applicationModel

        values: root.filteredApplications
    }

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.applicationRevision++
        }
    }

    // =================================
    // APPLICATION LAUNCHER
    // =================================

    function launchApplication(entry) {

        if (root.applicationManager.launch(entry))
            root.closeRequested()
    }

    // =================================
    // COMMAND EXECUTION
    // Delegated to the shared CommandManager.
    // =================================

    readonly property bool commandBusy: root.commandManager.running

    readonly property string commandOutput: root.commandManager.output

    readonly property string commandError: root.commandManager.error

    function runCommand() {
        root.commandManager.execute(root.commandText)
    }

    function submitQuery() {

        if (root.commandMode) {
            root.runCommand()
            return
        }

        if (root.calculationResult.valid)
            return

        const entries = root.filteredApplications

        const index = SpotlightSelection.target(root.selectedIndex, entries.length)

        if (index >= 0)
            root.launchApplication(entries[index])
    }

    // =================================
    // SEARCH KEYBOARD FOCUS
    // =================================

    function requestSearchFocus() {
        if (
            !root.active
            || !root.visible
            || !root.enabled
        )
            return

        Qt.callLater(() => {

            if (
                !root.active
                || !root.visible
                || !root.enabled
            )
                return

            // Activate the Spotlight focus scope.
            root.forceActiveFocus()

            // Transfer actual text input focus.
            searchField.forceActiveFocus()

            searchField.cursorPosition = searchField.text.length
        })
    }

    // =================================
    // ACTIVATION
    // =================================

    onActiveChanged: {

        if (!root.active)
            return

        root.query = ""

        root.selectedCategory = "All"

        root.selectedIndex = -1

        resultsList.positionViewAtBeginning()

        root.commandManager.clearOutput()

        root.requestSearchFocus()
    }

    // =================================
    // MAIN SURFACE
    // =================================

    // =================================
    // SPOTLIGHT CONTENT
    // =================================

    MotionReveal {
        SmoothRectangle {
            anchors.fill: parent

            radius: root.sharedSurfaceRadius
            smoothness: root.settings.cornerSmoothness

            color: root.settings.islandColors.common.surfaceContainer

            border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

            border.color: root.settings.islandColors.common.outline
        }

        anchors.fill: parent

        settings: root.settings

        active: root.active

        profile: "popup"

        Column {

            id: contentColumn

            anchors.fill: parent

            anchors.margins: root.settings.spotlightPopupPadding

            spacing: root.settings.spotlightPopupSectionSpacing

            // =================================
            // SEARCH FIELD
            // =================================

            Rectangle {

                id: searchBar

                width: parent.width

                height: root.settings.spotlightPopupSearchHeight

                radius: height / 2

                color: root.settings.islandColors.common.surfaceContainerHigh

                Row {

                    anchors.fill: parent

                    anchors.leftMargin: 12
                    anchors.rightMargin: 6

                    spacing: 8

                    AdaptiveIcon {
                        settings: root.settings
                        tintColor: root.settings.islandColors.common.text

                            id: searchIcon
                            width: 18
                            height: 18
                            // Pertahankan properti lainnya.

                        anchors.verticalCenter: parent.verticalCenter

                        source: root.settings.inputIconSource("search")

                        fillMode: Image.PreserveAspectFit
                    }

                    TextInput {

                        id: searchField

                        width: Math.max(
                            0,
                            parent.width
                            - searchIcon.width
                            - closeButton.width
                            - (runButton.visible ? runButton.width : 0)
                            - parent.spacing * (runButton.visible ? 3 : 2)
                        )

                        height: parent.height

                        verticalAlignment: TextInput.AlignVCenter

                        color: root.settings.islandColors.common.text

                        selectionColor: root.settings.islandColors.common.accent

                        selectedTextColor: root.settings.islandColors.common.textOnAccent

                        font.family: root.settings.fontFamily

                        font.pixelSize: root.settings.spotlightPopupFontSize

                        selectByMouse: true

                        clip: true

                        focus: root.active

                        text: root.query

                        onTextEdited: {

                            root.query = text

                            root.commandManager.clearOutput()
                        }
                        activeFocusOnTab: true

                        Keys.onReturnPressed: root.submitQuery()

                        // The Enter key of the number block.
                        Keys.onEnterPressed: root.submitQuery()

                        Keys.onDownPressed: root.moveSelection("down")

                        Keys.onUpPressed: root.moveSelection("up")

                        Text {
                            textFormat: Text.PlainText

                            anchors.fill: parent

                            visible: searchField.text.length === 0

                            text: "Search, run or calculate"

                            elide: Text.ElideRight

                            color: root.settings.islandColors.common.secondaryText

                            font.family: root.settings.fontFamily

                            font.pixelSize: 12

                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    // Run command button.
                    Rectangle {
                        id: runButton

                        width: 54
                        height: 28

                        radius: 14

                        visible: root.commandMode

                        anchors.verticalCenter: parent.verticalCenter

                        color: root.settings.islandColors.common.accentContainer

                        Text {
                            textFormat: Text.PlainText
                            font.family: root.settings.fontFamily

                            anchors.centerIn: parent

                            text: "Run"

                            color: root.settings.islandColors.common.textOnAccentContainer

                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        TapHandler {
                            onTapped: root.runCommand()
                        }
                    }

                    // Close.
                    IconButton {
                        id: closeButton
                       width: 28
                        height: 28
                        radius: 14
                        anchors.verticalCenter: parent.verticalCenter
                        settings: root.settings
                        hoverColor: root.settings.islandColors.common.hover
                        icon.tintColor: root.settings.islandColors.common.text
                        icon.width: 14
                        icon.height: 14
                        icon.source: root.settings.inputIconSource("close")
                        onTapped: root.closeRequested()
                    }
                }
            }

            // =================================
            // APPLICATION CATEGORIES
            // =================================

            // One row of chips sized to their names; scrolls sideways when
            // they do not fit (R55: a fixed 4-column grid cut long names).
            ListView {

                id: categoryGrid

                width: parent.width

                height: root.settings.spotlightPopupCategoryHeight

                orientation: ListView.Horizontal

                spacing: root.settings.spotlightPopupCategorySpacing

                clip: true

                boundsBehavior: Flickable.StopAtBounds

                interactive: contentWidth > width

                // Dissolves at the side with more chips (R57); it replaced a
                // painted strip that only matched one background colour.
                layer.enabled: categoryEdgeMask.active
                layer.effect: categoryEdgeMask.effect

                model: root.categories

                    delegate: Rectangle {

                        required property string modelData

                        width: chipLabel.implicitWidth + 24

                        height: root.settings.spotlightPopupCategoryHeight

                        radius: height / 2

                        color:
                            root.selectedCategory === modelData
                            ? root.settings.islandColors.common.selected
                            : chipHover.hovered
                            ? root.settings.islandColors.common.hover
                            : root.settings.islandColors.common.surfaceContainerHigh

                        Text {
                            id: chipLabel

                            textFormat: Text.PlainText
                            font.family: root.settings.fontFamily

                            anchors.centerIn: parent

                            text: modelData

                            color:
                                root.selectedCategory === modelData
                                ? root.settings.islandColors.common.onSelected
                                : root.settings.islandColors.common.secondaryText

                            font.pixelSize: 12
                            font.weight: root.selectedCategory === modelData ? Font.DemiBold : Font.Normal
                        }

                        HoverHandler {
                            id: chipHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.selectedCategory = modelData
                        }
                    }

            }

            // =================================
            // CALCULATOR RESULT
            // =================================

            SmoothRectangle {

                width: parent.width

                height: 42

                radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.spotlightPopupPadding)
                smoothness: root.settings.cornerSmoothness

                visible: !root.commandMode && root.query.trim().length > 0 && root.calculationResult.valid

                color: root.settings.islandColors.common.accentContainer

                Row {

                    anchors.fill: parent

                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    spacing: 8

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily

                        text: "Calculator"

                        color: root.settings.islandColors.common.textOnAccentContainer

                        font.pixelSize: 11

                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item {
                        width: 1
                        height: 1
                    }

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily

                        text: String(root.calculationResult.value)

                        color: root.settings.islandColors.common.textOnAccentContainer

                        font.pixelSize: 15
                        font.weight: Font.Medium

                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // =================================
            // COMMAND OUTPUT
            // =================================

            SmoothRectangle {

                id: commandPanel

                width: parent.width

                height: 96

                visible: root.commandMode

                radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.spotlightPopupPadding)
                smoothness: root.settings.cornerSmoothness

                color: root.settings.islandColors.common.surfaceContainerHigh

                Column {

                    anchors.fill: parent

                    anchors.margins: 10

                    spacing: 5

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily

                        text:
                            root.commandBusy
                            ? "Executing command... Esc stops it"
                            : root.commandError.length > 0
                                ? "Command error"
                                : root.commandOutput.length > 0
                                    ? "Command output"
                                    : "Press Enter or Run to execute"

                        color: root.settings.islandColors.common.secondaryText

                        font.pixelSize: 11
                    }

                    Text {
                        textFormat: Text.PlainText

                        width: parent.width

                        text: root.commandError.length > 0 ? root.commandError : root.commandOutput

                        color: root.settings.islandColors.common.text

                        font.family: "monospace"
                        font.pixelSize: 11

                        wrapMode: Text.WordWrap

                        maximumLineCount: 4

                        elide: Text.ElideRight
                    }
                }
            }

            // =================================
            // APPLICATION RESULTS
            // =================================

            ListView {

                id: resultsList

                width: parent.width

                height: Math.max(
                    70,
                    contentColumn.height
                    - searchBar.height
                    - categoryGrid.height
                    - (root.calculationResult.valid ? 42 : 0)
                    - (root.commandMode ? commandPanel.height : 0)
                    - root.settings.spotlightPopupSectionSpacing * 4
                )

                visible: !root.commandMode && root.filteredApplications.length > 0

                clip: true

                spacing: 4

                // Dissolves at the edges with more results (R57).
                layer.enabled: resultsEdgeMask.active
                layer.effect: resultsEdgeMask.effect

                model: applicationModel

                delegate: SmoothRectangle {

                    required property var modelData
                    required property int index

                    readonly property bool selected: index === root.selectedIndex

                    width: resultsList.width

                    height: root.settings.spotlightPopupResultHeight

                    radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.spotlightPopupPadding)
                    smoothness: root.settings.cornerSmoothness

                    color:
                        resultMouse.containsMouse || selected
                        ? root.settings.islandColors.common.hover
                        : "transparent"

                    Row {

                        anchors.fill: parent

                        anchors.leftMargin: 10
                        anchors.rightMargin: 10

                        spacing: 10

                        Image {

                            width: 28
                            height: 28

                            anchors.verticalCenter: parent.verticalCenter

                            source: root.settings.appIconUrl(modelData.icon, "application-x-executable")

                            fillMode: Image.PreserveAspectFit

                            asynchronous: true
                        }

                        Column {

                            width: parent.width - 48

                            anchors.verticalCenter: parent.verticalCenter

                            spacing: 2

                            Text {
                                textFormat: Text.PlainText
                                font.family: root.settings.fontFamily

                                width: parent.width

                                text: modelData.name

                                color: root.settings.islandColors.common.text

                                font.pixelSize: 13
                                font.weight: Font.Medium

                                maximumLineCount: 1
                                elide: Text.ElideRight
                            }

                            Text {
                                textFormat: Text.PlainText
                                font.family: root.settings.fontFamily

                                width: parent.width

                                text: modelData.genericName || modelData.comment || ""

                                color: root.settings.islandColors.common.secondaryText

                                font.pixelSize: 11

                                maximumLineCount: 1
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {

                        id: resultMouse

                        anchors.fill: parent

                        hoverEnabled: true


                        onClicked: root.launchApplication(modelData)
                    }
                }
            }

            // Nothing to list: a calm, centred note in the results' place
            // that says what to try next.
            Item {
                width: parent.width
                height: resultsList.height

                visible: !root.commandMode && root.filteredApplications.length === 0 && !root.calculationResult.valid

                // A coloured card (R56) with the three ways to use Spotlight.
                PopupHero {
                    id: emptyCard

                    anchors.centerIn: parent
                    width: parent.width
                    height: Math.min(parent.height, 168)

                    accent: root.settings.islandColors.common.accent
                    radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.spotlightPopupPadding)
                    smoothness: root.settings.cornerSmoothness

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 6

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 40
                            height: 40
                            radius: 20
                            color: emptyCard.chip
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.28)

                            AdaptiveIcon {
                                settings: root.settings
                                tintColor: emptyCard.ink
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                source: root.settings.inputIconSource("search")
                            }
                        }

                        Text {
                            width: parent.width
                            textFormat: Text.PlainText
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideMiddle
                            text: root.query.trim().length > 0
                                ? "No apps match \u201C" + root.query.trim() + "\u201D"
                                : "Start typing to find an app"
                            color: emptyCard.ink
                            font.family: root.settings.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }

                        Item { width: 1; height: 2 }

                        // What else it does, as chips.
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 6

                            Repeater {
                                model: [
                                    { key: "> ls", label: "run" },
                                    { key: "12*4", label: "calculate" }
                                ]

                                Rectangle {
                                    id: tip

                                    required property var modelData

                                    width: tipRow.implicitWidth + 18
                                    height: 26
                                    radius: 13
                                    color: emptyCard.chip

                                    Row {
                                        id: tipRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Text {
                                            id: tipKey
                                            textFormat: Text.PlainText
                                            text: tip.modelData.key
                                            color: emptyCard.ink
                                            font.family: root.settings.fontFamily
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }

                                        Text {
                                            textFormat: Text.PlainText
                                            text: tip.modelData.label
                                            color: emptyCard.inkSoft
                                            font.family: root.settings.fontFamily
                                            font.pixelSize: 11
                                            anchors.baseline: tipKey.baseline
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Edge fades (R57): only the side with more content, growing as it
    // scrolls; nothing while everything fits.
    ScrollEdgeMask {
        id: resultsEdgeMask

        view: resultsList

        fadeSize: root.settings.inputPopupEdgeFadeSize
        strength: root.settings.inputPopupEdgeFadeStrength
    }

    ScrollEdgeMask {
        id: categoryEdgeMask

        view: categoryGrid
        horizontal: true

        fadeSize: 28
        strength: root.settings.inputPopupEdgeFadeStrength
    }
}
