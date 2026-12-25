import QtQuick
import "../layout"
import "."
import "../theme"
import "../popup"
import "pages"
import "SettingsCatalog.js" as Catalog
import "../data/TitleBars.js" as TitleBars

// The Settings window: a sidebar of grouped pages with a search box, and the
// page that is open. Which pages exist, their order and what search finds
// come from SettingsCatalog.js; every page is one file in pages/.
Item {
    id: root

    required property var settings
    required property var preferences

    // Optional: detected external programs (CapabilityManager).
    property var capabilities: null

    // Configuration page (reset, export / import, profiles).
    property var configManager: null
    property var keybindingsManager: null
    property var lockScreenManager: null

    // Keyboard layouts (InputManager) and keyboard, mouse and touchpad options
    // (InputOptionsManager) for the two pages of the Input group.
    property var inputManager: null
    property var inputOptionsManager: null
    property var titleBarManager: null
    // The system language, input methods and keyboard picture (LanguageManager).
    property var languageManager: null
    property var notificationManager: null

    // Battery and power mode (PowerManager) and the system snapshot
    // (SystemInfoManager) for the Power and System Info pages.
    // Wi-Fi, Bluetooth and Ethernet (ConnectivityManager) for the three pages
    // of the Connections group.
    property var connectivityManager: null
    property var networkDetailsManager: null

    property var powerManager: null
    property var systemInfo: null

    // Volume and brightness (SystemLevelsManager) for the Sound and Display pages.
    property var levelsService: null

    // Output and input devices, the microphone and app volumes
    // (AudioDevicesManager) for the Sound page; it runs while `soundWanted`.
    property var audioService: null

    // Monitors (DisplayManager, runs while `displayWanted`) and the night
    // light (NightLightManager) for the Display page.
    property var displayManager: null
    property var nightLight: null

    // The wallpaper's pictures and slideshow (WallpaperManager) for the
    // Wallpaper page; it lists the folder while `wallpaperWanted`.
    property var wallpaperManager: null

    // Date & Time page (time zone, network time, world clocks); it reads the
    // system clock's settings while `dateTimeWanted`.
    property var timeDateManager: null

    // PowerAutomation (Settings > Power: power saver rules, battery notices,
    // idle actions); it looks for hypridle while `powerWanted`.
    property var powerAutomation: null

    property string appVersion: ""
    // R54 Settings > Updates.
    property var updateManager: null
    // Settings > Hyprland (HyprlandConfigManager).
    property var hyprlandConfig: null
    // R63 Settings > Ringtones: SoundManager and AlarmManager.
    property var soundManager: null
    property var alarmManager: null

    // The weather (WeatherManager), or null: Settings > Weather says whether the place was found.
    property var weatherManager: null
    property string configDirectory: ""

    // False while the shell hides the window. The shell hides the window
    // around this item, so this item's own `visible` does not change then.
    property bool open: true

    // The window around this (R71): whether it is the active one, and the look
    // of its buttons ({ side, button, gap, grey } of TitleBars.js).
    property bool windowActive: true
    property var titleBar: TitleBars.values("{}")

    signal closeRequested()
    signal minimiseRequested()
    signal maximiseRequested()
    // The person drags the window by its title bar.
    signal moveRequested()
    // The window's menu, at a point of this item.
    signal menuRequested(real x, real y)

    signal importRequested()

    property string currentPage: Catalog.pageIds()[0]

    // True while the page that needs live volume and brightness is open, so
    // the shell watches them only then.
    readonly property bool levelsWanted: root.pageLive && (root.currentPage === "sound" || root.currentPage === "display")
    // Accessibility > Hearing has the balance.
    readonly property bool soundWanted: root.pageLive && (root.currentPage === "sound" || root.currentPage === "accessibility")
    readonly property bool displayWanted: root.pageLive && root.currentPage === "display"
    readonly property bool wallpaperWanted: root.pageLive && root.currentPage === "wallpaper"
    readonly property bool dateTimeWanted: root.pageLive && root.currentPage === "datetime"
    readonly property bool powerWanted: root.pageLive && root.currentPage === "power"

    // Open apps, panels and the animations Hyprland has now are read only while
    // a tab shows them (WindowPage).
    Binding {
        target: root.inputOptionsManager
        when: root.inputOptionsManager !== null
        property: "watchOpen"
        value: root.pageLive && pageLoader.item !== null && pageLoader.item.watchesOpen === true
    }

    // The loaded page, the search box and the scrolling area (for tests).
    readonly property Item pageItem: pageLoader.item
    // Room the tab bar takes above the page (0 on a page without tabs).
    readonly property real tabBarRoom: root.pageTabs.length > 0 ? tabBar.implicitHeight + 16 : 0
    readonly property alias tabBar: tabBar

    // Inner margin of the cards behind the page rows.
    readonly property real boxedPadding: 14
    readonly property alias searchBox: searchField
    readonly property alias pageView: pageFlick
    readonly property alias boxedLists: boxedLists

    readonly property var currentPageInfo: Catalog.page(root.currentPage)

    // What is typed in the search box, and what it finds.
    readonly property string query: searchField.text.trim()
    readonly property bool searching: root.query !== ""
    readonly property var results: Catalog.search(root.query, 8)
    property int resultIndex: 0

    // The item a search result asked to scroll to, until the page has loaded.
    property string pendingTarget: ""

    // Opens a page by id, on `tab` if one is named; an old id opens the page
    // that took over its content.
    function openPage(id, tab) {
        const name = String(id === undefined || id === null ? "" : id)

        root.releaseTyping()

        // Also for a window that is still closed (R75).
        if (tab) {
            const memory = Object.assign({}, root.tabMemory)
            memory[name] = tab
            root.tabMemory = memory
        }

        // onCurrentPageChanged swaps an old id for its page (and its tab).
        if (root.currentPage !== name)
            root.currentPage = name
        else if (tab)
            root.showTab(tab)
    }

    // The keyboard went to another control: the page follows it.
    readonly property Item keyboardItem: root.Window.activeFocusItem
    onKeyboardItemChanged: root.keepInView(root.keyboardItem)

    function keepInView(item) {
        if (!item || item.isKeyFocus !== true)
            return

        for (const view of [pageFlick, sidebarFlick]) {
            let p = item.parent
            while (p && p !== view.contentItem)
                p = p.parent
            if (!p)
                continue

            const top = item.mapToItem(view.contentItem, 0, 0).y - 40
            const bottom = top + item.height + 80

            if (top < view.contentY)
                view.contentY = Math.max(-view.topMargin, top)
            else if (bottom > view.contentY + view.height)
                view.contentY = Math.min(Math.max(-view.topMargin, view.contentHeight + view.bottomMargin - view.height), bottom - view.height)
            return
        }
    }

    // The page is being changed with the arrows: the ring goes along.
    property bool pageByKeys: false

    // Takes keyboard focus away from any text field on the page, so a field
    // the user typed in commits its text before the page goes away, the
    // window closes or the user clicks somewhere else.
    function releaseTyping() {
        focusSink.forceActiveFocus()
    }

    // Opens a search result: its page, scrolled to the setting it names.
    function openResult(result) {
        if (!result)
            return

        root.releaseTyping()
        searchField.clear()
        root.pendingTarget = result.top ? "" : result.title
        root.scrollDeadline = 0

        // A result that names its tab opens that tab (not the tab the page
        // was last left on); the item is then found inside it.
        if (result.tab) {
            if (root.currentPage === result.page) {
                root.showTab(result.tab)
                pageFlick.contentY = -pageFlick.topMargin
                if (root.pendingTarget !== "")
                    scrollTimer.restart()
                return
            }

            const memory = Object.assign({}, root.tabMemory)
            memory[result.page] = result.tab
            root.tabMemory = memory
        }

        if (root.currentPage === result.page) {
            scrollTimer.restart()
            return
        }

        root.currentPage = result.page
    }

    // The first visible item below `item` that carries this title, text or
    // label. On a page with tabs, an item in another tab is found too, and
    // that tab is opened; an item hidden for any other reason is not found.
    function findItem(item, name) {
        const found = root.findShown(item, name)

        if (found || !item || item !== pageLoader.item || root.pageTabs.length === 0)
            return found

        // Qt reports everything in a hidden tab as hidden, so each other tab
        // is opened in turn to look; the first tab that has it stays open.
        const page = pageLoader.item
        const before = page.currentTab

        for (const pane of root.tabPanes()) {
            if (pane.tab === before)
                continue

            page.currentTab = pane.tab
            const inner = root.findShown(pane, name)

            if (inner) {
                page.currentTab = before
                root.showTab(pane.tab)
                return inner
            }
        }

        page.currentTab = before
        return null
    }

    function findShown(item, name) {
        if (!item)
            return null

        for (let i = 0; i < item.children.length; ++i) {
            const child = item.children[i]

            // A status card repeats names (a network, a device) that
            // belong to the rows below it: search never lands on it.
            if (child.visible === false || child.skippedBySearch === true)
                continue

            if (child.title === name || child.text === name || child.label === name)
                return child

            const deeper = root.findShown(child, name)

            if (deeper)
                return deeper
        }

        return null
    }

    // =================================
    // TABS
    // =================================

    // The current page's tabs ([{ id, label }]), or [] for a page without.
    readonly property var pageTabs: pageLoader.item && pageLoader.item.tabs !== undefined && pageLoader.item.tabs
        ? pageLoader.item.tabs : []
    readonly property string pageTab: pageLoader.item && pageLoader.item.currentTab !== undefined ? pageLoader.item.currentTab : ""

    // The tab last open on each page, while the window is open.
    property var tabMemory: ({})

    function tabPanes() {
        const page = pageLoader.item
        return page ? page.children.filter(c => c.isSettingsTabPane === true) : []
    }

    function showTab(id) {
        const page = pageLoader.item

        if (!page || page.currentTab === undefined || !root.pageTabs.some(t => t.id === id) || page.currentTab === id)
            return

        root.releaseTyping()
        page.currentTab = id
        pageFlick.contentY = -pageFlick.topMargin

        const memory = Object.assign({}, root.tabMemory)
        memory[root.currentPage] = id
        root.tabMemory = memory
    }

    // Opens every folded SettingsExpander that holds `item`. True when one
    // had to open.
    function openExpandersAround(item) {
        let opened = false

        for (let p = item.parent; p && p !== pageLoader.item; p = p.parent) {
            if (p.isSettingsExpander === true && !p.expanded) {
                p.setExpanded(true)
                opened = true
            }
        }

        return opened
    }

    // While a search result's page or tab is still being laid out, the scroll
    // tries again until this time (ms since epoch); 0 = not waiting.
    property real scrollDeadline: 0

    function scrollToPending() {
        const name = root.pendingTarget

        root.pendingTarget = ""

        if (name === "" || !pageLoader.item)
            return

        const tabBefore = root.pageTab
        const found = root.findItem(pageLoader.item, name)

        if (!found)
            return

        // A result in another tab: that tab is open now; scroll once it is laid out.
        if (root.pageTab !== tabBefore) {
            root.pendingTarget = name
            scrollTimer.restart()
            return
        }

        // A result inside a folded group: open the group first and scroll once
        // it has grown.
        if (root.openExpandersAround(found)) {
            root.pendingTarget = name
            expandTimer.restart()
            return
        }

        // The page is still growing (a tab or folded group that just opened):
        // the item lies below what is laid out so far. Try again shortly.
        const bottom = found.mapToItem(pageLoader.item, 0, found.height).y

        if (root.scrollDeadline === 0)
            root.scrollDeadline = Date.now() + 3000
        if (bottom > pageFlick.contentHeight + 1 && Date.now() < root.scrollDeadline) {
            root.pendingTarget = name
            scrollTimer.restart()
            return
        }

        root.scrollToItem(found)
        flash.restart()
    }

    // The item a search went to. On a slow computer the page can still move
    // under it after the scroll, so the place is looked at again for a second,
    // or three while it still moves, unless the person scrolls.
    property Item soughtItem: null
    property real soughtY: 0

    function scrollToItem(item) {
        const top = item.mapToItem(pageLoader.item, 0, 0).y
        const first = -pageFlick.topMargin
        const limit = Math.max(first, pageFlick.contentHeight - pageFlick.height + pageFlick.bottomMargin)
        const y = Math.max(first, Math.min(limit, top - 12))
        const moved = root.soughtItem !== item || y !== root.soughtY

        pageFlick.contentY = y

        spot.x = 0
        spot.y = top - 4
        spot.width = pageLoader.width
        spot.height = item.height + 8

        root.soughtItem = item
        root.soughtY = y

        const left = root.scrollDeadline - Date.now()
        if (left > 2000 || (left > 0 && moved))
            seekTimer.restart()
        else
            root.soughtItem = null
    }

    function seekAgain() {
        if (root.soughtItem !== null && pageLoader.item && root.pendingTarget === "" && pageFlick.contentY === root.soughtY)
            root.scrollToItem(root.soughtItem)
        else
            root.soughtItem = null
    }

    onCurrentPageChanged: {
        const canonical = Catalog.canonicalPage(root.currentPage)

        if (canonical !== root.currentPage) {
            // An old page that is now a tab of another page opens that tab.
            const tab = Catalog.legacyTab(root.currentPage)
            if (tab !== "") {
                const memory = Object.assign({}, root.tabMemory)
                memory[canonical] = tab
                root.tabMemory = memory
            }
            root.currentPage = canonical
            return
        }

        pageFlick.contentY = -pageFlick.topMargin

        if (root.pendingTarget !== "")
            scrollTimer.restart()
    }

    onResultsChanged: root.resultIndex = 0

    // The page exists only while the window is open, so nothing it started
    // (a Wi-Fi or Bluetooth scan, an open connection's details) keeps going
    // in a closed window. Reopening shows the same page, freshly loaded.
    property bool pageLive: true

    onOpenChanged: root.open ? root.windowOpened() : root.windowClosed()
    onVisibleChanged: root.visible ? root.windowOpened() : root.windowClosed()

    function windowOpened() {
        if (root.open && root.visible)
            root.pageLive = true
    }

    // A closed window keeps what was typed (before the page goes away) and
    // forgets the search.
    function windowClosed() {
        // A shortcut field that was listening gives Hyprland its shortcuts back.
        if (root.keybindingsManager)
            root.keybindingsManager.stopCapture()

        root.releaseTyping()
        searchField.clear()
        root.pageLive = false
    }

    // Keyboard: Ctrl+F searches; Ctrl+Page Down / Up and Ctrl+Tab /
    // Ctrl+Shift+Tab go to the next / previous page of the sidebar. (Escape,
    // which closes the window, is handled by the window that holds it.)
    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.open && root.visible
        onActivated: searchField.focusField()
    }

    Shortcut {
        sequences: ["Ctrl+PgDown", "Ctrl+Tab"]
        enabled: root.open && root.visible
        onActivated: root.openPage(Catalog.neighbourPage(root.currentPage, 1))
    }

    Shortcut {
        sequences: ["Ctrl+PgUp", "Ctrl+Shift+Tab", "Ctrl+Backtab"]
        enabled: root.open && root.visible
        onActivated: root.openPage(Catalog.neighbourPage(root.currentPage, -1))
    }

    // The next or previous tab of the page, round and round.
    function stepTab(by) {
        const ids = root.pageTabs.map(t => t.id)

        if (ids.length > 0)
            root.showTab(ids[(ids.indexOf(pageLoader.item.currentTab) + by + ids.length) % ids.length])
    }

    Shortcut {
        sequence: "Ctrl+Shift+PgDown"
        enabled: root.open && root.visible
        onActivated: root.stepTab(1)
    }

    Shortcut {
        sequence: "Ctrl+Shift+PgUp"
        enabled: root.open && root.visible
        onActivated: root.stepTab(-1)
    }

    // Ctrl+1 ... Ctrl+9 open the page's first ... ninth tab.
    Repeater {
        model: 9

        Item {
            required property int index

            Shortcut {
                sequence: "Ctrl+" + (index + 1)
                enabled: root.open && root.visible && index < root.pageTabs.length
                onActivated: root.showTab(root.pageTabs[index].id)
            }
        }
    }

    // Holds keyboard focus when no text field should (see releaseTyping).
    Item {
        id: focusSink
    }

    // Waits for a folded group to finish opening (see openExpandersAround).
    Timer {
        id: expandTimer

        interval: root.settings.motion.global.motionEnabled ? 260 : 30
        repeat: false

        onTriggered: root.scrollToPending()
    }

    // Waits one tick so the page has its final size before scrolling.
    Timer {
        id: scrollTimer

        interval: 30
        repeat: false

        onTriggered: root.scrollToPending()
    }

    Timer {
        id: seekTimer

        interval: 150
        repeat: false

        onTriggered: root.seekAgain()
    }

    readonly property real innerInset: root.settings.settingsWindowInset

    readonly property real mainSurfaceX:
        innerInset
        + root.settings.settingsSidebarWidth
        + root.settings.settingsWindowGap

    readonly property real mainContentX: mainSurfaceX + root.settings.settingsPageInset

    // =================================
    // TITLE BAR (R71)
    // =================================

    // The window draws its own: the three buttons, and the free space beside
    // them and beside the page's name moves the window.
    readonly property real barHeight: 46
    readonly property bool lightsRight: root.titleBar.side === "right"

    component Mover: MouseArea {
        height: root.barHeight
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        property point from
        property bool moving: false

        onPressed: mouse => {
            from = Qt.point(mouse.x, mouse.y)
            moving = false
            root.releaseTyping()
        }

        onPositionChanged: mouse => {
            if (!moving && (mouse.buttons & Qt.LeftButton) && Math.hypot(mouse.x - from.x, mouse.y - from.y) > 6) {
                moving = true
                root.moveRequested()
            }
        }

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.askForMenu(this, mouse.x, mouse.y)
        }

        onDoubleClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.maximiseRequested()
        }
    }

    function askForMenu(item, x, y) {
        const at = item.mapToItem(root, x, y)
        root.menuRequested(at.x, at.y)
    }

    // =================================
    // SETTINGS WINDOW
    // =================================

    // The whole window. Hyprland gives it its corners, border and shadow.
    Rectangle {
        id: card

        anchors.fill: parent

        color: root.settings.popupColors.common.surfaceContainer

        Rectangle {
            id: mainSurface

            x: root.mainSurfaceX
            y: root.innerInset

            width: card.width - root.mainSurfaceX - root.innerInset

            height: card.height - root.innerInset * 2

            radius: root.settings.concentricRadius(root.settings.settingsWindowRadius, root.innerInset, width, height)

            color: root.settings.popupColors.common.surface
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.releaseTyping()
        }

        // =================================
        // SIDEBAR BACKGROUND
        // =================================

        Rectangle {
            id: sidebarSurface

            x: root.innerInset
            y: root.innerInset

            width: root.settings.settingsSidebarWidth
            height: card.height - root.innerInset * 2

            radius: root.settings.concentricRadius(root.settings.settingsWindowRadius, root.innerInset, width, height)

            color: root.settings.popupColors.common.surfaceContainerHigh
        }

        // =================================
        // BUTTONS AND TITLE
        // =================================

        Mover {
            objectName: "sidebarMover"
            x: root.innerInset
            y: root.innerInset
            width: root.settings.settingsSidebarWidth
        }

        Mover {
            objectName: "headerMover"
            x: mainSurface.x
            y: root.innerInset
            width: mainSurface.width
            height: 70
        }

        TrafficLights {
            id: lights

            objectName: "trafficLights"

            x: root.lightsRight
                ? mainSurface.x + mainSurface.width - root.settings.settingsPageInset - width
                : root.innerInset + 16
            y: root.innerInset + (root.barHeight - height) / 2

            button: root.titleBar.button
            gap: root.titleBar.gap
            greyIdle: root.titleBar.grey
            active: root.windowActive

            onCloseRequested: root.closeRequested()
            onMinimiseRequested: root.minimiseRequested()
            onMenuRequested: root.askForMenu(lights, lights.width - lights.button / 2, lights.height + 6)
        }

        Text {
            textFormat: Text.PlainText
            x: root.lightsRight ? root.innerInset + 14 : lights.x + lights.width + 12
            width: sidebarSurface.x + sidebarSurface.width - x - 10
            anchors.verticalCenter: lights.verticalCenter

            text: "DynoShell"
            elide: Text.ElideRight

            color: root.settings.popupColors.common.text
            opacity: root.windowActive ? 1 : 0.6

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(14)
            font.weight: Font.DemiBold
        }

        // =================================
        // SEARCH
        // =================================

        SettingsSearchField {
            id: searchField

            x: root.innerInset + 12
            y: root.innerInset + root.barHeight
            width: root.settings.settingsSidebarWidth - 24

            settings: root.settings

            onMoveRequested: delta => {
                if (root.results.length > 0)
                    root.resultIndex = (root.resultIndex + delta + root.results.length)
                        % root.results.length
            }

            onActivated: root.openResult(root.results[root.resultIndex])
        }

        // =================================
        // NAVIGATION
        // =================================

        Flickable {
            id: sidebarFlick

            layer.enabled: sidebarFlickEdgeMask.active
            layer.effect: sidebarFlickEdgeMask.effect

            x: root.innerInset + 12
            y: searchField.y + searchField.height + 12
            width: root.settings.settingsSidebarWidth - 24
            height: card.height - y - root.innerInset - 8

            clip: true

            contentWidth: width
            contentHeight: root.searching ? resultColumn.height : navColumn.height

            boundsBehavior: Flickable.StopAtBounds

            // Grouped pages.
            Column {
                id: navColumn

                width: sidebarFlick.width
                spacing: 2
                visible: !root.searching

                Repeater {
                    model: Catalog.groups()

                    delegate: Column {
                        id: group

                        required property var modelData

                        width: navColumn.width
                        spacing: 2

                        Item {
                            width: parent.width
                            height: 26

                            Text {
                                textFormat: Text.PlainText
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4

                                text: group.modelData.label.toUpperCase()

                                color: root.settings.popupColors.common.secondaryText

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(9)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
                            }
                        }

                        Repeater {
                            model: Catalog.pagesInGroup(group.modelData.id)

                            delegate: Rectangle {
                                id: navItem

                                required property var modelData

                                objectName: "nav-" + modelData.id

                                width: parent.width
                                height: 34

                                // Concentric with the sidebar surface (12 px in).
                                radius: root.settings.rowRadius(sidebarSurface.radius, sidebarFlick.x - sidebarSurface.x)

                                color:
                                    root.currentPage === modelData.id
                                    ? root.settings.popupColors.common.accentContainer
                                    : navHover.hovered
                                      ? root.settings.popupColors.common.hover
                                      : "transparent"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    spacing: 12

                                    AdaptiveIcon {
                                        width: 16
                                        height: 16

                                        anchors.verticalCenter: parent.verticalCenter

                                        settings: root.settings

                                        source: root.settings.settingsIconSource(navItem.modelData.icon)

                                        tintColor: root.settings.popupColors.common.text

                                        tintEnabled: true
                                    }

                                    Text {
                                        textFormat: Text.PlainText
                                        anchors.verticalCenter: parent.verticalCenter

                                        text: navItem.modelData.label

                                        color: root.settings.popupColors.common.text

                                        font.family: root.settings.fontFamily
                                        font.pixelSize: root.settings.textSize(11)
                                        font.weight:
                                            root.currentPage === navItem.modelData.id
                                            ? Font.Medium
                                            : Font.Normal
                                    }
                                }

                                // The open page is the one stop of the sidebar;
                                // the arrows go on from it.
                                KeyFocus {
                                    id: navKeys

                                    settings: root.settings
                                    role: Accessible.PageTab
                                    words: navItem.modelData.label
                                    gap: 0
                                    activeFocusOnTab: navKeys.open
                                    onStepped: by => {
                                        root.pageByKeys = true
                                        root.openPage(Catalog.neighbourPage(root.currentPage, by))
                                        root.pageByKeys = false
                                    }

                                    readonly property bool open: root.currentPage === navItem.modelData.id
                                    onOpenChanged: if (navKeys.open && root.pageByKeys) Qt.callLater(navKeys.forceActiveFocus)
                                }

                                HoverHandler {
                                    id: navHover
                                }

                                MouseArea {
                                    anchors.fill: parent

                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: root.openPage(navItem.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // Search results.
            Column {
                id: resultColumn

                width: sidebarFlick.width
                spacing: 2
                visible: root.searching

                Repeater {
                    model: root.results

                    delegate: Rectangle {
                        id: resultRow

                        required property var modelData
                        required property int index

                        objectName: "result-" + index

                        width: parent.width
                        height: 44

                        // Concentric with the sidebar surface (12 px in).
                        radius: root.settings.rowRadius(sidebarSurface.radius, sidebarFlick.x - sidebarSurface.x)

                        color:
                            root.resultIndex === index
                            ? root.settings.popupColors.common.accentContainer
                            : resultHover.hovered
                              ? root.settings.popupColors.common.hover
                              : "transparent"

                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter

                            spacing: 2

                            Text {
                                textFormat: Text.PlainText
                                width: parent.width
                                elide: Text.ElideRight

                                text: resultRow.modelData.title

                                color: root.settings.popupColors.common.text

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(11)
                                font.weight: Font.Medium
                            }

                            Text {
                                textFormat: Text.PlainText
                                width: parent.width
                                elide: Text.ElideRight

                                text: resultRow.modelData.pageLabel

                                color: root.settings.popupColors.common.secondaryText

                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(9)
                                font.weight: root.settings.normalFontWeight
                            }
                        }

                        HoverHandler {
                            id: resultHover
                        }

                        MouseArea {
                            anchors.fill: parent

                            cursorShape: Qt.PointingHandCursor

                            onClicked: root.openResult(resultRow.modelData)
                        }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    visible: root.results.length === 0

                    width: parent.width
                    leftPadding: 12
                    rightPadding: 8
                    topPadding: 8
                    wrapMode: Text.WordWrap

                    text: "No settings match \"" + root.query + "\"."

                    color: root.settings.popupColors.common.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }
            }
        }

        // The sidebar scrolls when there are more pages than fit.
        // Alpha mask (R57): dissolves into any background, unlike the old
        // painted strips of one surface colour.
        ScrollEdgeMask {
            id: sidebarFlickEdgeMask

            view: sidebarFlick
            fadeSize: 24
            strength: 0.92
        }

        // =================================
        // MAIN HEADER
        // =================================

        // Header bar, as in GNOME Settings: the page name centred over the
        // page, its one-line summary under it, and a thin line below.
        Text {
            id: pageTitle

            textFormat: Text.PlainText
            x: mainSurface.x + 52
            y: root.innerInset + 14
            width: mainSurface.width - 104

            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight

            text: root.currentPageInfo ? root.currentPageInfo.label : ""

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(15)
            font.weight: Font.Bold
        }

        Text {
            textFormat: Text.PlainText
            x: pageTitle.x
            y: pageTitle.y + pageTitle.implicitHeight + 3

            width: pageTitle.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight

            text: root.currentPageInfo ? root.currentPageInfo.subtitle : ""

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }

        Rectangle {
            x: mainSurface.x
            y: root.innerInset + 70
            width: mainSurface.width
            height: 1

            color: root.settings.popupColors.common.surfaceContainerHigh
        }

        // =================================
        // TABS
        // =================================

        SettingsTabBar {
            id: tabBar

            visible: root.pageTabs.length > 0

            x: root.mainContentX
            y: root.innerInset + 71 + 12
            width: mainSurface.width - root.settings.settingsPageInset * 2
            height: implicitHeight

            settings: root.settings
            tabs: root.pageTabs
            current: root.pageTab

            onPicked: id => root.showTab(id)
        }

        // =================================
        // PAGE VIEWPORT
        // =================================

        Flickable {
            id: pageFlick

            layer.enabled: pageFlickEdgeMask.active
            layer.effect: pageFlickEdgeMask.effect

            x: root.mainContentX
            y: root.innerInset + 71 + root.tabBarRoom

            width: mainSurface.width - root.settings.settingsPageInset * 2

            height: mainSurface.height - (y - mainSurface.y) - root.settings.settingsPageInset

            clip: true

            contentWidth: width
            contentHeight: pageLoader.height

            // The same room above the first group (card or heading) as below the last.
            topMargin: 16
            bottomMargin: 16

            boundsBehavior: Flickable.StopAtBounds

            // A click on empty page space ends typing in a text field, so
            // its text is kept without pressing Enter.
            MouseArea {
                width: pageFlick.width
                height: Math.max(pageFlick.height, pageLoader.height)

                onPressed: root.releaseTyping()
            }

            // GNOME-style cards behind the rows of the page.
            SettingsBoxedLists {
                id: boxedLists

                x: pageLoader.x
                width: pageLoader.width
                height: pageLoader.height

                settings: root.settings
                page: pageLoader.item
                padding: root.boxedPadding
            }

            Loader {
                id: pageLoader

                // Inset so the cards behind the rows give them a margin.
                x: root.boxedPadding
                width: pageFlick.width - root.boxedPadding * 2

                height: item ? item.implicitHeight : 0

                active: root.pageLive

                sourceComponent: root.pageComponents[root.currentPage] || appearancePage

                // A "moved" link on a page (SettingsMovedLink) opens the
                // option in its new home through this.
                function goTo(page, title, tab) {
                    root.openResult({ page: page, title: title, top: title === "", tab: tab })
                }

                // A page brings one of its rows into view.
                function showItem(item) {
                    const top = item.mapToItem(pageFlick.contentItem, 0, 0).y - 12
                    const last = Math.max(-pageFlick.topMargin, pageFlick.contentHeight + pageFlick.bottomMargin - pageFlick.height)

                    pageFlick.contentY = Math.max(-pageFlick.topMargin, Math.min(last, top))
                }

                // A page opens on the tab it was left on.
                onLoaded: {
                    const remembered = root.tabMemory[root.currentPage]
                    if (remembered && item && item.currentTab !== undefined && (item.tabs || []).some(t => t.id === remembered))
                        item.currentTab = remembered
                }
            }

            // Marks the setting a search result scrolled to, then fades.
            Rectangle {
                id: spot

                parent: pageLoader

                visible: opacity > 0
                opacity: 0
                radius: 10

                color: root.settings.popupColors.common.accentContainer

                SequentialAnimation {
                    id: flash

                    PropertyAction { target: spot; property: "opacity"; value: 0.55 }
                    PauseAnimation { duration: 700 }
                    NumberAnimation {
                        target: spot
                        property: "opacity"
                        to: 0
                        duration: root.settings.motion.global.motionEnabled ? 400 : 1
                    }
                }
            }
        }

        // =================================
        // SETTINGS PAGE EDGE FADE
        // =================================

        // Alpha mask (R57): dissolves into any background, unlike the old
        // painted strips of one surface colour.
        ScrollEdgeMask {
            id: pageFlickEdgeMask

            view: pageFlick
            fadeSize: 32
            strength: 0.92
        }
    }

    // =================================
    // PAGES
    // =================================

    readonly property var pageComponents: ({
        appearance: appearancePage,
        wallpaper: wallpaperPage,
        icons: iconsPage,
        island: islandPage,
        windows: windowsPage,
        windowlook: windowLookPage,
        windowmotion: windowMotionPage,
        workspaces: workspacesPage,
        windowrules: windowRulesPage,
        sound: soundPage,
        ringtones: ringtonesPage,
        display: displayPage,
        accessibility: accessibilityPage,
        notifications: notificationsPage,
        controlcentre: controlCentrePage,
        keyboard: keyboardPage,
        pointer: pointerPage,
        datetime: dateTimePage,
        wifi: wifiPage,
        bluetooth: bluetoothPage,
        network: networkPage,
        vpn: vpnPage,
        power: powerPage,
        lockscreen: lockScreenPage,
        weather: weatherPage,
        hyprland: hyprlandPage,
        config: configPage,
        updates: updatesPage,
        about: aboutPage
    })

    Component {
        id: appearancePage

        AppearancePage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    Component {
        id: islandPage

        IslandPage {
            settings: root.settings
            preferences: root.preferences
        }
    }


    Component {
        id: soundPage

        SoundPage {
            settings: root.settings
            levelsService: root.levelsService
            audioService: root.audioService
        }
    }

    Component {
        id: ringtonesPage

        RingtonesPage {
            settings: root.settings
            preferences: root.preferences
            sounds: root.soundManager
            alarms: root.alarmManager
        }
    }

    Component {
        id: wallpaperPage

        WallpaperPage {
            settings: root.settings
            preferences: root.preferences
            wallpaperManager: root.wallpaperManager
        }
    }

    Component {
        id: iconsPage

        IconsPage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    Component {
        id: displayPage

        DisplayPage {
            settings: root.settings
            preferences: root.preferences
            levelsService: root.levelsService
            displayManager: root.displayManager
            configDirectory: root.configDirectory
        }
    }

    Component {
        id: windowsPage

        WindowsPage {
            settings: root.settings
            inputOptionsManager: root.inputOptionsManager
            keybindingsManager: root.keybindingsManager
        }
    }

    Component {
        id: windowLookPage

        WindowLookPage {
            settings: root.settings
            preferences: root.preferences
            titleBarManager: root.titleBarManager
            inputOptionsManager: root.inputOptionsManager
        }
    }

    Component {
        id: windowMotionPage

        WindowMotionPage {
            settings: root.settings
            inputOptionsManager: root.inputOptionsManager
        }
    }

    Component {
        id: workspacesPage

        WorkspacesPage {
            settings: root.settings
            inputOptionsManager: root.inputOptionsManager
        }
    }

    Component {
        id: windowRulesPage

        WindowRulesPage {
            settings: root.settings
            inputOptionsManager: root.inputOptionsManager
        }
    }

    Component {
        id: accessibilityPage

        AccessibilityPage {
            settings: root.settings
            preferences: root.preferences
            inputOptionsManager: root.inputOptionsManager
            nightLight: root.nightLight
            audioService: root.audioService
        }
    }

    Component {
        id: notificationsPage

        NotificationsPage {
            settings: root.settings
            preferences: root.preferences
            notificationManager: root.notificationManager
        }
    }

    Component {
        id: wifiPage

        WifiPage {
            settings: root.settings
            preferences: root.preferences
            connectivityManager: root.connectivityManager
            detailsManager: root.networkDetailsManager
        }
    }

    Component {
        id: bluetoothPage

        BluetoothPage {
            settings: root.settings
            preferences: root.preferences
            connectivityManager: root.connectivityManager
        }
    }

    Component {
        id: networkPage

        NetworkPage {
            settings: root.settings
            connectivityManager: root.connectivityManager
            detailsManager: root.networkDetailsManager
        }
    }

    Component {
        id: vpnPage

        VpnPage {
            settings: root.settings
            detailsManager: root.networkDetailsManager
        }
    }

    Component {
        id: powerPage

        PowerPage {
            settings: root.settings
            powerManager: root.powerManager
            automation: root.powerAutomation
            preferences: root.preferences
        }
    }


    Component {
        id: controlCentrePage

        ControlCentrePage {
            settings: root.settings
            preferences: root.preferences
        }
    }

    Component {
        id: keyboardPage

        KeyboardPage {
            settings: root.settings
            preferences: root.preferences
            inputManager: root.inputManager
            languageManager: root.languageManager
            inputOptionsManager: root.inputOptionsManager
            keybindingsManager: root.keybindingsManager
            capabilities: root.capabilities
            configDirectory: root.configDirectory
        }
    }

    Component {
        id: pointerPage

        PointerPage {
            settings: root.settings
            inputOptionsManager: root.inputOptionsManager
            configDirectory: root.configDirectory
        }
    }

    Component {
        id: dateTimePage

        DateTimePage {
            settings: root.settings
            preferences: root.preferences
            timeDate: root.timeDateManager
        }
    }

    Component {
        id: weatherPage

        WeatherPage {
            settings: root.settings
            preferences: root.preferences
            weatherManager: root.weatherManager
        }
    }

    Component {
        id: hyprlandPage

        HyprlandPage {
            settings: root.settings
            manager: root.hyprlandConfig
        }
    }

    Component {
        id: configPage

        ConfigPage {
            settings: root.settings
            configManager: root.configManager
            configDirectory: root.configDirectory

            onImportRequested: root.importRequested()
        }
    }

    Component {
        id: lockScreenPage

        LockScreenPage {
            settings: root.settings
            preferences: root.preferences
            keybindingsManager: root.keybindingsManager
            lockScreenManager: root.lockScreenManager
        }
    }

    Component {
        id: updatesPage

        UpdatesPage {
            settings: root.settings
            preferences: root.preferences
            updateManager: root.updateManager
        }
    }

    Component {
        id: aboutPage

        AboutPage {
            settings: root.settings
            systemInfo: root.systemInfo
            capabilities: root.capabilities
            appVersion: root.appVersion
            configDirectory: root.configDirectory
        }
    }
}
