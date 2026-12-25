import QtQuick
import ".."
import "../../data/XkbRegistry.js" as XkbRegistry
import "../../data/Locales.js" as Locales
import "../../data/Fcitx.js" as Fcitx
import "../../data/SpecialCharacters.js" as SpecialCharacters

// Settings > Keyboard: the system's language centre.
//  - Input languages: the keyboard layouts (and their variants), a picture of
//    what every key types, and a search over every layout the system knows.
//  - Input methods: fcitx5, for languages typed through a converter.
//  - System language and region: the language of apps and the formats of
//    dates, numbers and money (localectl).
//  - Layout tools, Typing, Typing helpers (Compose, special characters,
//    spell checking) and the Shortcuts that open the Island's popups.
// Layouts come from InputManager, typing options from InputOptionsManager,
// the system side from LanguageManager, shortcuts from KeybindingsManager.
Column {
    id: root

    required property var settings

    // Each service may be null when the window runs without it; that part
    // then shows a short note instead of controls.
    property var preferences: null
    property var inputManager: null
    property var inputOptionsManager: null
    property var languageManager: null
    // Which programs are installed (CapabilityManager), or null.
    property var capabilities: null
    property var keybindingsManager: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "layouts", label: "Layouts" }, { id: "methods", label: "Input methods" }, { id: "language", label: "Language & region" }, { id: "typing", label: "Typing" }, { id: "practice", label: "Test & practice" }, { id: "shortcuts", label: "Shortcuts" }]
    property string currentTab: "layouts"

    readonly property var colors: root.settings.popupColors.common

    readonly property bool hasLayouts: root.inputManager !== null
    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property bool hasLanguage: root.languageManager !== null
    readonly property bool hasPreferences: root.preferences !== null
    readonly property var effective:
        root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var layouts: root.hasLayouts ? root.inputManager.configuredLayouts : []
    readonly property bool layoutsBusy: root.hasLayouts && root.inputManager.layoutConfigBusy === true

    // Every layout and variant of the system (empty until the rules file is
    // read; then the search replaces the short dropdown).
    readonly property var xkbEntries: root.hasLayouts ? root.inputManager.xkbEntries : []
    readonly property bool hasCatalogue: root.xkbEntries.length > 0

    // Layouts that can still be added from the short built-in list.
    readonly property var addable: {
        if (!root.hasLayouts)
            return []

        return root.inputManager.availableLayouts.filter(item => root.layouts.indexOf(item.code) < 0)
    }

    // The layout in the picture: one of the list, or a search result being
    // tried ("" = the one in use).
    property string pickedSpec: ""
    property string trialSpec: ""
    property string trialLabel: ""
    readonly property string activeSpec:
        root.hasLayouts && root.inputManager.activeLayoutIndex >= 0
        ? root.layouts[root.inputManager.activeLayoutIndex] : (root.layouts[0] || "us")
    readonly property string pictureSpec:
        root.trialSpec !== "" ? root.trialSpec
        : root.layouts.indexOf(root.pickedSpec) >= 0 ? root.pickedSpec
        : root.activeSpec
    readonly property string pictureName:
        root.trialSpec !== "" ? root.trialLabel
        : root.hasLayouts ? root.inputManager.layoutTitle(root.pictureSpec) : root.pictureSpec

    // The variants of the layout in the picture, when it is one of the list.
    readonly property var pictureVariants:
        root.hasCatalogue && root.trialSpec === ""
        ? XkbRegistry.variantsOf(root.xkbEntries, XkbRegistry.splitSpec(root.pictureSpec).layout) : []

    // The options this page owns (for its reset button).
    readonly property var ownedOptions: ["numlock", "capsLock", "altWinKeys", "ctrlKeys", "composeKey", "layoutSwitch"]

    // The locale names for the format previews ("id_ID.UTF-8" -> "id_ID").
    function qtLocaleName(name) {
        const p = Locales.parts(name || "")
        return p.language !== "" ? p.language + (p.territory !== "" ? "_" + p.territory : "") : "C"
    }

    readonly property var systemLocale: root.hasLanguage ? root.languageManager.locale : ({})
    readonly property string formatsLocale: root.systemLocale.LC_TIME || root.systemLocale.LANG || ""
    readonly property var previewLocale: Qt.locale(root.qtLocaleName(root.formatsLocale))
    readonly property var localeOptions: root.hasLanguage ? Locales.options(root.languageManager.locales) : []

    // The languages of the layouts in the list ("German"), for the spell
    // checking note.
    readonly property var layoutLanguages: {
        const names = []
        for (const spec of root.layouts) {
            const entry = root.xkbEntries.find(e => e.spec === spec)
            for (const name of (entry ? entry.languages : []))
                if (names.indexOf(name) < 0)
                    names.push(name)
        }
        return names
    }

    readonly property var fcitxNames: root.hasLanguage ? root.languageManager.fcitxItems.map(e => e.name) : []
    function fcitxMethod(name) {
        const list = root.hasLanguage ? root.languageManager.fcitxMethods : []
        return list.find(e => e.name === name) || null
    }

    // Copies a character picked in the keyboard picture or the picker.
    function copyCharacter(text) {
        if (root.hasLayouts && text !== "")
            root.inputManager.copyText(text)
    }

    Component.onCompleted: {
        if (root.hasLayouts)
            root.inputManager.loadCatalogue()
        // Every time: something can have been installed since (R75).
        if (root.hasLanguage) {
            root.languageManager.refreshLocale()
            root.languageManager.refreshFcitx()
            root.languageManager.refreshDictionaries()
        }
    }

    // =================================
    // INPUT LANGUAGES
    // =================================

    SettingsTabPane {
        tab: "layouts"

        SettingsSection {
            settings: root.settings
            heading: "Input languages"
            description: "The keyboard layouts you type with. The first one is the one the keyboard starts with; drag a layout by its grip, or use the arrows, to change the order."
            icon: "language"
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasLayouts
            text: "Keyboard layouts are not available in this window."
        }

        // Drag a layout by its grip, or use the arrows, to change the order.
        SettingsReorderList {
            visible: root.hasLayouts && root.layouts.length > 0
            settings: root.settings
            width: root.width

            busy: root.layoutsBusy

            items: root.layouts.map((code, index) => {
                const notes = []

                if (index === 0)
                    notes.push("Starts with the keyboard")

                if (code === root.layouts[root.inputManager.activeLayoutIndex])
                    notes.push("In use now")

                const entry = root.xkbEntries.find(e => e.spec === code)
                if (entry && entry.languages.length > 0)
                    notes.push(entry.languages.join(", "))

                return {
                    key: code,
                    title: root.inputManager.layoutTitle(code),
                    subtitle: notes.join(" · "),
                    icon: "keyboard"
                }
            })

            onMoveRequested: (code, toIndex) =>
                root.inputManager.moveKeyboardLayoutTo(code, toIndex)
            onRemoveRequested: code =>
                root.inputManager.removeKeyboardLayout(code)
        }

        // The keyboard picture, with a chip for each layout of the list.
        Item {

            visible: root.hasLayouts && root.layouts.length > 0
            width: parent.width
            // The same air above and below as the other rows of a card.
            height: pictureColumn.implicitHeight + 16

            // For tests.
            readonly property alias preview: preview

            Column {
                id: pictureColumn

                y: 8
                width: parent.width
                spacing: 10

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: root.layouts

                        SettingsPill {
                            required property string modelData

                            settings: root.settings
                            label: root.inputManager ? root.inputManager.layoutTitle(modelData) : modelData
                            icon: "keyboard"
                            selected: root.trialSpec === "" && root.pictureSpec === modelData

                            onClicked: {
                                root.trialSpec = ""
                                root.pickedSpec = modelData
                            }
                        }
                    }

                    SettingsPill {
                        visible: root.trialSpec !== ""
                        settings: root.settings
                        label: "Trying: " + root.trialLabel + "  ✕"
                        icon: "eye"
                        selected: true

                        onClicked: root.trialSpec = ""
                    }
                }

                KeyboardPreview {
                    id: preview

                    width: parent.width
                    settings: root.settings
                    languageManager: root.languageManager
                    spec: root.pictureSpec
                    layoutName: root.pictureName

                    onCharacterPicked: text => root.copyCharacter(text)
                }
            }
        }

        // Every language has several layouts: pick the one for the layout in
        // the picture (QWERTY or AZERTY, phonetic, without accent keys…).
        SettingsDropdown {
            visible: root.hasLayouts && root.pictureVariants.length > 1
            settings: root.settings

            title: "Layout variant"
            description: "The variants of " + (root.hasLayouts ? root.inputManager.layoutTitle(XkbRegistry.splitSpec(root.pictureSpec).layout) : "") + ". Picking one replaces the layout in the list."
            icon: "layouts"
            placeholder: "Choose a variant"

            enabled: !root.layoutsBusy

            options: root.pictureVariants.map(e => ({ value: e.spec, label: e.label }))
            value: root.pictureSpec

            onValueEdited: spec => {
                const from = root.pictureSpec
                if (root.inputManager.replaceKeyboardLayout(from, spec))
                    root.pickedSpec = spec
            }
        }

        Text {
            visible: root.hasCatalogue

            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: "Add an input language"

            color: root.colors.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(13)
            font.weight: Font.DemiBold
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasCatalogue
            text: "Every language has several layouts (QWERTY or AZERTY, phonetic, Dvorak, without accent keys…). Search all "
                + root.xkbEntries.length + " layouts by language, country or name; click one to try it in the picture above, then add it."
        }

        LayoutBrowser {

            visible: root.hasCatalogue
            settings: root.settings
            width: root.width

            entries: root.xkbEntries
            configured: root.layouts
            previewSpec: root.trialSpec
            busy: root.layoutsBusy

            onPreviewRequested: (spec, label) => {
                if (root.layouts.indexOf(spec) >= 0) {
                    root.trialSpec = ""
                    root.pickedSpec = spec
                } else {
                    root.trialLabel = label
                    root.trialSpec = spec
                }
            }
            onAddRequested: spec => {
                if (root.inputManager.addKeyboardLayout(spec)) {
                    root.trialSpec = ""
                    root.pickedSpec = spec
                }
            }
        }

        // Without the system's list of layouts: a short built-in list. Picking
        // one adds it at the end of the list.
        SettingsDropdown {
            visible: root.hasLayouts && !root.hasCatalogue && root.addable.length > 0
            settings: root.settings

            // The same name as the search above it, which it stands in for.
            title: "Add an input language"
            description: "Pick a layout to add it at the end of the list."
            icon: "keyboard"
            placeholder: "Choose a layout"

            enabled: !root.layoutsBusy

            options: root.addable.map(item => ({ value: item.code, label: item.name }))
            value: ""

            onValueEdited: code => root.inputManager.addKeyboardLayout(code)
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasLayouts && root.inputManager.layoutUpdateMessage.length > 0
            text: root.hasLayouts ? root.inputManager.layoutUpdateMessage : ""
            color: root.colors.accent
        }

        // =================================
        // INPUT METHODS (fcitx5)
        // =================================
    }

    SettingsTabPane {
        tab: "methods"

        SettingsTabIntro {
            settings: root.settings
            text: "For languages typed through a converter, such as Chinese (Pinyin), Japanese (Mozc), Korean (Hangul) or Vietnamese (Unikey). fcitx5 does the converting; DynoShell manages its list here."
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasLanguage
            text: "Input methods are not available in this window."
        }

        SettingsInfoRow {
            visible: root.hasLanguage
            settings: root.settings

            label: "fcitx5"
            icon: "input-method"
            value: !root.hasLanguage ? ""
                : !root.languageManager.fcitxChecked ? "Checking…"
                : !root.languageManager.fcitxRunning ? "Not running"
                : Fcitx.stateLabel(root.languageManager.fcitxState)
                  + (root.languageManager.fcitxCurrent !== ""
                     ? " · " + ((root.fcitxMethod(root.languageManager.fcitxCurrent) || { label: root.languageManager.fcitxCurrent }).label)
                     : "")
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasLanguage && root.languageManager.fcitxChecked && !root.languageManager.fcitxRunning
            text: "To use input methods, install fcitx5 and the engines you need (for example fcitx5-chinese-addons, fcitx5-mozc, fcitx5-hangul or fcitx5-unikey) with your package manager, then start it here. To start it with Hyprland, add fcitx5 -d to your autostart."
        }

        SettingsButton {
            visible: root.hasLanguage && root.languageManager.fcitxChecked && !root.languageManager.fcitxRunning
            settings: root.settings

            label: "Start fcitx5"
            icon: "power"
            prominent: true

            onClicked: root.languageManager.startFcitx()
        }

        SettingsReorderList {
            visible: root.hasLanguage && root.languageManager.fcitxRunning && root.languageManager.fcitxItems.length > 0
            settings: root.settings
            width: root.width

            busy: root.hasLanguage && root.languageManager.fcitxBusy

            items: !root.hasLanguage ? [] : root.languageManager.fcitxItems.map((item, index) => {
                const method = root.fcitxMethod(item.name)
                const notes = []
                if (index === 0)
                    notes.push("Used when typing starts")
                if (item.name === root.languageManager.fcitxCurrent)
                    notes.push("In use now")
                if (method && method.languageName !== "")
                    notes.push(method.languageName)
                return {
                    key: item.name,
                    title: method ? method.label : item.name,
                    subtitle: notes.join(" · "),
                    icon: method && method.keyboard ? "keyboard" : "input-method"
                }
            })

            onMoveRequested: (name, toIndex) => root.languageManager.fcitxMoveTo(name, toIndex)
            onRemoveRequested: name => root.languageManager.fcitxRemove(name)
        }

        SettingsDropdown {
            visible: root.hasLanguage && root.languageManager.fcitxRunning && options.length > 0
            settings: root.settings

            title: "Add an input method"
            description: "The input methods fcitx5 has installed. Type to jump to one."
            icon: "input-method"
            placeholder: "Choose an input method"

            enabled: root.hasLanguage && !root.languageManager.fcitxBusy

            options: !root.hasLanguage ? []
                : Fcitx.search(root.languageManager.fcitxMethods, "", root.fcitxNames, false)
                    .map(e => ({ value: e.name, label: e.languageName !== "" && e.languageName !== e.label ? e.label + " (" + e.languageName + ")" : e.label }))
            value: ""

            onValueEdited: name => root.languageManager.fcitxAdd(name)
        }

        Flow {
            visible: root.hasLanguage && root.languageManager.fcitxRunning
            width: parent.width
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: root.hasLanguage && root.languageManager.fcitxState === 2 ? "Turn input method off" : "Turn input method on"
                icon: "swap"
                onClicked: root.languageManager.fcitxToggle()
            }

            SettingsButton {
                settings: root.settings
                label: "fcitx5 settings"
                icon: "system"
                onClicked: root.languageManager.fcitxConfigure()
            }

            SettingsButton {
                settings: root.settings
                label: "Check again"
                icon: "reset"
                onClicked: root.languageManager.refreshFcitx()
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasLanguage && root.languageManager.fcitxMessage.length > 0
            text: root.hasLanguage ? root.languageManager.fcitxMessage : ""
            color: root.colors.accent
        }

        // =================================
        // SYSTEM LANGUAGE AND REGION
        // =================================
    }

    SettingsTabPane {
        tab: "language"

        SettingsSection {
            settings: root.settings
            heading: "System language and region"
            description: "The language apps use and how they write dates, numbers and money, for every user of this computer. Changing them asks for an administrator password; apps show the change after you log out and back in."
            icon: "globe"
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasLanguage || (root.languageManager.localeLoaded && !root.languageManager.localeAvailable)
            text: !root.hasLanguage ? "The system language is not available in this window."
                : root.languageManager.localeMessage
        }

        SettingsDropdown {
            visible: root.hasLanguage && root.languageManager.localeAvailable && root.localeOptions.length > 0
            settings: root.settings

            title: "System language"
            description: "The language of menus and messages in apps. Only the languages installed on this computer are listed."
            icon: "language"
            placeholder: root.systemLocale.LANG || "Choose a language"

            enabled: root.hasLanguage && !root.languageManager.localeBusy

            options: root.localeOptions
            value: root.systemLocale.LANG || ""

            onValueEdited: name => root.languageManager.setLocale({ LANG: name })
        }

        SettingsDropdown {
            visible: root.hasLanguage && root.languageManager.localeAvailable && root.localeOptions.length > 0
            settings: root.settings

            title: "Formats"
            description: "How dates, times, numbers, money, measurements and paper sizes are written. They can follow another region than the language."
            icon: "region"
            placeholder: root.formatsLocale || "Same as the language"

            enabled: root.hasLanguage && !root.languageManager.localeBusy

            options: root.localeOptions
            value: root.formatsLocale

            onValueEdited: name => {
                const changes = {}
                for (const key of Locales.FORMAT_KEYS)
                    changes[key] = name
                root.languageManager.setLocale(changes)
            }
        }

        // What the formats look like.
        Column {
            visible: root.hasLanguage && root.languageManager.localeAvailable
            width: parent.width

            SettingsInfoRow {
                settings: root.settings
                label: "Date"
                icon: "calendar"
                value: new Date().toLocaleDateString(root.previewLocale, Locale.LongFormat)
            }

            SettingsInfoRow {
                settings: root.settings
                label: "Time"
                icon: "clock"
                value: new Date().toLocaleTimeString(root.previewLocale, Locale.ShortFormat)
            }

            SettingsInfoRow {
                settings: root.settings
                label: "Numbers"
                icon: "text"
                value: Number(1234567.89).toLocaleString(root.previewLocale, "f", 2)
            }

            SettingsInfoRow {
                settings: root.settings
                label: "Money"
                icon: "symbols"
                value: Number(1234.5).toLocaleCurrencyString(root.previewLocale)
            }

            SettingsInfoRow {
                settings: root.settings
                label: "Measurements"
                icon: "size"
                value: root.previewLocale.measurementSystem === Locale.MetricSystem ? "Metric (cm, kg, °C)" : "Imperial (in, lb, °F)"
            }

            SettingsInfoRow {
                settings: root.settings
                label: "First day of the week"
                icon: "calendar"
                value: root.previewLocale.standaloneDayName(root.previewLocale.firstDayOfWeek, Locale.LongFormat)
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasLanguage && root.languageManager.localeAvailable && root.languageManager.localeMessage.length > 0
            text: root.hasLanguage ? root.languageManager.localeMessage : ""
            color: root.colors.accent
        }

        // =================================
        // LAYOUT TOOLS
        // =================================
    }

    SettingsTabPane {
        tab: "typing"

        SettingsSection {
            settings: root.settings
            heading: "Layout tools"
            description: "How the layout is switched and shown."
            icon: "layouts"
        }

        SettingsChoice {
            visible: root.hasOptions
            settings: root.settings

            title: "Switch layout with"
            icon: "swap"
            options: [
                { value: "off", label: "No shortcut" },
                { value: "altshift", label: "Alt + Shift" },
                { value: "ctrlshift", label: "Ctrl + Shift" },
                { value: "winspace", label: "Super + Space" },
                { value: "caps", label: "Caps Lock" }
            ]
            value: root.effective.layoutSwitch || "off"

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("layoutSwitch", nextValue)
        }

        SettingsToggle {
            visible: root.hasPreferences
            settings: root.settings

            title: "Remember the layout for each window"
            icon: "layers"
            description: "Each window keeps the layout you last typed in it: chat in one language, code in another."

            value: root.hasPreferences && root.preferences.keyboardLayoutPerWindow === true

            onValueEdited: nextValue => root.preferences.keyboardLayoutPerWindow = nextValue
        }

        SettingsChoice {
            visible: root.hasPreferences
            settings: root.settings

            title: "Layout on the Island"
            icon: "island"
            options: [
                { value: "both", label: "Icon and code" },
                { value: "code", label: "Code" },
                { value: "icon", label: "Icon" }
            ]
            value: root.hasPreferences ? root.preferences.keyboardIndicatorStyle : "both"

            onValueEdited: nextValue => root.preferences.keyboardIndicatorStyle = nextValue
        }

        SettingsInfoRow {
            visible: root.hasLayouts
            settings: root.settings

            label: "Layout in use"
            icon: "keyboard"
            value: root.hasLayouts ? root.inputManager.activeLayoutLabel : ""
        }

        // =================================
        // TYPING
        // =================================

        SettingsSection {
            settings: root.settings
            heading: "Typing"
            icon: "text"
            description: "Only what you change here is sent to Hyprland. Everything else stays as " + (root.settings.hyprlandOurs ? "Hyprland has it." : "your hyprland.lua says.")
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Key repeat rate and delay"
            verb: "have moved to"
            page: "accessibility"
            tab: "typing"
            target: "Repeat rate"
        }

        SettingsTextField {
            settings: root.settings

            title: "Try your keyboard"
            icon: "keyboard"
            description: "Type here to test the layout, the repeat speed and accent keys. Nothing is saved."
            placeholder: "Type something…"
            maximumLength: 200
            draft: true

            value: ""
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Num Lock at start"
            icon: "keyboard"
            description: "Turn Num Lock on when the keyboard starts."

            value: root.effective.numlock === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("numlock", nextValue)
        }

        // =================================
        // REMAP KEYS (R53: more XKB options)
        // =================================

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Remap keys"
            icon: "key"
            description: "Built into the keyboard system: works in every app, with every layout."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsChoice {
                settings: root.settings

                title: "Caps Lock key"
                icon: "keyboard"
                options: [
                    { value: "normal", label: "Caps Lock" },
                    { value: "escape", label: "Escape" },
                    { value: "swapescape", label: "Swap with Escape" },
                    { value: "ctrl", label: "Ctrl" },
                    { value: "backspace", label: "Backspace" },
                    { value: "off", label: "Nothing" }
                ]
                value: root.effective.capsLock || "normal"

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("capsLock", nextValue)
            }

            SettingsChoice {
                settings: root.settings

                title: "Alt and Super keys"
                icon: "keyboard"
                description: "Swap them for a Mac keyboard, where the Command key sits next to the space bar."
                options: [
                    { value: "normal", label: "As printed" },
                    { value: "swap", label: "Swap Alt and Super" },
                    { value: "ctrlwin", label: "Super acts as Ctrl" }
                ]
                value: root.effective.altWinKeys || "normal"

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("altWinKeys", nextValue)
            }

            SettingsChoice {
                settings: root.settings

                title: "Ctrl keys"
                icon: "keyboard"
                options: [
                    { value: "normal", label: "As printed" },
                    { value: "swapcaps", label: "Swap Ctrl and Caps Lock" },
                    { value: "swapalt", label: "Swap left Alt and left Ctrl" }
                ]
                value: root.effective.ctrlKeys || "normal"

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("ctrlKeys", nextValue)
            }
        }

        // =================================
        // TYPING HELPERS
        // =================================

        SettingsSection {
            settings: root.settings
            heading: "Typing helpers"
            icon: "compose"
            description: "Ways to type characters your layout does not have."
        }

        SettingsChoice {
            visible: root.hasOptions
            settings: root.settings

            title: "Compose key"
            icon: "compose"
            options: [
                { value: "off", label: "Off" },
                { value: "ralt", label: "Right Alt" },
                { value: "menu", label: "Menu key" },
                { value: "rctrl", label: "Right Ctrl" }
            ]
            value: root.effective.composeKey || "off"

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("composeKey", nextValue)
        }

        // What Compose does: press it, let go, then type the keys.
        Column {

            width: parent.width
            spacing: 8

            SettingsHint {
                settings: root.settings
                text: (root.effective.composeKey || "off") === "off"
                    ? "With a Compose key, press it, let go, then type two keys to make a character. For example:"
                    : "Press Compose, let go, then type the keys:"
            }

            Flow {
                width: parent.width
                spacing: 6

                Repeater {
                    model: SpecialCharacters.COMPOSE_EXAMPLES

                    Rectangle {
                        required property var modelData

                        width: exampleRow.implicitWidth + 16
                        height: 28
                        radius: 8
                        color: root.colors.surfaceContainerHigh

                        Row {
                            id: exampleRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: modelData.keys

                                Rectangle {
                                    required property string modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(18, keyLabel.implicitWidth + 8)
                                    height: 18
                                    radius: 4
                                    color: root.colors.surface
                                    border.width: 1
                                    border.color: root.colors.outlineVariant

                                    Text {
                                        id: keyLabel
                                        anchors.centerIn: parent
                                        textFormat: Text.PlainText
                                        text: modelData
                                        color: root.colors.text
                                        font.family: root.settings.fontFamily
                                        font.pixelSize: root.settings.textSize(10)
                                        font.weight: root.settings.normalFontWeight
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: "→ " + modelData.result
                                color: root.colors.accent
                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(12)
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }

        // A card with every hard-to-type character, to copy.
        Item {
            width: parent.width
            height: picker.implicitHeight + 16

            CharacterPicker {
                id: picker

                y: 8
                width: parent.width
                settings: root.settings
                title: "Special characters"

                onCharacterPicked: text => root.copyCharacter(text)
            }
        }

        SettingsInfoRow {
            visible: root.hasLanguage
            settings: root.settings

            label: "Spell checking"
            icon: "spellcheck"
            value: !root.hasLanguage || !root.languageManager.dictionariesLoaded ? "Checking…"
                : root.languageManager.dictionaries.length === 0 ? "No dictionaries installed"
                : root.languageManager.dictionaries.map(d => d.label).join(", ")
        }

        SettingsHint {
            settings: root.settings
            readonly property var missing: root.hasLanguage && root.languageManager.dictionariesLoaded
                ? Locales.languagesWithoutDictionary(root.layoutLanguages, root.languageManager.dictionaries) : []
            visible: missing.length > 0
            text: "Apps such as browsers and office suites check spelling with hunspell dictionaries. None is installed for "
                + missing.join(", ") + "; install the hunspell package for it (for example hunspell-de for German) with your package manager."
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasOptions && root.inputOptionsManager.status.length > 0
            text: root.hasOptions ? root.inputOptionsManager.status : ""
            color: root.hasOptions && root.inputOptionsManager.statusIsError ? root.colors.error : root.colors.accent
        }

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Reset typing options"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.ownedOptions)
        }

        SettingsHint {
            settings: root.settings
            size: 10
            text: root.settings.hyprlandOurs ? "Layouts and typing options are applied at once, and Hyprland loads them itself, also when DynoShell does not run."
                : "Layouts and typing options are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add these two lines to hyprland.lua (pcall keeps a missing file from breaking the config):\n\npcall(dofile, \"" + root.configDirectory + "/input.lua\")\npcall(dofile, \"" + root.configDirectory + "/input-options.lua\")"
        }

        // =================================
        // SHORTCUTS
        // =================================
    }

    // R53: a key tester and a typing speed test.
    SettingsTabPane {
        tab: "practice"

        SettingsSection {
            settings: root.settings
            heading: "Press any key"
            icon: "keyboard"
            description: "Click the picture and press keys: each key lights while held and keeps an outline once it works."
        }

        KeyTester {
            settings: root.settings
        }

        SettingsSection {
            settings: root.settings
            heading: "How fast do you type?"
            icon: "text"
            description: "Type the English words as fast and as right as you can. The last 20 results are kept."
        }

        TypingSpeedTest {
            settings: root.settings
            preferences: root.preferences
        }
    }

    SettingsTabPane {
        tab: "shortcuts"

        SettingsSection {
            visible: root.keybindingsManager !== null
            settings: root.settings
            heading: "All shortcuts at a glance"
            icon: "keyboard"
            description: "Every shortcut in one place: DynoShell's own and the ones in your Hyprland config."
        }

        ShortcutCheatSheet {
            visible: root.keybindingsManager !== null
            settings: root.settings
            keybindingsManager: root.keybindingsManager
        }

        SettingsHint {
            settings: root.settings
            visible: root.keybindingsManager === null
            text: "Shortcuts are not available in this window."
        }

        Loader {

            width: parent.width
            active: root.keybindingsManager !== null

            sourceComponent: KeybindingsPage {
                settings: root.settings
                keybindingsManager: root.keybindingsManager
                configDirectory: root.configDirectory
                capabilities: root.capabilities
            }
        }
    }
}
