import QtQuick
import Quickshell
import Quickshell.Io
import "../theme/AppIconThemes.js" as AppIconThemes

// App icon themes (R61): app icons (Spotlight, tray, notifications) from an
// installed icon theme of your choice; "" keeps the system's theme. The
// chosen theme's files are listed once, with one `find`, when it is chosen
// (and at start); the installed themes are listed only when Settings asks.
// Rules in components/theme/AppIconThemes.js.
Item {
    id: root

    visible: false

    // From the preferences.
    property string theme: ""

    readonly property string activeTheme: AppIconThemes.validTheme(root.theme) ? root.theme : ""

    property var index: ({})
    property int revision: 0
    property bool indexing: false

    // Installed themes [{ id, name }], filled by listThemes().
    property var themes: []
    property bool listing: false

    // The chosen theme's picture for an app icon value, or "".
    function lookup(value) {
        root.revision
        return root.activeTheme === "" ? "" : AppIconThemes.lookup(root.index, value)
    }

    function listThemes() {
        if (!lister.running)
            lister.running = true
    }

    onActiveThemeChanged: root.reindex()
    Component.onCompleted: root.reindex()

    function reindex() {
        indexer.running = false
        root.index = ({})
        root.revision += 1
        if (root.activeTheme === "")
            return
        indexer.command = ["sh", "-c",
            'for r in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons; do '
            + 'd="$r/$1"; if [ -d "$d" ]; then '
            + 'find -L "$d" \\( -path "*/apps/*" -o -path "*/status/*" \\) \\( -name "*.svg" -o -name "*.png" \\) -print 2>/dev/null; '
            + 'exit 0; fi; done', "sh", root.activeTheme]
        root.indexing = true
        indexer.running = true
    }

    Command {
        id: indexer

        stdout: StdioCollector {
            onStreamFinished: {
                root.index = AppIconThemes.buildIndex(text)
                root.revision += 1
                root.indexing = false
            }
        }

        onExited: code => {
            if (code !== 0) {
                console.warn("[AppIconThemes] could not list icon theme", root.activeTheme, "exit", code)
                root.indexing = false
            }
        }
    }

    Command {
        id: lister

        command: ["sh", "-c",
            'for r in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons; do '
            + 'for f in "$r"/*/index.theme; do [ -f "$f" ] || continue; '
            + 'n=$(grep -m1 "^Name=" "$f" | cut -d= -f2-); '
            + 'd=$(grep -m1 "^Directories=" "$f" | cut -d= -f2-); '
            + 'printf "%s\\t%s\\t%s\\n" "$(basename "$(dirname "$f")")" "$n" "${d:+1}"; '
            + 'done; done']

        onRunningChanged: root.listing = running

        stdout: StdioCollector {
            onStreamFinished: root.themes = AppIconThemes.parseThemeList(text)
        }

        onExited: code => {
            if (code !== 0)
                console.warn("[AppIconThemes] could not list icon themes, exit", code)
        }
    }
}
