import QtQuick
import Quickshell.Io
import "../data/XkbSymbols.js" as XkbSymbols
import "../data/Locales.js" as Locales
import "../data/Fcitx.js" as Fcitx

// The system side of the Keyboard page's language centre:
//  - the symbols files behind the keyboard picture (read on demand),
//  - the system language and region formats (localectl; changing them asks
//    for an administrator password through the polkit agent, never here),
//  - input methods (fcitx5 over D-Bus, `busctl --user`),
//  - the spell-checking dictionaries that are installed.
// Nothing runs until a page asks; commands run one at a time.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // =================================
    // KEYBOARD PICTURE
    // =================================

    property string symbolsDirectory: "/usr/share/X11/xkb/symbols"

    // File name -> text ("" for a file that could not be read).
    property var symbolFiles: ({})
    property int symbolRevision: 0
    property var symbolQueue: []

    // What `spec` types on every key ({ keys, missing, name }); files it
    // still needs are read in the background and symbolRevision changes
    // when they arrive, so a binding that reads symbolRevision updates.
    function previewFor(spec) {
        const result = XkbSymbols.resolve(spec, root.symbolFiles)
        if (result.missing.length > 0)
            Qt.callLater(() => root.readSymbolFiles(result.missing))
        return result
    }

    function readSymbolFiles(names) {
        for (const name of names) {
            if (!XkbSymbols.isFileName(name) || root.symbolFiles[name] !== undefined
                    || root.symbolQueue.indexOf(name) >= 0)
                continue
            root.symbolQueue = root.symbolQueue.concat([name])
            root.run(["cat", "--", root.symbolsDirectory + "/" + name], 10000, (code, out, err) => {
                const files = Object.assign({}, root.symbolFiles)
                files[name] = code === 0 ? out : ""
                if (code !== 0)
                    console.warn("[Language] Unable to read keyboard symbols " + name + ":", err.trim())
                root.symbolFiles = files
                root.symbolQueue = root.symbolQueue.filter(n => n !== name)
                root.symbolRevision++
            })
        }
    }

    // =================================
    // SYSTEM LANGUAGE AND FORMATS
    // =================================

    property var locale: ({})
    property var locales: []
    property bool localeLoaded: false
    property bool localeAvailable: false
    property bool localeBusy: false
    property string localeMessage: ""
    property bool localeChanged: false

    function refreshLocale() {
        root.run(["localectl", "status"], 10000, (code, out, err) => {
            root.localeAvailable = code === 0
            root.locale = code === 0 ? Locales.parseStatus(out) : ({})
            if (code !== 0) {
                root.localeLoaded = true
                root.localeMessage = Locales.errorMessage(err)
                return
            }
            root.run(["localectl", "list-locales", "--no-pager"], 10000, (code2, out2, err2) => {
                root.locales = code2 === 0 ? Locales.parseList(out2) : []
                root.localeLoaded = true
                if (code2 !== 0)
                    console.warn("[Language] localectl list-locales failed:", err2.trim())
            })
        })
    }

    // Applies `changes` ({ LANG: "id_ID.UTF-8", LC_TIME: ... }) system-wide.
    // The polkit agent asks for the password; the apps pick the change up
    // at the next login.
    function setLocale(changes) {
        if (root.localeBusy || !root.localeAvailable)
            return false

        const args = Locales.setLocaleArgs(root.locale, changes)
        if (args === null) {
            root.localeMessage = "That language is not valid."
            return false
        }

        root.localeBusy = true
        root.localeMessage = "Waiting for the administrator password…"

        // A password window can stay open a long time.
        root.run(["localectl", "set-locale"].concat(args), 300000, (code, out, err) => {
            root.localeBusy = false
            if (code === 0) {
                root.localeChanged = true
                root.localeMessage = "Saved. Log out and back in to see apps in the new language."
                root.refreshLocale()
            } else {
                root.localeMessage = Locales.errorMessage(err)
                console.warn("[Language] localectl set-locale failed:", err.trim())
            }
        })
        return true
    }

    // =================================
    // INPUT METHODS (fcitx5)
    // =================================

    property bool fcitxChecked: false
    property bool fcitxRunning: false
    property int fcitxState: 0
    property string fcitxCurrent: ""
    property string fcitxGroup: ""
    property string fcitxDefaultLayout: ""
    property var fcitxItems: []
    property var fcitxMethods: []
    property bool fcitxBusy: false
    property string fcitxMessage: ""

    function fcitxCall(method, signature, args, done) {
        root.run(Fcitx.call(method, signature, args), 10000, (code, out, err) => {
            if (code !== 0) {
                root.fcitxRunning = false
                root.fcitxChecked = true
                root.fcitxBusy = false
                root.fcitxMessage = Fcitx.errorMessage(err)
                return
            }
            done(Fcitx.values(out))
        })
    }

    function refreshFcitx() {
        root.fcitxCall("State", "", [], data => {
            root.fcitxRunning = true
            root.fcitxState = data && typeof data[0] === "number" ? data[0] : 0
            root.fcitxCall("CurrentInputMethodGroup", "", [], groupData => {
                root.fcitxGroup = Fcitx.firstString(groupData) || "Default"
                root.fcitxCall("InputMethodGroupInfo", "s", [root.fcitxGroup], infoData => {
                    const info = Fcitx.groupInfo(infoData)
                    root.fcitxDefaultLayout = info.defaultLayout
                    root.fcitxItems = info.items
                    root.fcitxCall("CurrentInputMethod", "", [], currentData => {
                        root.fcitxCurrent = Fcitx.firstString(currentData)
                        if (root.fcitxMethods.length > 0) {
                            root.fcitxChecked = true
                            return
                        }
                        root.fcitxCall("AvailableInputMethods", "", [], methodsData => {
                            root.fcitxMethods = Fcitx.inputMethods(methodsData)
                            root.fcitxChecked = true
                            root.fcitxMessage = ""
                        })
                    })
                })
            })
        })
    }

    function fcitxSetItems(items, doneMessage) {
        const cmd = Fcitx.setGroupCall(root.fcitxGroup || "Default", root.fcitxDefaultLayout, items)
        if (root.fcitxBusy || !root.fcitxRunning || cmd === null)
            return false
        root.fcitxBusy = true
        root.run(cmd, 10000, (code, out, err) => {
            root.fcitxBusy = false
            if (code !== 0) {
                root.fcitxMessage = Fcitx.errorMessage(err)
                return
            }
            root.fcitxMessage = doneMessage
            root.fcitxItems = items
            root.refreshFcitx()
        })
        return true
    }

    function fcitxAdd(name) {
        if (!Fcitx.isName(name) || root.fcitxItems.some(e => e.name === name))
            return false
        return root.fcitxSetItems(Fcitx.withAdded(root.fcitxItems, name), "Input method added.")
    }

    function fcitxRemove(name) {
        if (root.fcitxItems.length < 2 || !root.fcitxItems.some(e => e.name === name))
            return false
        return root.fcitxSetItems(Fcitx.withRemoved(root.fcitxItems, name), "Input method removed.")
    }

    function fcitxMoveTo(name, index) {
        const next = Fcitx.withMovedTo(root.fcitxItems, name, index)
        if (JSON.stringify(next) === JSON.stringify(root.fcitxItems))
            return false
        return root.fcitxSetItems(next, "Order changed.")
    }

    function fcitxToggle() {
        if (!root.fcitxRunning)
            return false
        root.fcitxCall("Toggle", "", [], () => root.refreshFcitx())
        return true
    }

    // fcitx5's own settings window (fcitx5-configtool), for an input
    // method's options.
    function fcitxConfigure() {
        if (!root.fcitxRunning)
            return false
        root.fcitxCall("Configure", "", [], () => {})
        return true
    }

    // Starts fcitx5 in the background; it keeps running after DynoShell.
    function startFcitx() {
        launcher.command = ["fcitx5", "-d"]
        launcher.startDetached()
        root.fcitxMessage = "Starting fcitx5…"
        fcitxStartCheck.restart()
    }

    Process {
        id: launcher
    }

    Timer {
        id: fcitxStartCheck
        interval: 2500
        onTriggered: root.refreshFcitx()
    }

    // =================================
    // SPELL CHECKING
    // =================================

    property var dictionaries: []
    property bool dictionariesLoaded: false

    function refreshDictionaries() {
        root.run(["sh", "-c", "for d in /usr/share/hunspell /usr/share/myspell /usr/share/myspell/dicts; do [ -d \"$d\" ] && ls -1 -- \"$d\"; done; exit 0"],
                 10000, (code, out, err) => {
            root.dictionaries = Locales.parseDictionaries(out)
            root.dictionariesLoaded = true
        })
    }

    // =================================
    // COMMANDS, ONE AT A TIME
    // =================================

    readonly property var commands: CommandQueue { name: "Language" }

    function run(command, timeout, done) {
        root.commands.run(command, timeout, done)
    }
}
