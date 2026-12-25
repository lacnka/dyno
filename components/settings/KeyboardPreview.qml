import QtQuick
import "../data/XkbSymbols.js" as XkbSymbols

// A picture of a keyboard layout: what every key types on the plain, Shift,
// AltGr and Shift+AltGr levels, read from the system's XKB symbols files by
// LanguageManager. Dead keys (press them, then a letter, for an accent) are
// marked; the pointer over a key shows all it types; a click on a key copies
// its character.
Column {
    id: root

    required property var settings

    // LanguageManager (reads the symbols files). Without it the picture
    // says so.
    property var languageManager: null

    // The layout shown ("de(nodeadkeys)") and its name.
    property string spec: "us"
    property string layoutName: ""

    // 0 plain, 1 Shift, 2 AltGr, 3 Shift+AltGr.
    property int level: 0
    // "ansi" or "iso"; follows the layout until the person picks one.
    property string form: XkbSymbols.defaultForm(root.spec)
    property bool formPicked: false

    signal characterPicked(string text)

    readonly property var colors: settings.popupColors.common
    readonly property bool motionEnabled: settings.motion.global.motionEnabled

    readonly property var resolved: {
        // Read again when more symbols files arrive.
        const revision = root.languageManager ? root.languageManager.symbolRevision : 0
        if (!root.languageManager || root.spec === "")
            return { keys: ({}), missing: [], name: "", revision: revision }
        return root.languageManager.previewFor(root.spec)
    }
    readonly property bool hasKeys: Object.keys(root.resolved.keys).length > 0
    readonly property bool loading: !root.hasKeys && root.resolved.missing.length > 0
    readonly property var keyRows: XkbSymbols.rows(root.resolved.keys, root.form)
    readonly property var deadKeys: XkbSymbols.deadKeys(root.resolved.keys)
    readonly property int typedCount: XkbSymbols.typedCount(root.resolved.keys, root.level)
    readonly property bool hasAltGr: XkbSymbols.typedCount(root.resolved.keys, 2) > 0

    // The key under the pointer ({ id, levels }) or null.
    property var hoveredKey: null

    readonly property var levelNames: ["Plain", "Shift", "AltGr", "Shift + AltGr"]

    width: parent ? parent.width : 560
    spacing: 10

    onSpecChanged: {
        if (!root.formPicked)
            root.form = XkbSymbols.defaultForm(root.spec)
        root.hoveredKey = null
        swapAnimation.restart()
    }
    onLevelChanged: levelAnimation.restart()
    onFormChanged: swapAnimation.restart()

    // =================================
    // TITLE AND SWITCHES
    // =================================

    Item {
        width: parent.width
        height: Math.max(titleColumn.implicitHeight, switches.implicitHeight)

        Column {
            id: titleColumn

            anchors.left: parent.left
            anchors.right: switches.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: root.layoutName !== "" ? root.layoutName : root.spec

                color: root.colors.text
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(13)
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: !root.hasKeys ? ""
                    : root.typedCount + " characters on the " + root.levelNames[root.level] + " level"
                      + (root.deadKeys.length > 0 ? " · " + root.deadKeys.length + " accent keys" : "")

                color: root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(10)
                font.weight: root.settings.normalFontWeight
            }
        }

        Row {
            id: switches

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: root.levelNames

                SettingsPill {
                    required property string modelData
                    required property int index

                    settings: root.settings
                    label: index === 0 ? "Plain" : index === 1 ? "⇧" : index === 2 ? "AltGr" : "⇧ AltGr"
                    hint: "Show what the keys type with " + modelData
                    selected: root.level === index
                    // AltGr levels only where the layout has them.
                    enabled: index < 2 || root.hasAltGr

                    onClicked: root.level = index
                }
            }

            Item { width: 6; height: 1 }

            SettingsPill {
                settings: root.settings
                label: root.form === "iso" ? "ISO" : "ANSI"
                hint: "Switch between the ANSI keyboard (wide Enter) and the ISO keyboard (tall Enter, extra key by Shift)"
                icon: "keyboard"

                onClicked: {
                    root.formPicked = true
                    root.form = root.form === "iso" ? "ansi" : "iso"
                }
            }
        }
    }

    // =================================
    // THE KEYBOARD
    // =================================

    Rectangle {
        id: board

        width: parent.width
        height: keyColumn.height + 16
        radius: 14

        color: root.colors.surfaceContainer
        border.width: 1
        border.color: root.colors.outlineVariant

        // Every row is 15 key units wide.
        readonly property real unit: (width - 16 - 14 * 3) / 15
        readonly property real keyHeight: Math.max(22, Math.min(44, unit * 0.92))

        Column {
            id: keyColumn

            x: 8
            y: 8
            spacing: 3

            transform: Scale {
                id: swapScale
                origin.x: keyColumn.width / 2
                origin.y: keyColumn.height / 2
            }

            Repeater {
                model: root.keyRows

                Row {
                    id: keyRow

                    required property var modelData

                    spacing: 3

                    Repeater {
                        model: keyRow.modelData

                        Rectangle {
                            id: cap

                            required property var modelData

                            readonly property var key: modelData
                            readonly property bool modifierOn:
                                (key.id === "LFSH" || key.id === "RTSH") && (root.level === 1 || root.level === 3)
                                || key.id === "RALT" && root.level >= 2
                            readonly property var shown: key.special ? null : key.levels[root.level]
                            readonly property bool dead: shown !== null && shown.dead
                            readonly property bool empty: !key.special && shown.text === ""
                            readonly property bool hovered: capArea.containsMouse

                            width: board.unit * key.width + 3 * (key.width - 1)
                            height: board.keyHeight
                            radius: 6

                            color: cap.modifierOn ? root.colors.accentContainer
                                : cap.hovered && !key.special ? root.colors.hover
                                : key.special ? root.colors.surfaceContainerHigh
                                : root.colors.surface
                            border.width: cap.dead ? 1.5 : 1
                            border.color: cap.dead ? root.colors.warning
                                : cap.modifierOn ? root.colors.accent
                                : root.colors.outlineVariant
                            opacity: cap.empty ? 0.55 : 1

                            Behavior on color {
                                enabled: root.motionEnabled
                                ColorAnimation { duration: 140 }
                            }

                            // A modifier key's name.
                            Text {
                                visible: cap.key.special
                                anchors.centerIn: parent
                                width: parent.width - 6
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: cap.key.label

                                color: cap.modifierOn ? root.colors.textOnAccentContainer : root.colors.secondaryText
                                font.family: root.settings.fontFamily
                                font.pixelSize: Math.max(8, board.unit * 0.24)
                                font.weight: cap.modifierOn ? Font.DemiBold : Font.Normal
                            }

                            // What the key types on the chosen level.
                            Text {

                                visible: !cap.key.special
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: root.level === 0 && cornerShift.text !== "" ? 2 : 0
                                textFormat: Text.PlainText
                                text: cap.shown ? cap.shown.text : ""

                                color: cap.dead ? root.colors.warning : root.colors.text
                                font.family: root.settings.fontFamily
                                font.pixelSize: Math.max(10, board.unit * 0.4)
                                font.weight: Font.Medium
                            }

                            // On the plain level, small Shift and AltGr
                            // characters in the corners, as printed keys show.
                            Text {
                                id: cornerShift

                                visible: !cap.key.special && root.level === 0
                                x: 4
                                y: 2
                                textFormat: Text.PlainText
                                text: cap.key.special || XkbSymbols.isCaseOnly(cap.key.levels) ? "" : cap.key.levels[1].text

                                color: root.colors.secondaryText
                                font.family: root.settings.fontFamily
                                font.pixelSize: Math.max(7, board.unit * 0.22)
                            }

                            Text {
                                visible: !cap.key.special && root.level === 0
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 2
                                textFormat: Text.PlainText
                                text: cap.key.special ? "" : cap.key.levels[2].text

                                color: cap.key.special || !cap.key.levels[2].dead ? root.colors.accent : root.colors.warning
                                font.family: root.settings.fontFamily
                                font.pixelSize: Math.max(7, board.unit * 0.22)
                            }

                            MouseArea {
                                id: capArea

                                anchors.fill: parent
                                hoverEnabled: !cap.key.special
                                enabled: !cap.key.special
                                cursorShape: cap.empty || cap.dead ? Qt.ArrowCursor : Qt.PointingHandCursor

                                onContainsMouseChanged: {
                                    if (containsMouse)
                                        root.hoveredKey = cap.key
                                    else if (root.hoveredKey === cap.key)
                                        root.hoveredKey = null
                                }

                                onClicked: {
                                    if (!cap.empty && !cap.dead)
                                        root.characterPicked(cap.shown.text)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Shown over the keys while the files are read or when there is
        // nothing to show.
        Text {
            visible: !root.hasKeys
            anchors.centerIn: parent
            width: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.languageManager === null ? "The keyboard picture is not available in this window."
                : root.loading ? "Reading the layout…"
                : "There is no picture for this layout (its XKB symbols could not be read)."

            color: root.colors.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
        }
    }

    // =================================
    // WHAT THE KEY UNDER THE POINTER TYPES, AND THE LEGEND
    // =================================

    Item {
        id: infoStrip

        width: parent.width
        // As tall as the legend, so the card does not change size while the
        // pointer moves over the keys.
        height: root.deadKeys.length > 0 ? 18 : legendNote.implicitHeight

        Row {
            visible: root.hoveredKey !== null
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Repeater {
                model: root.hoveredKey ? root.hoveredKey.levels : []

                Rectangle {
                    required property var modelData
                    required property int index

                    visible: modelData.text !== ""
                    height: infoStrip.height
                    width: levelText.implicitWidth + 14
                    radius: 7
                    color: index === root.level ? root.colors.accentContainer : root.colors.surfaceContainerHigh

                    Text {
                        id: levelText
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: root.levelNames[index] + "  " + modelData.text + (modelData.dead ? "  (accent key)" : "")
                        color: index === root.level ? root.colors.textOnAccentContainer : root.colors.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(10)
                        font.weight: root.settings.normalFontWeight
                    }
                }
            }
        }

        Row {

            visible: root.hoveredKey === null && root.hasKeys
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Row {
                spacing: 6
                visible: root.deadKeys.length > 0

                // A small accent key, as the picture draws them.
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18; radius: 4
                    color: root.colors.surface
                    border.width: 1.5
                    border.color: root.colors.warning

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "´"
                        color: root.colors.warning
                        font.family: root.settings.fontFamily
                        font.pixelSize: root.settings.textSize(11)
                        font.weight: root.settings.normalFontWeight
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: "Accent key: press it, then a letter (´ then e gives é)"
                    color: root.colors.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: root.settings.textSize(10)
                    font.weight: root.settings.normalFontWeight
                }
            }

            Text {
                id: legendNote

                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.level === 0 && root.hasAltGr ? "Small corner characters: Shift (top left), AltGr (bottom right). Click a key to copy it."
                    : "Click a key to copy its character."
                color: root.colors.secondaryText
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(10)
                font.weight: root.settings.normalFontWeight
            }
        }
    }

    // A short settle of the keys when the layout or the keyboard form changes,
    // and a fade of the characters when the level changes.
    SequentialAnimation {
        id: swapAnimation

        readonly property int settle: root.motionEnabled ? 320 : 0

        ParallelAnimation {
            NumberAnimation { target: keyColumn; property: "opacity"; from: root.motionEnabled ? 0.25 : 1; to: 1; duration: swapAnimation.settle * 0.8; easing.type: Easing.OutCubic }
            NumberAnimation { target: swapScale; property: "xScale"; from: root.motionEnabled ? 0.97 : 1; to: 1; duration: swapAnimation.settle; easing.type: Easing.OutBack }
            NumberAnimation { target: swapScale; property: "yScale"; from: root.motionEnabled ? 0.97 : 1; to: 1; duration: swapAnimation.settle; easing.type: Easing.OutBack }
        }
    }

    NumberAnimation {
        id: levelAnimation

        target: keyColumn
        property: "opacity"
        from: root.motionEnabled ? 0.55 : 1
        to: 1
        duration: root.motionEnabled ? 180 : 0
        easing.type: Easing.OutQuad
    }
}
