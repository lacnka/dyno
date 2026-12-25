import QtQuick
import Quickshell
import Quickshell.Io
import "../theme/IconStyles.js" as IconStyles

// Icon styles (R61): reads the packed icon files the shell needs (the chosen
// style, styles used by single-icon swaps, and styles a Settings preview asks
// for) and answers which picture an icon key uses. The logic is in
// components/theme/IconStyles.js (tests/unit/icon-styles.test.cjs).
//
// Files are read once each, when first needed; nothing is polled.
Item {
    id: root

    visible: false

    // From the preferences.
    property string styleId: "lucide"
    property string overridesText: "{}"

    // Styles a Settings page shows previews of while it is open.
    property var previewStyles: []

    readonly property string activeStyle: IconStyles.normalStyle(root.styleId)
    readonly property var overrides: IconStyles.parseOverrides(root.overridesText)
    readonly property var needed: IconStyles.neededStyles(root.activeStyle, root.overrides, root.previewStyles)

    // Packs read so far, by style id; revision changes when one arrives, so
    // bindings that call source() update.
    property var packs: ({})
    property int revision: 0

    // A style no longer needed is let go, so only the packs in use stay in memory.
    onNeededChanged: {
        const kept = {}
        let dropped = false
        for (const id in root.packs) {
            if (root.needed.indexOf(id) >= 0)
                kept[id] = root.packs[id]
            else
                dropped = true
        }
        if (dropped) {
            root.packs = kept
            root.revision += 1
        }
    }

    // Emitted with the new overrides text; the shell stores it.
    signal overridesChangeRequested(string text)

    // The URL of an icon in the current setup, or "" for the built-in
    // Lucide file.
    function source(key) {
        root.revision
        return IconStyles.resolve(String(key), root.activeStyle, root.packs, root.overrides).url
    }

    // The icon as drawn by one style ("" for Lucide or a pack not read yet),
    // for previews.
    function sourceIn(styleId, key) {
        root.revision
        return IconStyles.dataUrl(IconStyles.svgOf(root.packs[styleId], String(key)))
    }

    function setOverride(key, value) {
        root.overridesChangeRequested(
            IconStyles.serializeOverrides(IconStyles.withOverride(root.overrides, key, value)))
    }

    function clearOverride(key) {
        root.setOverride(key, null)
    }

    function clearAllOverrides() {
        root.overridesChangeRequested("{}")
    }

    Instantiator {
        model: root.needed

        delegate: FileView {
            required property string modelData

            // FileView takes a file path, not a URL.
            path: decodeURIComponent(String(Qt.resolvedUrl("../../assets/icon-styles/" + modelData + ".json")).replace(/^file:\/\//, ""))
            blockLoading: true

            onLoaded: {
                const pack = IconStyles.parsePack(text(), modelData)
                if (!pack) {
                    console.warn("[IconStyles] unreadable icon style file:", modelData)
                    return
                }
                const next = Object.assign({}, root.packs)
                next[modelData] = pack
                root.packs = next
                root.revision += 1
            }

            onLoadFailed: error => console.warn("[IconStyles] cannot read icon style", modelData, error)
        }
    }
}
