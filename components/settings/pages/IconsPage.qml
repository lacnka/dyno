import QtQuick
import ".."
import "../../layout"
import "../../theme/IconStyles.js" as IconStyles

// Settings > Look > Icons (R61): how DynoShell's own icons are drawn (one of
// 16 styles), app icons from an installed icon theme, and single icons
// changed on their own (to another style's drawing or a picture file of your
// own). The battery and the logo keep their own drawings.
Column {
    id: root

    required property var settings
    property var preferences: null

    width: parent ? parent.width : 400
    spacing: 18

    readonly property var tabs: root.usable
        ? [{ id: "style", label: "Style" }, { id: "apps", label: "App icons" },
           { id: "catalogue", label: "Catalogue" }, { id: "changed", label: "Changed" }]
        : []
    property string currentTab: "style"

    readonly property var iconStyles: root.settings.iconStyles
    readonly property var appIcons: root.settings.appIcons
    readonly property bool usable: root.preferences !== null && root.iconStyles !== null && root.iconStyles !== undefined
    readonly property var colors: root.settings.popupColors.common

    readonly property var overrides: root.usable ? root.iconStyles.overrides : ({})
    readonly property var changedKeys: Object.keys(root.overrides).sort()

    // The icon open in the Catalogue editor.
    property string selectedKey: "control-centre/wifi"
    readonly property var selectedOverride: root.selectedKey !== "" ? root.overrides[root.selectedKey] : undefined
    property string fileProblem: ""

    // The previews need every style's drawings, but only while a tab shows
    // them; leaving the page lets the files go.
    function showPreviews(on) {
        if (root.usable)
            root.iconStyles.previewStyles = on ? IconStyles.STYLES.filter(s => !s.builtIn).map(s => s.id) : []
    }

    Component.onCompleted: root.showPreviews(root.currentTab === "style" || root.currentTab === "catalogue")
    onUsableChanged: root.showPreviews(root.currentTab === "style" || root.currentTab === "catalogue")
    Component.onDestruction: root.showPreviews(false)

    onCurrentTabChanged: {
        root.showPreviews(root.currentTab === "style" || root.currentTab === "catalogue")
        // The installed themes are listed when the tab opens.
        if (root.currentTab === "apps" && root.appIcons)
            root.appIcons.listThemes()
    }

    function styleLabel(id) {
        const s = IconStyles.styleById(id)
        return s ? s.label : id
    }

    function useFile(path) {
        const p = String(path).trim()
        if (p === "") {
            root.fileProblem = ""
            return
        }
        const o = IconStyles.cleanOverride({ file: p, tint: root.selectedOverride && root.selectedOverride.tint === true })
        if (!o) {
            root.fileProblem = "Use the full path of an SVG or PNG file, starting with /, for example /home/you/icons/wifi.svg."
            return
        }
        root.fileProblem = ""
        root.iconStyles.setOverride(root.selectedKey, o)
    }

    SettingsHint {
        settings: root.settings
        visible: !root.usable
        text: "Icon styles are not available in this window."
    }

    // =================================
    // STYLE
    // =================================

    SettingsTabPane {
        tab: "style"

        SettingsTabIntro {
            settings: root.settings
            text: "How DynoShell's own icons are drawn: the Island, popups, the lock screen and Settings. The battery and the logo keep theirs. Single icons can be changed in Catalogue."
        }

        // The chosen style, large: a row of everyday icons.
        Rectangle {
            id: stylePreview

            readonly property bool boxedByItself: true
            property string title: "Preview"
            readonly property var keys: ["control-centre/wifi", "control-centre/bluetooth", "control-centre/volume",
                "control-centre/brightness", "control-centre/notifications", "control-centre/dnd",
                "control-centre/music", "settings/search", "weather/partly-cloudy", "settings/keyboard", "lock/arrow"]

            objectName: "iconStylePreview"
            visible: root.usable
            width: parent.width
            height: 112
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Row {
                id: previewRow

                readonly property int size: 26
                readonly property real gap: Math.max(8, Math.min(22, (stylePreview.width - 48 - stylePreview.keys.length * size) / (stylePreview.keys.length - 1)))

                anchors.horizontalCenter: parent.horizontalCenter
                y: 26
                spacing: previewRow.gap

                Repeater {
                    model: stylePreview.keys

                    delegate: AdaptiveIcon {
                        required property string modelData

                        settings: root.settings
                        width: previewRow.size
                        height: previewRow.size
                        source: root.settings.iconUrl(modelData)
                        tintColor: root.colors.text
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 74
                textFormat: Text.PlainText
                text: root.usable ? root.styleLabel(root.iconStyles.activeStyle)
                    + (root.changedKeys.length > 0 ? " · " + root.changedKeys.length + (root.changedKeys.length === 1 ? " icon changed" : " icons changed") : "")
                    : ""
                color: root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(10)
                font.weight: root.settings.normalFontWeight
            }

            // Settles in once when the style changes, then rests.
            NumberAnimation {
                id: settle
                target: previewRow
                property: "opacity"
                from: 0.2
                to: 1
                duration: 260
                easing.type: Easing.OutCubic
            }

            Connections {
                target: root.iconStyles
                enabled: root.usable
                function onActiveStyleChanged() {
                    if (root.settings.motion.global.motionEnabled)
                        settle.restart()
                }
            }
        }

        IconStyleGrid {
            visible: root.usable
            settings: root.settings
            current: root.usable ? root.iconStyles.activeStyle : "lucide"
            onPicked: id => root.preferences.iconStyle = id
        }
    }

    // =================================
    // APP ICONS
    // =================================

    SettingsTabPane {
        tab: "apps"

        SettingsTabIntro {
            settings: root.settings
            text: "App icons in Spotlight, the tray and notifications, from an icon theme installed on this computer. An app the theme has no icon for keeps its usual one."
        }

        SettingsChoice {
            settings: root.settings
            visible: root.usable

            title: "Icon theme for apps"
            icon: "apps"
            dropdown: true
            description: !root.appIcons ? "Not available in this window."
                : root.appIcons.listing ? "Looking for icon themes…"
                : root.appIcons.themes.length === 0 ? "No icon themes found in ~/.local/share/icons, ~/.icons or /usr/share/icons."
                : root.appIcons.indexing ? "Reading the theme…"
                : root.appIcons.themes.length + (root.appIcons.themes.length === 1 ? " theme installed." : " themes installed.")

            options: [{ value: "", label: "Same as the system" }].concat(
                (root.appIcons ? root.appIcons.themes : []).map(t => ({ value: t.id, label: t.name })))
            value: root.usable ? root.preferences.appIconTheme : ""

            onValueEdited: next => root.preferences.appIconTheme = next
        }

        // A few common apps as the chosen theme draws them.
        Rectangle {
            id: appPreview

            readonly property bool boxedByItself: true
            property string title: "App icon preview"
            readonly property var names: ["org.gnome.Nautilus", "firefox", "kitty", "code", "org.gnome.Settings",
                "thunderbird", "steam", "spotify", "discord", "gimp"]

            objectName: "appIconPreview"
            visible: root.usable
            width: parent.width
            height: 84
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Row {
                id: appRow

                readonly property int size: 36

                anchors.centerIn: parent
                spacing: Math.max(6, Math.min(18, (appPreview.width - 48 - appPreview.names.length * size) / (appPreview.names.length - 1)))

                Repeater {
                    model: appPreview.names

                    delegate: Image {
                        required property string modelData

                        width: appRow.size
                        height: appRow.size
                        sourceSize: Qt.size(appRow.size * 2, appRow.size * 2)
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        source: root.settings.appIconUrl(modelData, "application-x-executable")
                    }
                }
            }
        }
    }

    // =================================
    // CATALOGUE
    // =================================

    SettingsTabPane {
        tab: "catalogue"

        SettingsTabIntro {
            settings: root.settings
            text: "Every icon DynoShell draws. Pick one to give it another style's drawing or a picture of your own."
        }

        // Search box and the editor for the chosen icon.
        Rectangle {
            id: editor

            readonly property bool boxedByItself: true
            property string title: "Find an icon"

            visible: root.usable
            width: parent.width
            height: editorColumn.implicitHeight + 32
            radius: 14
            color: root.colors.surfaceContainer
            border.width: 1
            border.color: root.colors.outlineVariant

            Column {
                id: editorColumn

                x: 16
                y: 16
                width: editor.width - 32
                spacing: 12

                SettingsSearchField {
                    id: iconSearch

                    objectName: "iconSearch"
                    settings: root.settings
                    width: parent.width
                    placeholder: "Search icons (wifi, weather, lock…)"
                }

                // The chosen icon: its name, then which drawing it uses.
                Column {
                    width: parent.width
                    spacing: 10

                    Row {
                        spacing: 12

                        Rectangle {
                            width: 48
                            height: 48
                            radius: root.settings.rowRadius(14, 16)
                            color: Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.14)

                            AdaptiveIcon {
                                anchors.centerIn: parent
                                width: 26
                                height: 26
                                settings: root.settings
                                source: root.selectedKey !== "" ? root.settings.iconUrl(root.selectedKey) : ""
                                tintColor: root.colors.accent
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                textFormat: Text.PlainText
                                text: IconStyles.keyLabel(root.selectedKey)
                                color: root.colors.text
                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(13)
                                font.weight: Font.DemiBold
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: root.selectedOverride === undefined ? "Uses the chosen style"
                                    : root.selectedOverride.style ? "Changed: drawn as in " + root.styleLabel(root.selectedOverride.style)
                                    : "Changed: your own picture"
                                color: root.colors.secondaryText
                                font.family: root.settings.fontFamily
                                font.pixelSize: root.settings.textSize(10)
                                font.weight: root.settings.normalFontWeight
                            }
                        }
                    }

                    IconStyleGrid {
                        settings: root.settings
                        key: root.selectedKey
                        offerDefault: true
                        cardRadius: root.settings.rowRadius(14, 16)
                        current: root.selectedOverride === undefined ? "" : (root.selectedOverride.style || "file")
                        onPicked: id => {
                            root.fileProblem = ""
                            root.iconStyles.setOverride(root.selectedKey, id === "" ? null : { style: id })
                        }
                    }

                    SettingsTextField {
                        settings: root.settings
                        title: "Picture of your own"
                        icon: "file"
                        description: "The full path of an SVG or PNG file. It keeps its own colours unless you tint it."
                        placeholder: "/home/you/icons/" + IconStyles.keyLabel(root.selectedKey).replace(/ /g, "-") + ".svg"
                        maximumLength: 1000
                        value: root.selectedOverride && root.selectedOverride.file ? root.selectedOverride.file : ""
                        problem: root.fileProblem
                        onValueEdited: next => root.useFile(next)
                    }

                    SettingsToggle {
                        settings: root.settings
                        enabled: root.selectedOverride !== undefined && root.selectedOverride.file !== undefined
                        title: "Tint it like the other icons"
                        icon: "palette"
                        description: "For a picture of your own."
                        value: root.selectedOverride !== undefined && root.selectedOverride.tint === true
                        onValueEdited: on => root.iconStyles.setOverride(root.selectedKey,
                            { file: root.selectedOverride.file, tint: on })
                    }
                }
            }
        }

        // Every icon; a dot marks the changed ones.
        Flow {
            id: catalogue

            readonly property bool boxedByItself: true
            readonly property bool skippedBySearch: true
            property string title: "Icons"
            readonly property var keys: IconStyles.searchKeys(iconSearch.text)
            readonly property int columns: Math.max(3, Math.floor((width + 8) / 92))
            readonly property real cell: (width - (columns - 1) * 8) / columns

            objectName: "iconCatalogue"
            visible: root.usable
            width: parent.width
            spacing: 8

            Repeater {
                model: catalogue.keys

                delegate: Rectangle {
                    id: cellBox

                    required property string modelData

                    readonly property bool selected: root.selectedKey === modelData
                    readonly property bool changed: root.overrides[modelData] !== undefined

                    width: catalogue.cell
                    height: 76
                    radius: 14
                    color: cellBox.selected
                        ? Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.16)
                        : cellHover.containsMouse ? root.colors.hover : root.colors.surfaceContainer
                    border.width: cellBox.selected ? 2 : 1
                    border.color: cellBox.selected ? root.colors.accent : root.colors.outlineVariant

                    AdaptiveIcon {
                        x: (cellBox.width - width) / 2
                        y: 14
                        width: 24
                        height: 24
                        settings: root.settings
                        source: root.settings.iconUrl(cellBox.modelData)
                        tintColor: cellBox.selected ? root.colors.accent : root.colors.text
                    }

                    Rectangle {
                        visible: cellBox.changed
                        x: cellBox.width - 14
                        y: 8
                        width: 6
                        height: 6
                        radius: 3
                        color: root.colors.accent
                    }

                    Text {
                        x: 6
                        y: 48
                        width: cellBox.width - 12
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: IconStyles.keyLabel(cellBox.modelData)
                        color: root.colors.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(9)
                        font.weight: root.settings.normalFontWeight
                    }

                    MouseArea {
                        id: cellHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.fileProblem = ""
                            root.selectedKey = cellBox.modelData
                        }
                    }
                }
            }
        }

        SettingsTabIntro {
            settings: root.settings
            visible: root.usable && catalogue.keys.length === 0
            text: "No icon has that name."
        }
    }

    // =================================
    // CHANGED
    // =================================

    SettingsTabPane {
        tab: "changed"

        SettingsTabIntro {
            settings: root.settings
            text: root.changedKeys.length === 0
                ? "No icon is changed. Pick one in Catalogue to give it another drawing."
                : "Icons changed on their own. Putting one back makes it follow the chosen style again."
        }

        Repeater {
            model: root.changedKeys

            delegate: SettingsListRow {
                required property string modelData

                settings: root.settings
                title: IconStyles.keyLabel(modelData)
                subtitle: root.overrides[modelData] === undefined ? ""
                    : root.overrides[modelData].style ? "Drawn as in " + root.styleLabel(root.overrides[modelData].style)
                    : root.overrides[modelData].file + (root.overrides[modelData].tint ? " (tinted)" : "")
                actions: [{ id: "reset", label: "Put back" }]
                onActionTriggered: root.iconStyles.clearOverride(modelData)
            }
        }

        SettingsButton {
            settings: root.settings
            visible: root.changedKeys.length > 1
            label: "Put all icons back"
            icon: "reset"
            danger: true
            onClicked: root.iconStyles.clearAllOverrides()
        }
    }
}
