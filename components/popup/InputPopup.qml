import QtQuick
import "../data/EmojiData.js" as EmojiData
import "../animations/containers"
import "input"

Item {
    id: root

    required property var settings
    required property var inputManager

    // Shared surface geometry.
    property real sharedSurfaceParentRadius: settings.inputPopupRadius

    property real sharedSurfaceSideInset: 0

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    // Full-width cards in the content area are concentric with the popup
    // surface: its radius less the content padding (floored at 4).
    readonly property real cardRadius: settings.nestedRadius(sharedSurfaceRadius, settings.inputPopupContentPadding)

    property bool active: false

    property string selectedTab: "keyboard"

    property string clipboardSearch: ""
    property string emojiSearch: ""
    property string selectedEmojiGroup: "All"

    property var recentEmojis: []

    // Keyboard layout picker
    property bool layoutPickerOpen: false
    property string layoutSearch: ""

    readonly property var addableLayouts: {
        const current = inputManager.configuredLayouts || []
        const query = layoutSearch.trim().toLowerCase()

        return inputManager.availableLayouts.filter(layout => {
            const notAdded = !current.includes(layout.code)

            const matches = !query || layout.name.toLowerCase().includes(query) || layout.code.includes(query)

            return notAdded && matches
        })
    }

    readonly property var groups: ["All"].concat(EmojiData.groups)

    readonly property int emojiCount: EmojiData.emojis.length

    readonly property var filteredClipboardItems: {
        const items = inputManager.clipboardItems || []
        const query = clipboardSearch.trim().toLowerCase()

        if (!query)
            return items

        return items.filter(item =>
            String(item.preview || "")
                .toLowerCase()
                .includes(query)
            || String(item.mime || "")
                .toLowerCase()
                .includes(query)
        )
    }

    readonly property var filteredEmojis: {
        const query = emojiSearch.trim().toLowerCase()

        return EmojiData.emojis.filter(item => {
            const groupMatches = selectedEmojiGroup === "All" || item.group === selectedEmojiGroup

            const searchMatches = !query || item.name.toLowerCase().includes(query) || item.emoji.includes(query)

            return groupMatches && searchMatches
        })
    }

    implicitWidth: settings.inputPopupWidth
    implicitHeight: settings.inputPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // HELPERS
    // =================================

    function selectTab(tab) {

        // Close the nested layout picker first.
        layoutPickerOpen = false

        // Switch to the selected navigation page.
        selectedTab = tab

        if (tab === "clipboard")
            inputManager.refreshClipboard()

        if (tab === "keyboard")
            inputManager.refreshKeyboardState()
    }

    function copyEmoji(value) {
        if (!value)
            return

        inputManager.copyText(value)

        let updated = [value].concat(recentEmojis.filter(item => item !== value))

        recentEmojis = updated.slice(0, 12)
    }
    
    function focusCurrentSearch() {
        Qt.callLater(() => {

            if (!root.active)
                return

            if (root.layoutPickerOpen) {

                layoutPicker.focusSearch()

            } else if (root.selectedTab === "clipboard") {

                clipboardPage.focusSearch()

            } else if (root.selectedTab === "emoji") {

                emojiPage.focusSearch()
            }
        })
    }
    // =================================
    // ACTIVATION
    // =================================

    onActiveChanged: {

        if (!root.active)
            return

        // It opens on the tab from before, without the searches (R75).
        root.layoutPickerOpen = false
        root.layoutSearch = ""
        root.clipboardSearch = ""
        root.emojiSearch = ""

        if (root.selectedTab === "keyboard")
            root.inputManager.refreshKeyboardState()

        if (root.selectedTab === "clipboard")
            root.inputManager.refreshClipboard()

        root.focusCurrentSearch()
    }

    // =================================
    // INPUT POPUP MOTION
    // =================================

    MotionReveal {

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "input-popup"
        
        // =================================
        // SIDEBAR NAVIGATION
        // =================================

        InputNavigation {
            id: sidebar

            width: root.settings.inputPopupSidebarWidth

            height: root.height

            settings: root.settings

            sharedSurfaceRadius: root.sharedSurfaceRadius

            selectedTab: root.selectedTab

            onTabSelected: function(tab) {
                root.selectTab(tab)
            }
        }

        // =================================
        // MAIN CONTENT AREA
        // =================================

        Item {
            id: content

            x: sidebar.width
                + root.settings.inputPopupContentPadding

            y: root.settings.inputPopupContentPadding

            width: Math.max(0, parent.width - x - root.settings.inputPopupContentPadding)

            height: Math.max(0, parent.height - root.settings.inputPopupContentPadding * 2)

            clip: true

            // =================================
            // KEYBOARD INPUT PAGE
            // =================================

            KeyboardPage {

                anchors.fill: parent

                controller: root
            }

            // =================================
            // CLIPBOARD PAGE
            // =================================

            ClipboardPage {
                id: clipboardPage

                anchors.fill: parent

                controller: root
            }

        // =================================
        // EMOJI PAGE
        // =================================

        EmojiPage {
            id: emojiPage

            anchors.fill: parent

            controller: root
        }
    
    // =================================
    // KEYBOARD LAYOUT PICKER
    // =================================

    KeyboardLayoutPicker {
        id: layoutPicker

        anchors.fill: parent

        controller: root
    }
        }   
    }

    
}
