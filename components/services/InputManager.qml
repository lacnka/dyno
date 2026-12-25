import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../data/ClipboardRecording.js" as ClipboardRecording
import "../data/Keybindings.js" as Keybindings
import "../data/HyprEval.js" as HyprEval
import "../data/InputSettings.js" as InputSettings
import "../data/XkbRegistry.js" as XkbRegistry
import "../data/LayoutMemory.js" as LayoutMemory

Item {
    id: root

    width: 0
    height: 0
    visible: false

    required property var settings

    // DynoShell's config directory; the layout list is written there
    // (input.lua). Nothing in the user's Hyprland config is modified.
    property string configDirectory: ""

    // Clipboard history is recorded only while this is on (Settings).
    property bool clipboardRecordingEnabled: true

    // Each window keeps its own keyboard layout (Settings > Keyboard).
    property bool layoutPerWindow: false
    property var layoutMemory: LayoutMemory.empty()

    onLayoutPerWindowChanged: root.layoutMemory = LayoutMemory.reset(root.layoutMemory)
    onConfiguredLayoutsChanged: root.layoutMemory = LayoutMemory.reset(root.layoutMemory)

    // =================================
    // KEYBOARD STATE
    // =================================

    property string keyboardName: ""
    property string keyboardLayoutName: ""
    property string keyboardLayoutCode: "--"

    // The layouts Hyprland uses, first = the one it starts with. Each is a
    // spec: "de" or, with a variant, "de(nodeadkeys)".
    property var configuredLayouts: []

    // Every layout and variant this computer knows (xkeyboard-config's
    // rules file), read the first time something asks (loadCatalogue).
    property string catalogueFile: "/usr/share/X11/xkb/rules/evdev.xml"
    property var xkbLayouts: []
    readonly property var xkbEntries: XkbRegistry.entries(root.xkbLayouts)
    property bool catalogueRequested: false
    property bool catalogueFailed: false

    function loadCatalogue() {
        if (root.catalogueRequested)
            return
        root.catalogueRequested = true
        catalogueView.path = root.catalogueFile
    }

    property var catalogueView: FileView {
        id: catalogueView

        printErrors: false

        onLoaded: {
            root.xkbLayouts = XkbRegistry.parse(catalogueView.text())
            if (root.keyboardLayoutName !== "")
                root.keyboardLayoutCode = root.codeForKeymap(root.keyboardLayoutName)
            root.catalogueFailed = root.xkbLayouts.length === 0
            if (root.catalogueFailed)
                console.warn("[Input] No keyboard layouts in " + root.catalogueFile)
        }
        onLoadFailed: error => {
            root.catalogueFailed = true
            console.warn("[Input] Unable to read " + root.catalogueFile + ":", error)
        }
    }

    // A layout spec that may be added: a layout of the short built-in list
    // (always), or any layout and variant of the rules file once it is read.
    function isKnownSpec(spec) {
        const parts = XkbRegistry.splitSpec(spec)
        if (parts.layout === "")
            return false
        if (parts.variant === "" && root.availableLayouts.some(item => item.code === parts.layout))
            return true
        const layout = XkbRegistry.find(root.xkbLayouts, parts.layout)
        return layout !== null && (parts.variant === "" || layout.variants.some(v => v.name === parts.variant))
    }

    // "de(nodeadkeys)" as written in the list ("" when it is not a spec).
    function normalSpec(spec) {
        const parts = XkbRegistry.splitSpec(spec)
        return parts.layout === "" ? "" : XkbRegistry.joinSpec(parts.layout, parts.variant)
    }

    // =================================
    // AVAILABLE KEYBOARD LAYOUTS
    // =================================

    readonly property var availableLayouts: [
        { code: "us", name: "English (US)" },
        { code: "ara", name: "Arabic" },
        { code: "id", name: "Indonesian" },
        { code: "gb", name: "English (UK)" },
        { code: "de", name: "German" },
        { code: "fr", name: "French" },
        { code: "es", name: "Spanish" },
        { code: "it", name: "Italian" },
        { code: "tr", name: "Turkish" },
        { code: "ru", name: "Russian" },
        { code: "ua", name: "Ukrainian" },
        { code: "pl", name: "Polish" },
        { code: "cz", name: "Czech" },
        { code: "br", name: "Portuguese (Brazil)" },
        { code: "pt", name: "Portuguese" },
        { code: "jp", name: "Japanese" },
        { code: "kr", name: "Korean" },
        { code: "gr", name: "Greek" },
        { code: "il", name: "Hebrew" },
        { code: "ir", name: "Persian" },
        { code: "th", name: "Thai" },
        { code: "vn", name: "Vietnamese" },
        { code: "se", name: "Swedish" },
        { code: "no", name: "Norwegian" },
        { code: "dk", name: "Danish" },
        { code: "fi", name: "Finnish" },
        { code: "nl", name: "Dutch" },
        { code: "in", name: "Hindi" }
    ]

    property bool layoutConfigBusy: false
    property string layoutUpdateMessage: ""
    property string pendingLayoutDone: ""

    readonly property int activeLayoutIndex: {
        // Hyprland names the active keymap by its rules-file name.
        const byName = XkbRegistry.indexForKeymap(root.xkbLayouts, configuredLayouts, keyboardLayoutName)
        if (byName >= 0)
            return byName

        for (let i = 0; i < configuredLayouts.length; i++) {
            if (
                codeForLayout(configuredLayouts[i])
                === keyboardLayoutCode
            ) {
                return i
            }
        }

        return -1
    }

    readonly property string activeLayoutLabel:
        activeLayoutIndex >= 0
        ? layoutTitle(configuredLayouts[activeLayoutIndex])
        : keyboardLayoutName || "Unknown"

    function codeForLayout(layoutName) {
        const cleanName = String(layoutName || "")
            .replace(/\s*\([^)]*\)\s*$/, "")
            .trim()
            .toLowerCase()

        const xkbAliases = {
            us: "EN",
            ara: "AR",
            id: "ID",
            gb: "EN",
            de: "DE",
            fr: "FR",
            es: "ES",
            it: "IT",
            tr: "TR",
            ru: "RU",
            ua: "UA",
            pl: "PL",
            cz: "CZ",
            br: "BR",
            pt: "PT",
            jp: "JP",
            kr: "KO",
            gr: "GR",
            il: "HE",
            ir: "FA",
            th: "TH",
            vn: "VN",
            se: "SV",
            no: "NO",
            dk: "DA",
            fi: "FI",
            nl: "NL",
            in: "HI"
        }

        if (xkbAliases[cleanName])
            return xkbAliases[cleanName]

        const aliases = root.settings.keyboardLayoutCodes

        if (aliases[cleanName])
            return aliases[cleanName]

        const letters = cleanName.replace(/[^a-z]/g, "")

        return letters.length >= 2
            ? letters.slice(0, 2).toUpperCase()
            : "--"
    }

    function layoutTitle(layout) {
        const parts = XkbRegistry.splitSpec(layout)

        if (XkbRegistry.find(root.xkbLayouts, parts.layout))
            return XkbRegistry.specLabel(root.xkbLayouts, layout)

        const entry = availableLayouts.find(item => item.code === parts.layout)

        if (entry)
            return parts.variant ? entry.name + " (" + parts.variant + ")" : entry.name

        return String(layout).toUpperCase()
    }

    // The Island's short code for the active keymap name: from the rules
    // file when it knows the name, else from the name itself.
    function codeForKeymap(name) {
        const code = XkbRegistry.shortCode(root.xkbLayouts, XkbRegistry.specForKeymap(root.xkbLayouts, name))
        return code !== "" ? code : codeForLayout(name)
    }

    function parseKeyboardDevices(output) {
        try {
            const data = JSON.parse(output)
            const keyboards = data.keyboards || []

            let mainKeyboard = keyboards.find(keyboard => keyboard.main)

            if (!mainKeyboard && keyboards.length > 0)
                mainKeyboard = keyboards[0]

            const keymaps = {}
            for (const keyboard of keyboards)
                keymaps[keyboard.name] = keyboard.active_keymap || ""
            root.keymaps = keymaps

            if (!mainKeyboard)
                return

            keyboardName = mainKeyboard.name || ""

            keyboardLayoutName = mainKeyboard.active_keymap || mainKeyboard.layout || ""

            keyboardLayoutCode = codeForKeymap(keyboardLayoutName)

        } catch (error) {
            root.readLater("Keyboard detection failed", error)
        }
    }

    // The layout each keyboard has, by its name.
    property var keymaps: ({})

    // Another keyboard than the one shown sends its layout: also at a reload, or
    // when it is connected. Only a real change is somebody who switched it, and
    // then types on it (R75). The virtual ones belong to programs.
    function switchedOn(keyboard, keymap) {
        const known = root.keymaps[keyboard]
        const next = Object.assign({}, root.keymaps)
        next[keyboard] = keymap
        root.keymaps = next
        return known !== undefined && known !== keymap && !/virtual/i.test(keyboard)
    }

    // Hyprland says nothing while it is very busy (at a login): asked again, a
    // few times. Until it has answered no layout is changed.
    property int readTries: 0

    function readLater(what, error) {
        if (root.readTries >= 5) {
            console.warn("[Input] " + what + ":", error)
            return
        }

        if (!readAgain.running) {
            root.readTries++
            readAgain.restart()
        }
    }

    Timer {
        id: readAgain

        interval: 400 * root.readTries
        onTriggered: root.readState()
    }

    // kb_layout's answer; kb_variant is read next, then both become specs.
    property string pendingLayoutOption: ""

    function parseConfiguredLayouts(output) {
        try {
            const data = JSON.parse(output)
            root.pendingLayoutOption = String(data.str || "")

            if (!keyboardVariantsQuery.running)
                keyboardVariantsQuery.running = true

        } catch (error) {
            root.readLater("Layout configuration failed", error)
        }
    }

    function parseConfiguredVariants(output) {
        let variants = ""

        try {
            variants = String(JSON.parse(output).str || "")
        } catch (error) {
            root.readLater("Layout variants not read", error)
            return
        }

        const next = XkbRegistry.specsFromOptions(root.pendingLayoutOption, variants)

        root.readTries = 0
        // The same list again is no change: the layouts of the windows stay.
        if (JSON.stringify(next) !== JSON.stringify(root.configuredLayouts))
            root.configuredLayouts = next
    }

    function refreshKeyboardState() {
        root.readTries = 0
        root.readState()
    }

    function readState() {
        if (!keyboardDevicesQuery.running)
            keyboardDevicesQuery.running = true

        if (!keyboardLayoutsQuery.running)
            keyboardLayoutsQuery.running = true
    }

    // Select a specific configured layout: the choice of a person.
    function switchToLayout(index) {
        if (!root.sendLayout(index))
            return false

        if (root.layoutPerWindow)
            root.layoutMemory = LayoutMemory.layoutChanged(root.layoutMemory, index)

        return true
    }

    function switchToNextLayout() {
        if (configuredLayouts.length < 2)
            return false

        return switchToLayout((root.comingLayoutIndex + 1) % configuredLayouts.length)
    }

    // The last layout asked for, and the one that waits for that call (-1:
    // none). Quick changes of window must not leave the layout of the one before.
    property int sentLayout: -1
    property int nextLayout: -1

    // The layout there is once everything asked for is done.
    readonly property int comingLayoutIndex: root.nextLayout >= 0 ? root.nextLayout
        : keyboardLayoutSwitch.running || layoutEcho.running ? root.sentLayout : root.activeLayoutIndex

    function sendLayout(index) {
        if (index < 0 || index >= configuredLayouts.length)
            return false

        if (keyboardLayoutSwitch.running) {
            root.nextLayout = index
            return true
        }

        root.nextLayout = -1
        root.sentLayout = index
        keyboardLayoutSwitch.command = ["hyprctl", "switchxkblayout", "all", String(index)]
        keyboardLayoutSwitch.running = true

        return true
    }

    // Hyprland's word about a switch made here can come after the call ended.
    Timer {
        id: layoutEcho

        interval: 250
    }

    // =================================
    // ADD KEYBOARD INPUT
    // =================================

    function addKeyboardLayout(layoutCode) {
        const code = root.normalSpec(layoutCode)

        const supported = code !== "" && root.isKnownSpec(code)

        if (!supported || layoutConfigBusy)
            return false

        // A list made from nothing would throw away the layouts there are.
        if (configuredLayouts.length === 0) {
            layoutUpdateMessage = "Hyprland did not say which layouts it uses. Try it again in a moment."
            refreshKeyboardState()
            return false
        }

        if (configuredLayouts.includes(code)) {
            layoutUpdateMessage = "Layout already added"
            return false
        }

        return applyLayouts(configuredLayouts.concat([code]), "Adding " + layoutTitle(code), "Layout added.")
    }

    // Removes one configured layout. The last one cannot be removed, because
    // Hyprland needs at least one layout.
    function removeKeyboardLayout(layoutCode) {
        const code = root.normalSpec(layoutCode)

        if (layoutConfigBusy || !configuredLayouts.includes(code))
            return false

        if (configuredLayouts.length < 2) {
            layoutUpdateMessage = "At least one layout is needed"
            return false
        }

        return applyLayouts(
            configuredLayouts.filter(layout => layout !== code),
            "Removing " + layoutTitle(code),
            "Layout removed."
        )
    }

    // Moves a configured layout to place `index` (0 = first), in one change:
    // where a dragged layout is dropped in Settings.
    function moveKeyboardLayoutTo(layoutCode, index) {
        const code = root.normalSpec(layoutCode)
        const from = configuredLayouts.indexOf(code)
        const target = Math.round(Number(index))

        if (layoutConfigBusy || from < 0 || !isFinite(target)
                || target < 0 || target >= configuredLayouts.length || target === from)
            return false

        return applyLayouts(
            InputSettings.movedTo(configuredLayouts, from, target),
            "Moving " + layoutTitle(code),
            "Layout order changed."
        )
    }

    // Swaps a configured layout for another spec in the same place (a
    // variant picked for it): "de" -> "de(nodeadkeys)".
    function replaceKeyboardLayout(layoutCode, nextSpec) {
        const code = root.normalSpec(layoutCode)
        const next = root.normalSpec(nextSpec)
        const at = configuredLayouts.indexOf(code)

        if (layoutConfigBusy || at < 0 || next === "" || next === code || !root.isKnownSpec(next))
            return false

        if (configuredLayouts.includes(next)) {
            layoutUpdateMessage = "Layout already added"
            return false
        }

        const list = configuredLayouts.slice()
        list[at] = next

        return applyLayouts(list, "Switching to " + layoutTitle(next), "Layout changed.")
    }

    function applyLayouts(nextLayouts, busyMessage, doneMessage) {
        const options = XkbRegistry.optionsFromSpecs(nextLayouts)
        pendingLayoutDone = doneMessage
        root.pendingLayoutLua = Keybindings.layoutLua(options.layout, options.variant)

        layoutUpdateMessage = busyMessage
        layoutConfigBusy = true

        // Writes <config>/input.lua atomically, then applies the layouts to the
        // running Hyprland (Lua config, 0.55+). The arguments are positional
        // parameters, never spliced into the script.
        layoutAddProcess.command = [
            "sh",
            "-c",
            "set -eu; mkdir -p \"$1\"; tmp=\"$1/input.lua.tmp.$$\"; printf '%s' \"$3\" > \"$tmp\"; mv -f \"$tmp\" \"$1/input.lua\"; out=$(hyprctl eval \"$2\" 2>&1) || true; case \"$out\" in ok*) ;; *) printf '%s' \"$out\" >&2; exit 1 ;; esac",
            "dynoshell",
            root.configDirectory,
            Keybindings.layoutLua(options.layout, options.variant),
            Keybindings.layoutFileText(options.layout, options.variant)
        ]

        layoutAddProcess.running = true

        return true
    }

    // The layouts set in this session. A reload of Hyprland forgets them, unless
    // DynoShell is its config, which loads input.lua.
    property string pendingLayoutLua: ""
    property string layoutsLua: ""

    function configReloaded() {
        if (root.layoutsLua === "" || root.settings.hyprlandOurs) {
            root.refreshKeyboardState()
            return
        }

        layoutsAgain.command = HyprEval.command(root.layoutsLua)
        layoutsAgain.running = true
    }

    Command {
        id: layoutsAgain

        onExited: (exitCode, exitStatus) => root.refreshKeyboardState()
    }

    // =================================
    // CLIPBOARD STATE
    // =================================

    property var clipboardItems: []

    property bool clipboardLoading: false
    property string clipboardError: ""

    // Older cliphist versions have no `-fields`; the plain list is used then.
    property bool clipboardPlainList: false

    function parseClipboardList(output, plain) {
        const lines = String(output).split(/\r?\n/)
        const items = []

        for (const line of lines) {
            if (!line.trim())
                continue

            const fields = line.split("\t")

            if (fields.length < 2)
                continue

            const id = fields.shift()

            let mime = "unknown"
            let preview = ""

            // Three-column format: id, mime, preview.
            if (!plain && fields.length >= 2) {
                mime = fields.shift()
                preview = fields.join("\t")
            } else {
                // Default cliphist format: id, preview (the preview may hold tabs).
                preview = fields.join("\t")
            }

            items.push({
                id: id,
                mime: mime,
                preview: preview || "Clipboard item",
                isImage:
                    mime.startsWith("image/")
                    || /^\[image/i.test(preview)
                    // The plain list: "[[ binary data 1 MiB png 1920x1080 ]]" (R75).
                    || /^\[\[ ?binary data .*\b(png|jpe?g|gif|bmp|webp|tiff?|avif|jxl)\b/i.test(preview)
            })
        }

        clipboardItems = items
    }

    function refreshClipboard() {
        if (clipboardList.running)
            return

        clipboardLoading = true
        clipboardError = ""

        clipboardList.running = true
    }

    // Restore a selected item.
    function restoreClipboardItem(item) {
        if (!item || clipboardRestore.running)
            return false

        const id = String(item.id)
        const mime = String(item.mime || "")

        if (
            mime
            && mime !== "unknown"
        ) {
            clipboardRestore.command = [
                "sh",
                "-c",
                'cliphist decode "$1" | wl-copy --type "$2"',
                "input-manager",
                id,
                mime
            ]
        } else {
            clipboardRestore.command = ["sh", "-c", 'cliphist decode "$1" | wl-copy', "input-manager", id]
        }

        clipboardRestore.running = true

        return true
    }

    // Delete one history entry.
    function deleteClipboardItem(id) {
        if (clipboardDelete.running)
            return false

        clipboardDelete.command = ["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "input-manager", String(id)]

        clipboardDelete.running = true

        return true
    }

    // Clear all clipboard history.
    function clearClipboardHistory() {
        if (clipboardWipe.running)
            return false

        clipboardWipe.running = true

        return true
    }

    // Copy text or emoji into the clipboard.
    function copyText(value) {
        if (clipboardCopy.running)
            return false

        clipboardCopy.command = ["sh", "-c", 'printf "%s" "$1" | wl-copy', "input-manager", String(value)]

        clipboardCopy.running = true

        return true
    }

    // =================================
    // KEYBOARD PROCESSES
    // =================================

    Process {
        id: keyboardDevicesQuery

        command: ["hyprctl", "devices", "-j"]

        stdout: StdioCollector {
            onStreamFinished: root.parseKeyboardDevices(this.text)
        }
    }

    Process {
        id: keyboardLayoutsQuery

        command: ["hyprctl", "getoption", "input:kb_layout", "-j"]

        stdout: StdioCollector {
            onStreamFinished: root.parseConfiguredLayouts(this.text)
        }
    }

    Process {
        id: keyboardVariantsQuery

        command: ["hyprctl", "getoption", "input:kb_variant", "-j"]

        stdout: StdioCollector {
            onStreamFinished: root.parseConfiguredVariants(this.text)
        }
    }

    Command {
        id: layoutAddProcess

        onExited: (exitCode, exitStatus) => {
            root.layoutConfigBusy = false

            if (exitCode === 0) {
                root.layoutsLua = root.pendingLayoutLua
                root.layoutUpdateMessage = root.settings.hyprlandOurs ? root.pendingLayoutDone :
                    root.pendingLayoutDone + " To keep it after a restart add  dofile(\""
                    + root.configDirectory + "/input.lua\")  to hyprland.lua."

                root.refreshKeyboardState()

            } else {
                root.layoutUpdateMessage = "Unable to change the keyboard layouts."

                console.warn("[Input] Failed to change keyboard layouts:", exitCode)
            }
        }
    }

    Command {
        id: keyboardLayoutSwitch

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                console.warn("[Input] Unable to switch keyboard layout")
            }

            layoutEcho.restart()

            if (root.nextLayout >= 0) {
                const next = root.nextLayout
                Qt.callLater(() => root.sendLayout(next))
                return
            }

            root.refreshKeyboardState()
        }
    }

    // Listen for live layout changes.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded") {
                root.configReloaded()
                return
            }

            if (root.layoutPerWindow && event.name === "activewindowv2") {
                const result = LayoutMemory.focus(root.layoutMemory, String(event.data), root.comingLayoutIndex)
                root.layoutMemory = result.state
                if (result.switchTo >= 0)
                    root.sendLayout(result.switchTo)
                return
            }

            if (root.layoutPerWindow && event.name === "closewindow") {
                root.layoutMemory = LayoutMemory.closed(root.layoutMemory, String(event.data))
                return
            }

            if (event.name !== "activelayout")
                return

            const data = String(event.data)
            const separator = data.indexOf(",")

            if (separator < 0)
                return

            const eventKeyboard = data
                .slice(0, separator)
                .trim()

            const eventLayout = data
                .slice(separator + 1)
                .trim()

            const switched = root.switchedOn(eventKeyboard, eventLayout)

            if (root.keyboardName && eventKeyboard !== root.keyboardName && !switched)
                return

            root.keyboardName = eventKeyboard

            root.keyboardLayoutName = eventLayout

            root.keyboardLayoutCode = root.codeForKeymap(eventLayout)

            // Changed by a key of Hyprland or another program. What was asked for
            // here is known already, and may be of the window before.
            const asked = keyboardLayoutSwitch.running || root.nextLayout >= 0
                || layoutEcho.running && root.activeLayoutIndex === root.sentLayout

            if (root.layoutPerWindow && !asked)
                root.layoutMemory = LayoutMemory.layoutChanged(root.layoutMemory, root.activeLayoutIndex)
        }
    }

    // =================================
    // CLIPBOARD RECORDING
    // =================================

    // Two event-driven `wl-paste --watch` processes (text, image) feed
    // `cliphist store`. They run only while recording is enabled and only if
    // the user does not already run their own watcher (checked once per
    // enabling), so every copy is stored once. Copies marked by a password
    // manager are skipped (ClipboardRecording.js).

    property bool clipboardProbed: false
    property bool externalClipboardWatcher: false

    readonly property bool clipboardWatchersActive:
        clipboardRecordingEnabled && clipboardProbed && !externalClipboardWatcher

    function probeClipboardWatchers() {
        if (!clipboardRecordingEnabled || clipboardProbed || clipboardProbe.running)
            return

        clipboardProbe.running = true
    }

    onClipboardRecordingEnabledChanged: {
        if (clipboardRecordingEnabled)
            probeClipboardWatchers()
        else
            clipboardProbed = false
    }

    // Capture what is in the clipboard right now, once, when recording starts.
    onClipboardWatchersActiveChanged: {
        if (clipboardWatchersActive)
            clipboardSeed.running = true
    }

    Process {
        id: clipboardProbe

        command: ClipboardRecording.EXTERNAL_WATCHER_PROBE

        stdout: StdioCollector {
            onStreamFinished: {
                root.externalClipboardWatcher = ClipboardRecording.externalWatcherFound(this.text)

                // Set last: this is what lets the watchers start.
                root.clipboardProbed = true

                if (root.externalClipboardWatcher) {
                    console.info(
                        "[Input] A clipboard watcher is already running;"
                        + " DynoShell will not start a second one."
                    )
                }
            }
        }
    }

    Command {

        command: ClipboardRecording.watcherCommand("text")
        running: root.clipboardWatchersActive

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.clipboardWatchersActive) {
                console.warn("[Input] Text clipboard watcher stopped:", exitCode)
            }
        }
    }

    Command {

        command: ClipboardRecording.watcherCommand("image")
        running: root.clipboardWatchersActive

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.clipboardWatchersActive) {
                console.warn("[Input] Image clipboard watcher stopped:", exitCode)
            }
        }
    }

    Command {
        id: clipboardSeed

        command: ClipboardRecording.seedCommand()

        onExited: (exitCode, exitStatus) => {
            root.refreshClipboard()
        }
    }

    Command {
        id: clipboardList

        command: root.clipboardPlainList
            ? ["cliphist", "list"]
            : ["cliphist", "list", "-fields", "id,mime,preview"]

        stdout: StdioCollector {
            onStreamFinished: root.parseClipboardList(this.text, root.clipboardPlainList)
        }

        onExited: (exitCode, exitStatus) => {
            // Retry once with the plain list, and remember it.
            if (exitCode !== 0 && !clipboardList.missing && !root.clipboardPlainList) {
                root.clipboardPlainList = true
                clipboardList.running = true
                return
            }

            root.clipboardLoading = false

            if (exitCode !== 0) {
                root.clipboardError = clipboardList.missing
                    ? "Install cliphist to keep a clipboard history"
                    : "Unable to read clipboard history"
            }
        }
    }

    Command {
        id: clipboardRestore

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Input] Clipboard restore failed")

            root.refreshClipboard()
        }
    }

    Command {
        id: clipboardDelete

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Input] Clipboard delete failed")

            root.refreshClipboard()
        }
    }

    Command {
        id: clipboardWipe

        command: ["cliphist", "wipe"]

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Input] Clipboard history clear failed")

            root.refreshClipboard()
        }
    }

    Process {
        id: clipboardCopy
    }

    // =================================
    // INITIALIZATION
    // =================================

    Component.onCompleted: {
        refreshKeyboardState()

        probeClipboardWatchers()
        refreshClipboard()
    }
}