import QtQuick
import QtQuick.Effects
import ".."
import "../../wallpaper"
import "../../data/Wallpaper.js" as Wallpaper

// Settings > Wallpaper: DynoShell draws the wallpaper itself (off by
// default). A preview, the pictures of a folder, one picture for every
// display or one per display, how it is fitted, a colour behind it, dimming,
// a slideshow, and a warning when another wallpaper program draws too.
Column {
    id: root

    required property var settings
    property var preferences: null
    // WallpaperManager, or null when the window runs without it.
    property var wallpaperManager: null

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: root.usable ? [{ id: "picture", label: "Picture" }, { id: "look", label: "Look" }, { id: "parallax", label: "Parallax" }] : []
    property string currentTab: "picture"

    readonly property bool usable: root.preferences !== null && root.wallpaperManager !== null
    readonly property bool on: root.usable && root.preferences.wallpaperEnabled
    readonly property var screens: root.usable ? root.wallpaperManager.screenNames : []

    // "" = every display, else a screen name.
    property string target: ""
    readonly property string currentPath: !root.usable ? ""
        : root.target !== "" ? root.wallpaperManager.pathFor(root.target)
        : root.preferences.wallpaperPath

    // No folder set: use the one found by itself (~/Pictures/Wallpapers...).
    Connections {
        target: root.wallpaperManager
        enabled: root.usable

        function onGuessedFolderChanged() {
            const found = root.wallpaperManager.guessedFolder
            if (found !== "" && root.preferences.wallpaperFolder === "")
                root.preferences.wallpaperFolder = Wallpaper.tildePath(found, root.wallpaperManager.home)
        }
    }

    // Without a picture: the plain colour, or on one display the common picture.
    function clearPicture() {
        if (root.target === "") {
            root.preferences.wallpaperPath = ""
            root.wallpaperManager.slideshowPath = ""
        } else {
            root.preferences.wallpaperPerMonitorJson = Wallpaper.withScreen(root.wallpaperManager.perScreen, root.target, "")
        }
    }

    function choose(path) {
        const p = Wallpaper.cleanPath(path)
        if (p === "")
            return
        if (root.target === "") {
            root.preferences.wallpaperPath = p
            root.wallpaperManager.slideshowPath = ""
        } else {
            root.preferences.wallpaperPerMonitorJson = Wallpaper.withScreen(root.wallpaperManager.perScreen, root.target, p)
        }
    }

    SettingsHint {
        settings: root.settings
        visible: !root.usable
        text: "The wallpaper is not available in this window."
    }

    SettingsToggle {
        settings: root.settings
        visible: root.usable

        title: "Draw the wallpaper"
        icon: "wallpaper"
        description: "DynoShell draws the wallpaper itself, behind every window. Off leaves it to your own wallpaper program."

        value: root.on

        onValueEdited: on => root.preferences.wallpaperEnabled = on
    }

    // Another wallpaper program draws at the same time.
    SettingsBanner {
        settings: root.settings
        visible: root.on && root.wallpaperManager.others.length > 0

        heading: root.usable ? root.wallpaperManager.others.join(" and ") + " also draws a wallpaper" : ""
        detail: "Both draw at the same time, so either one may cover the other. Stop it here, and "
            + (root.settings.hyprlandOurs ? "switch it off in Hyprland > Startup apps" : "remove the line that starts it from hyprland.lua") + " so it does not come back at the next login."
        actionLabel: root.usable && root.wallpaperManager.others.length > 0 ? "Stop " + root.wallpaperManager.others[0] : ""

        onActionClicked: root.wallpaperManager.stopOther(root.wallpaperManager.others[0])
    }

    // =================================
    // PICTURE
    // =================================

    SettingsTabPane {
        tab: "picture"

        Rectangle {
            id: preview

            // Drawn as a small screen; not a setting row.
            readonly property bool boxedByItself: true
            property string title: "Preview"

            visible: root.usable
            width: parent.width
            height: 200
            radius: 14
            color: root.settings.popupColors.common.surfaceContainer
            border.width: 1
            border.color: root.settings.popupColors.common.outlineVariant

            Rectangle {
                id: screenFrame

                anchors.centerIn: parent
                height: parent.height - 28
                width: Math.round(height * 16 / 10)
                radius: 8
                color: "black"
                clip: true

                WallpaperView {
                    id: previewView

                    anchors.fill: parent
                    anchors.margins: 3

                    // Drawn through the rounded mask below.
                    visible: false
                    layer.enabled: true

                    path: root.on || root.currentPath !== "" ? root.currentPath : ""
                    fillName: root.usable ? root.preferences.wallpaperFill : "fill"
                    backgroundColor: root.usable ? root.preferences.wallpaperColor : "#101014"
                    dim: root.usable ? root.preferences.wallpaperDim : 0
                    animate: false
                }

                // The picture's corners follow the frame's: its radius less the 3 px bezel.
                Item {
                    id: previewMask

                    anchors.fill: previewView
                    visible: false
                    layer.enabled: true
                    layer.smooth: true

                    Rectangle {
                        anchors.fill: parent
                        radius: root.settings.nestedRadius(screenFrame.radius, previewView.anchors.margins)
                    }
                }

                MultiEffect {
                    anchors.fill: previewView
                    source: previewView
                    maskEnabled: true
                    // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    maskSource: previewMask
                }
            }

            Text {
                anchors.centerIn: screenFrame
                visible: root.currentPath === ""
                textFormat: Text.PlainText
                text: "No picture chosen"
                color: "#B0FFFFFF"
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(11)
                font.weight: root.settings.normalFontWeight
            }
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable

            title: "Set the picture for"
            icon: "display"
            description: "One picture for every display, or a different one for each."

            options: [{ value: "", label: "Every display" }].concat(root.screens.map(name => ({ value: name, label: name })))
            value: root.target

            onValueEdited: next => root.target = next
        }

        SettingsTextField {
            settings: root.settings
            visible: root.usable

            title: "Picture folder"
            icon: "file"
            description: !root.usable ? ""
                : root.preferences.wallpaperFolder === "" ? "No folder chosen yet. Type the folder that holds your wallpapers."
                : root.wallpaperManager.images.length > 0
                    ? root.wallpaperManager.images.length + (root.wallpaperManager.images.length === 1 ? " picture" : " pictures")
                      + (root.wallpaperManager.images.length >= 2000 ? " (the first 2000)" : "")
                      + ", also from the folders inside it. They are shown below and used by the slideshow."
                : "The pictures in this folder and the folders inside it are shown below and used by the slideshow."
            placeholder: "Type a folder, for example ~/Pictures/Wallpapers"
            maximumLength: 512

            value: root.usable ? root.preferences.wallpaperFolder : ""
            problem: root.usable ? root.wallpaperManager.listProblem : ""

            onValueEdited: next => root.preferences.wallpaperFolder = next.trim()
        }

        WallpaperGrid {
            settings: root.settings
            visible: root.usable && root.wallpaperManager.images.length > 0

            title: "Pictures"
            images: root.usable ? root.wallpaperManager.images : []
            current: root.currentPath

            onPicked: path => root.choose(path)
        }

        SettingsTextField {
            id: pictureField

            settings: root.settings
            visible: root.usable

            title: "Picture file"
            icon: "artwork"
            description: "Or type the full path of one picture."
            placeholder: "~/Pictures/Wallpapers/forest.jpg"
            maximumLength: 1024

            value: root.currentPath
            onValueChanged: pictureField.problem = ""

            // A path that cannot be one stays, with the reason (it went without a word; R75).
            onValueEdited: next => {
                if (next.trim() === "") {
                    root.clearPicture()
                    return
                }

                const path = Wallpaper.expandHome(next, root.wallpaperManager.home)

                pictureField.problem = Wallpaper.cleanPath(path) !== "" ? "" : "Use a full path, for example ~/Pictures/forest.jpg."
                root.choose(path)
            }
        }

        Row {
            visible: root.usable && root.target !== "" && root.wallpaperManager.perScreen[root.target] !== undefined
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Use the common picture here"
                icon: "reset"

                onClicked: root.preferences.wallpaperPerMonitorJson = Wallpaper.withScreen(root.wallpaperManager.perScreen, root.target, "")
            }
        }

        // =================================
        // LOOK
        // =================================
    }

    SettingsTabPane {
        tab: "look"

        SettingsDropdown {
            settings: root.settings
            visible: root.usable

            title: "Picture position"
            icon: "size"

            options: Wallpaper.FILL_OPTIONS
            value: root.usable ? root.preferences.wallpaperFill : "fill"

            onValueEdited: next => root.preferences.wallpaperFill = next
        }

        SettingsTextField {
            settings: root.settings
            visible: root.usable

            title: "Background colour"
            icon: "palette"
            description: "Shown around a picture that does not fill the screen, and when there is none. #RRGGBB."
            placeholder: "#101014"
            maximumLength: 7

            value: root.usable ? root.preferences.wallpaperColor : ""
            // What was typed, not what is stored, decides the message (R67: a bad colour vanished unexplained).
            property string typedProblem: ""
            problem: typedProblem

            onValueEdited: next => {
                const ok = /^#[0-9A-Fa-f]{6}$/.test(next.trim())
                typedProblem = ok ? "" : "Use #RRGGBB, for example #101014."
                if (ok) root.preferences.wallpaperColor = next.trim()
            }
        }

        SettingsSlider {
            settings: root.settings
            visible: root.usable

            title: "Dim the wallpaper"
            icon: "brightness"
            description: "Darker makes windows and text stand out."

            value: root.usable ? Math.round(root.preferences.wallpaperDim * 100) : 0
            minimum: 0
            maximum: 60
            stepSize: 5
            unit: " %"

            onValueEdited: value => root.preferences.wallpaperDim = Math.round(value) / 100
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable

            title: "Change the picture"
            icon: "timer"
            description: "A slideshow of the folder's pictures, in name order or shuffled."

            options: Wallpaper.SLIDESHOW_OPTIONS
            value: root.usable ? String(root.preferences.wallpaperSlideshowMinutes) : "0"

            onValueEdited: next => root.preferences.wallpaperSlideshowMinutes = Number(next)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable
            enabled: root.preferences.wallpaperSlideshowMinutes > 0

            title: "Shuffle"
            icon: "repeat"
            description: "Pick the next picture at random instead of in name order, never the same one twice in a row."

            value: root.preferences.wallpaperShuffle

            onValueEdited: value =>
                root.preferences.wallpaperShuffle = value
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable
            enabled: root.preferences.wallpaperSlideshowMinutes > 0

            title: "Pause on battery"
            icon: "battery"
            description: "Keep the current picture while running on battery; the slideshow goes on when the charger is plugged in."

            value: root.preferences.wallpaperPauseOnBattery

            onValueEdited: value =>
                root.preferences.wallpaperPauseOnBattery = value
        }

        Text {
            visible: root.usable
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: "The picture is decoded once, at the size of the screen, and then costs nothing: no timer runs unless the slideshow is on."
            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }
    }

    SettingsTabPane {
        tab: "parallax"

        SettingsTabIntro {
            settings: root.settings
            visible: root.usable
            text: "The picture is a little larger than the screen and slides when you switch workspace: workspace 1 shows one end, the last workspace the other. Each display follows its own workspace."
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable

            title: "Slide on workspace switch"
            icon: "layers"
            description: "Moves only when the workspace changes; nothing runs in between."

            value: root.usable && root.preferences.wallpaperParallax

            onValueEdited: on => root.preferences.wallpaperParallax = on
        }

        SettingsSlider {
            settings: root.settings
            visible: root.usable
            enabled: root.usable && root.preferences.wallpaperParallax

            title: "Slide distance"
            icon: "size"
            description: "How much larger than the screen the picture is. More means a longer slide and a closer crop."

            value: root.usable ? root.preferences.wallpaperParallaxAmount : 10
            minimum: 2
            maximum: 30
            stepSize: 1
            unit: " %"

            onValueEdited: value => root.preferences.wallpaperParallaxAmount = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings
            visible: root.usable
            enabled: root.usable && root.preferences.wallpaperParallax

            title: "Workspaces across the picture"
            icon: "layouts"
            description: "The workspace at the far end. Higher workspaces stay there."

            value: root.usable ? root.preferences.wallpaperParallaxWorkspaces : 10
            minimum: 2
            maximum: 20
            stepSize: 1

            onValueEdited: value => root.preferences.wallpaperParallaxWorkspaces = Math.round(value)
        }

        SettingsChoice {
            settings: root.settings
            visible: root.usable
            enabled: root.usable && root.preferences.wallpaperParallax

            title: "Slide direction"
            icon: "swap"
            options: [{ value: "horizontal", label: "Sideways" }, { value: "vertical", label: "Up and down" }]
            value: root.usable ? root.preferences.wallpaperParallaxDirection : "horizontal"

            onValueEdited: next => root.preferences.wallpaperParallaxDirection = next
        }
    }
}
