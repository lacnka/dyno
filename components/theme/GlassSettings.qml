import QtQuick
import "Glass.js" as Glass
import "ThemeTints.js" as ThemeTints

// Settings > Appearance > Glass (R76): whether the Island and everything like it
// is a pane of glass, and how one looks.
//
// A pane is an "island" (at rest), a "popup" (the Island grown into one), a
// "pill" or a "menu". Each but the first can stay solid on its own.
QtObject {
    id: root

    required property var preferences

    property bool dark: true

    // The solid colours: of the panes, and of what lies on them (PopupPalette.js).
    property color surface: root.dark ? "#000000" : "#ffffff"
    property var palette: null

    // The active theme's accent.
    property color accent: "#ffffff"

    // High contrast is for people who need solid backgrounds.
    property bool highContrast: false

    // Hyprland blurs what is behind the panes. Without its blur they would only
    // be hard to read, so they stay solid.
    property bool blurs: true

    property bool lowResource: false
    property bool onBattery: false

    readonly property bool wanted: root.preferences.glassEnabled === true
    readonly property bool resting: root.lowResource || (root.onBattery && root.preferences.glassSolidOnBattery === true)
    readonly property bool on: root.wanted && root.blurs && !root.highContrast && !root.resting

    readonly property bool xray: root.preferences.glassXray === true

    readonly property string mode: root.dark ? "dark" : "light"
    readonly property var context: ({ accent: "#" + String(root.accent).slice(-6) })

    // The colour of the panes, before it is see-through.
    readonly property color colour: root.on ? Glass.coloured(root.plain(root.surface), ThemeTints.hexOf(root.preferences.glassColour, root.context), root.preferences.glassColourStrength / 100, root.mode) : root.surface

    // The least a pane must be opaque for its text; 0 when that is not wanted.
    readonly property real least: root.on && root.preferences.glassReadable !== false && root.palette ? Glass.readableOpacity(root.plain(root.colour), root.palette, root.mode) : 0

    // True while the panes are less clear than asked for, so that text can be read.
    readonly property bool held: root.on && (root.least > root.asked("island") || ((root.isGlass("popup") || root.isGlass("menu")) && root.least > root.asked("popup")))

    // The rim and the light on it, for SmoothRectangle.pane.
    readonly property var rim: root.on ? Glass.rimOf(root.preferences, root.context) : null

    function plain(colour) {
        return "#" + String(colour).slice(-6)
    }

    function isGlass(place) {
        return root.on && (place === "popup" ? root.preferences.glassPopups !== false
            : place === "pill" ? root.preferences.glassPills !== false
            : place === "menu" ? root.preferences.glassMenus !== false : true)
    }

    function asked(place) {
        return Glass.opacityOf((place === "popup" || place === "menu" ? root.preferences.glassPopupClearness : root.preferences.glassClearness) / 100)
    }

    // How opaque a pane is.
    function opacityOf(place) {
        return root.isGlass(place) ? Math.max(root.least, root.asked(place)) : 1
    }

    // How strong the light on its rim is, for SmoothRectangle.glass: 0 when it is solid.
    function lightOf(place) {
        return root.isGlass(place) ? Math.max(0.01, Glass.part(root.preferences.glassLight / 100, 0)) : 0
    }

    // The colour of a pane that is so opaque.
    function pane(opacity) {
        return Qt.rgba(root.colour.r, root.colour.g, root.colour.b, opacity)
    }
}
