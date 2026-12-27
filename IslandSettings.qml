import QtQuick
import Quickshell
import "components/animations/config"
import "components/layout/LayoutMath.js" as LayoutMath
import "components/layout/CornerShape.js" as CornerShape
import "components/animations"
import "components/theme/idle"
import "components/theme/pill"
import "components/theme/popup"
import "components/theme"
import "components/theme/Glass.js" as Glass
import "components/data/OsLogoCatalog.js" as OsLogoCatalog
import "components/data/ClockFormat.js" as ClockFormat
import "components/data/ControlCentreLayout.js" as ControlCentreLayout
import "components/data/TimeDate.js" as TimeDate
import "components/theme/PaletteCatalog.js" as PaletteCatalog


QtObject {
    
    id: root
    // =================================
    // CENTRALIZED COLOR MANAGEMENT
    // =================================

    required property var colorManager
    required property var preferences

    // Central motion controller.
    property MotionController motion: MotionController {
        global: MotionGlobal {

            animationsEnabled: root.preferences.animationsEnabled

            reducedMotion: root.preferences.reducedMotion

            lowResourceMode: root.preferences.lowResourceMode

            speed: root.preferences.motionSpeed

            preset: root.preferences.motionPreset
        }
    }

    property string accentThemeId: root.preferences.accentThemeId

    // How the Island shows the keyboard layout: "both", "code" or "icon".
    readonly property string keyboardIndicatorStyle: {
        const style = String(root.preferences.keyboardIndicatorStyle || "both")
        return style === "code" || style === "icon" ? style : "both"
    }

    // The theme with the Appearance options (custom colour, surface tint,
    // contrast, dark style), as one key every colour system reads. With all
    // options at their defaults it is just the theme id.
    readonly property string paletteKey: PaletteCatalog.themeKey(root.accentThemeId, {
        accent: root.preferences.customAccentColor,
        tint: root.preferences.surfaceTint,
        contrast: root.preferences.contrastLevel,
        dark: root.preferences.darkSurfaceStyle
    })

    property string appearanceMode: root.preferences.appearanceMode

    function setAppearanceMode(mode) {
        root.preferences.appearanceMode = mode
    }

    // Settings > Display > Night light; also a button of the Control Centre.
    readonly property bool nightLightEnabled: root.preferences.nightLightEnabled

    function toggleNightLight() {
        root.preferences.nightLightEnabled = !root.preferences.nightLightEnabled
    }

    // =================================
    // GLOBAL SHADOW SYSTEM
    // =================================

    property ShadowSettings shadowSettings: ShadowSettings {
        preferences: root.preferences
        accent: root.popupColors.common.accent
    }

    readonly property real shadowBottomExtent:
        shadowSettings.enabled
        ? Math.max(0, shadowSettings.blur + shadowSettings.spread + Math.max(0, shadowSettings.offsetY)) + 2
        : 0

    // =================================
    // IDLE COLOR SYSTEM
    // =================================

    property IdleColorSettings idleColors: IdleColorSettings {
        themeId: root.paletteKey
        appearanceMode: root.appearanceMode
    }

    // =================================
    // ARTWORK ACCENT
    // =================================

    // Colour of the cover that is playing ("#rrggbb"), or "" for none. Set by
    // shell.qml from MediaAccentExtractor. `mediaAccent` and `mediaAccentStrength`
    // follow it smoothly: the colour moves through RGB, the strength fades the
    // tint in and out, so a new track never flashes.
    property string mediaAccentSource: ""

    readonly property bool mediaAccentOn: mediaAccentEnabled && mediaAccentSource !== ""

    // The last colour is kept while the tint fades out, so nothing jumps.
    property color mediaAccent: "#808080"

    onMediaAccentSourceChanged: {
        if (mediaAccentSource !== "")
            mediaAccent = mediaAccentSource
    }

    // After a light/dark switch the cover colour is made readable for the new surface; gliding there from the old
    // mode's colour left the pill text nearly invisible for most of a second (R67). For a moment after the switch
    // the new colour is set at once.
    property bool mediaAccentJump: false

    onAppearanceModeChanged: {
        mediaAccentJump = true
        mediaAccentJumpEnd.restart()
    }

    property Timer mediaAccentJumpEnd: Timer {
        interval: 1500
        onTriggered: root.mediaAccentJump = false
    }

    // While no tint is visible the colour is set at once; afterwards it glides.
    Behavior on mediaAccent {
        enabled: root.mediaAccentStrength > 0.02 && !root.mediaAccentJump && root.motion.global.motionEnabled

        ColorAnimation {
            duration: 900
            easing.type: Easing.InOutQuad
        }
    }

    property real mediaAccentStrength: mediaAccentOn ? 1.0 : 0.0

    Behavior on mediaAccentStrength {
        enabled: root.motion.global.motionEnabled

        NumberAnimation {
            duration: 700
            easing.type: Easing.InOutQuad
        }
    }

    // `base` moved towards the artwork colour (see PillColorSettings.tinted).
    function mediaTinted(base, weight) {
        return pillColors.tinted(base, weight)
    }

    // Dashboard accents (ring arcs, chart lines, header chip).
    readonly property color dashboardAccent: mediaTinted(popupColors.common.accent, 1.0)

    // The container pair already follows the cover and is contrast-checked (AccentDerive); tinting it again
    // undid that check (header text down to 2.9:1; R67).
    readonly property color dashboardAccentContainer: popupColors.common.accentContainer

    readonly property color dashboardTextOnAccentContainer: popupColors.common.textOnAccentContainer

    // =================================
    // PILL COLOR SYSTEM
    // =================================

    property PillColorSettings pillColors: PillColorSettings {
        themeId: root.paletteKey
        appearanceMode: root.appearanceMode

        mediaAccent: root.mediaAccent
        mediaStrength: root.mediaAccentStrength
    }

    readonly property bool isDarkAppearance: appearanceMode !== "light"

    // Settings > Accessibility > Contrast, for colours that are not the theme's.
    readonly property bool highContrast: root.preferences.contrastLevel === "high"

    // =================================
    // POPUP COLOR SYSTEM
    // =================================

    property PopupColorSettings popupColors: PopupColorSettings {
        themeId: root.paletteKey
        appearanceMode: root.appearanceMode

        sharedSurfaceColor: root.idleColors.surfaceColor

        mediaAccent: root.mediaAccent
        mediaStrength: root.mediaAccentStrength
    }

    // =================================
    // LIQUID GLASS (R76)
    // =================================

    property GlassSettings glass: GlassSettings {
        preferences: root.preferences
        dark: root.isDarkAppearance
        surface: root.idleColors.surfaceColor
        palette: root.popupColors.resolvedPalette
        accent: root.popupColors.common.accent
        highContrast: root.highContrast
        blurs: root.hyprlandBlurs
        lowResource: root.preferences.lowResourceMode
        onBattery: root.onBattery
    }

    // The computer runs on its battery (set by the shell).
    property bool onBattery: false

    // Hyprland blurs what is behind windows and panels (set by the shell).
    property bool hyprlandBlurs: true

    // The popup colours for what lies on the Island, a menu or another pane:
    // see-through ones while those are glass, else `popupColors` itself. What
    // must be solid, as a dialog over a popup, takes `popupColors`.
    readonly property var islandColors: root.glass.on ? Glass.onPane(root.popupColors.resolvedPalette, root.appearanceMode) : root.popupColors

    // The date and other quiet text of the resting Island.
    readonly property color islandDateColor: root.glass.on ? root.islandColors.common.secondaryText : root.idleColors.dateColor

    // =================================
    // SEMANTIC COLOR TOKENS
    // =================================


    readonly property color surfaceOutlineColor: colorManager.surfaceOutline

    // Keep neutral text foreground tied to the active appearance mode.
    // This avoids falling back to Qt Quick's default black text if a
    // downstream palette binding is unavailable during component creation.
    readonly property color textOnSurfaceColor: isDarkAppearance ? "#FFFFFF" : "#1A202A"

    // =================================
    // ACCENT
    // =================================

    // Follows the artwork accent, like every other accent token.
    readonly property color textOnAccentColor: popupColors.common.textOnAccent

    // =================================
    // INTERACTION STATES
    // =================================

    // =================================
    // SEMANTIC STATUS COLORS
    // =================================

    // =================================
    // TYPOGRAPHY TOKENS
    // =================================

    // The interface font chosen in Settings > Appearance; empty means the
    // system's sans-serif font.
    property string fontFamily: root.preferences.interfaceFont !== "" ? root.preferences.interfaceFont : "sans-serif"
    property real letterSpacing: 0

    // Settings > Accessibility (R53): bold text and larger text. Both apply
    // to the Settings window, whose layout grows with its text; the Island
    // keeps its fixed geometry.
    readonly property bool boldText: root.preferences.boldText === true
    property int normalFontWeight: boldText ? Font.Medium : Font.Normal
    property int mediumFontWeight: boldText ? Font.DemiBold : Font.Medium
    readonly property real textScale: {
        const v = Number(root.preferences.textScale)
        return isFinite(v) ? Math.max(1, Math.min(1.3, v)) : 1
    }

    function textSize(px) {
        return Math.round(px * root.textScale)
    }

    // Settings > Accessibility > Hearing: the Island flashes for a new notification.
    readonly property bool visualAlert: root.preferences.visualAlert === true

    // =================================
    // UNIVERSAL PILL GEOMETRY TOKENS
    // =================================

    property real pillVerticalPaddingEm: 0.5
    property real pillHorizontalPaddingEm: 1.0

    property real adaptivePillMaximumWidth: 360

    // =================================
    // ICON PACK
    // =================================

    // Custom packs should provide SVGs in this directory and, optionally,
    // a "light" subdirectory for light appearance variants.
    property string iconPackDirectory: "assets/icons"
    property bool useOsLogoForSystemButton: true

    // =================================
    // OPERATING SYSTEM LOGO
    // =================================

    function osLogoSourceFor(id) {
        return Qt.resolvedUrl(OsLogoCatalog.sourceFor(id))
    }

    readonly property url resolvedOsLogoSource: osLogoSourceFor(root.preferences.osLogoId)

    // Icons are drawn once in white; AdaptiveIcon tints them for the theme.
    // Icon styles (R61): IconStyleManager, set by the shell. Every UI icon
    // goes through iconUrl(key) (key = its path under assets/icons without
    // ".svg"): the chosen style's drawing or a swapped one, else the
    // built-in Lucide file. The battery and the OS logo are not included.
    property var iconStyles: null

    function iconUrl(key) {
        const styled = root.iconStyles ? root.iconStyles.source(key) : ""
        return styled !== "" ? styled : Qt.resolvedUrl(iconPackDirectory + "/" + String(key) + ".svg")
    }

    // An icon as one style draws it, for Settings previews ("" while that
    // style's file is still being read).
    function iconUrlIn(styleId, key) {
        if (String(styleId) === "lucide")
            return Qt.resolvedUrl(iconPackDirectory + "/" + String(key) + ".svg")
        return root.iconStyles ? root.iconStyles.sourceIn(styleId, key) : ""
    }

    // False only for a picture of your own with tinting off. Takes the URL
    // an icon shows (AdaptiveIcon asks with its source).
    function iconTintedUrl(url) {
        const u = String(url)
        if (!root.iconStyles || u.indexOf("file://") !== 0)
            return true
        const o = root.iconStyles.overrides
        for (const k in o) {
            if (o[k].file && "file://" + encodeURI(o[k].file) === u)
                return o[k].tint === true
        }
        return true
    }

    // App icons (Spotlight, tray, notifications): the chosen icon theme's
    // picture (AppIconThemeManager, set by the shell), else the system's.
    property var appIcons: null

    function appIconUrl(name, fallback) {
        const themed = root.appIcons ? root.appIcons.lookup(name) : ""
        return themed !== "" ? themed : Quickshell.iconPath(String(name), fallback)
    }

    // The icon of the app a window belongs to, from its class; "" when neither
    // the app nor the icon theme has one (Quickshell would show an empty picture).
    function windowIconUrl(app) {
        const entry = DesktopEntries.heuristicLookup(String(app))
        const name = entry && entry.icon ? entry.icon : String(app)
        const url = root.appIconUrl(name, "application-x-executable")

        return url.indexOf("?fallback=") > 0 && Quickshell.iconPath(name, true) === "" && Quickshell.iconPath("application-x-executable", true) === "" ? "" : url
    }

    // A tray item's icon: "image://icon/<name>" can come from the chosen
    // theme; a picture the app sends stays as it is.
    function trayIconUrl(value) {
        const themed = root.appIcons ? root.appIcons.lookup(value) : ""
        return themed !== "" ? themed : value
    }

    function generalIconSource(name) {
        return iconUrl(String(name))
    }

    readonly property url systemInfoIconSource: iconUrl("system-info")

    readonly property url weatherIconSource: iconUrl("weather")

    readonly property url controlCentreIconSource: iconUrl("control-centre")

    readonly property url keyboardIconSource: iconUrl("keyboard")

    // Keyboard layout abbreviations
    property var keyboardLayoutCodes: ({
        "english": "EN",
        "arabic": "AR",
        "indonesian": "ID",
        "german": "DE",
        "french": "FR",
        "spanish": "ES",
        "russian": "RU",
        "persian": "FA",
        "turkish": "TR"
    })

    // =================================
    // GEOMETRY TOKENS
    // =================================

    // =================================
    // CONCENTRIC CORNER RADIUS SYSTEM
    // =================================

    
    // =================================
    // UNIVERSAL LAYOUT ENGINE API
    // =================================

    function concentricRadius(
        parentRadius,
        inset,
        childWidth,
        childHeight
    ) {
        return LayoutMath.concentricRadius(parentRadius, inset, childWidth, childHeight)
    }


    // Card inside a rounded surface: outer - inset, at least 14 px (R62).
    function nestedRadius(outer, inset, floor) {
        return LayoutMath.nestedRadius(outer, inset, floor)
    }

    // Row, chip or button inside a card: outer - inset, at least 10 px.
    function rowRadius(outer, inset) {
        return LayoutMath.rowRadius(outer, inset)
    }

    // =================================
    // UNIVERSAL POPUP CONTENT GEOMETRY
    // =================================

    property real popupContentPaddingRatio: 0.75

    readonly property real popupContentPaddingMinimum: spacingUnit * 2

    readonly property real popupContentPaddingMaximum: spacingUnit * 6

    function concentricPopupPadding(
        parentRadius,
        outerInset,
        availableWidth,
        availableHeight
    ) {
        return LayoutMath.concentricPadding(
            parentRadius,
            outerInset,
            popupContentPaddingRatio,
            popupContentPaddingMinimum,
            popupContentPaddingMaximum,
            availableWidth,
            availableHeight
        )
    }


    // =================================
    // UNIVERSAL POPUP RADIUS SYSTEM
    // =================================

    property int popupNestedInset: 4

    function popupContentRadius(
        outerRadius,
        contentInset,
        depth,
        childWidth,
        childHeight
    ) {
        const totalInset = Math.max(0, contentInset) + Math.max(0, depth) * popupNestedInset

        // Cards (depth 0) keep at least 14 px, deeper rows at least 10 px,
        // and never more than half their smaller side.
        return LayoutMath.floorRadius(
            concentricRadius(outerRadius, totalInset),
            depth > 0 ? LayoutMath.ROW_RADIUS_FLOOR : LayoutMath.CARD_RADIUS_FLOOR,
            childWidth,
            childHeight
        )
    }

    function capsuleRadius(width, height) {
        return LayoutMath.capsuleRadius(width, height)
    }

    function capTopGap(boxHeight, lineHeight, ascent, capitalHeight) {
        return LayoutMath.capTopGap(boxHeight, lineHeight, ascent, capitalHeight)
    }

    function baselineBottomGap(boxHeight, lineHeight, ascent) {
        return LayoutMath.baselineBottomGap(boxHeight, lineHeight, ascent)
    }

    function opticalBalanceOffset(topGap, bottomGap) {
        return LayoutMath.opticalBalanceOffset(topGap, bottomGap)
    }

    function pillGeometry(
        fontPixelSize,
        lineHeight,
        capitalHeight
    ) {
        return LayoutMath.pillGeometry(
            fontPixelSize,
            lineHeight,
            capitalHeight,
            pillVerticalPaddingEm,
            pillHorizontalPaddingEm
        )
    }


    property int pillHeight: 30
    property real pillRadiusRatio: 0.5
    property bool surfaceOutlineEnabled: root.preferences.surfaceOutlineEnabled
    property real surfaceOutlineWidth: root.preferences.surfaceOutlineWidth
    property int horizontalPadding: 10
    property int topOffset: root.preferences.topOffset

    // =================================
    // SHAPE (R72)
    // =================================

    // Settings > Island > Shape: "round", "squircle" or "notch". It is for the
    // Island, its pills, popups and their cards, all drawn by SmoothRectangle.
    readonly property string cornerStyle: CornerShape.style(root.preferences.cornerStyle)
    readonly property real cornerSmoothness: cornerStyle === "round" ? 0 : CornerShape.unit(root.preferences.cornerSmoothness / 100)

    // Scales the corners of every popup. Their paddings are made from the
    // unscaled ones, so nothing in a popup moves.
    readonly property real popupCornerScale: root.preferences.popupCornerSize / 100

    // A notch hangs from the edge of the screen. 0 to 1: how much of one the
    // Island is, while it turns into a notch or back.
    readonly property bool notch: cornerStyle === "notch"
    property real notchAmount: notch ? 1 : 0

    // Hyprland loads DynoShell's config (HyprlandConfigManager): Settings then
    // does not ask for lines in the person's own hyprland.lua.
    property bool hyprlandOurs: false

    // False until the settings file is read, so that the Island starts in its
    // shape and does not turn into it.
    property bool settled: true

    Behavior on notchAmount {
        enabled: root.settled && root.motion.global.motionEnabled

        NumberAnimation {
            duration: 320
            easing.type: Easing.InOutCubic
        }
    }

    // Where the Island begins, from the top of the screen.
    readonly property real islandTop: topOffset * (1 - notchAmount)

    // A resting notch is a little taller than the pills, which then float this
    // far from the edge of the screen.
    readonly property int notchPillInset: 4
    readonly property real pillInset: notchPillInset * notchAmount
    readonly property int restingHeight: pillHeight + (notch ? 2 * notchPillInset : 0)
    readonly property real hoveredHeight: notch ? Math.max(expandedHeight, restingHeight + 8) : expandedHeight
    // =================================
    // IDLE WORKSPACE SPACING
    // =================================

    // User-adjustable window spacing.
    // This will be exposed in Settings GUI.
    property int idleWindowGap: root.preferences.idleWindowGap

    // Current Hyprland top outer-gap compensation.
    property int idleWorkspaceTopGapCompensation: 25

    readonly property int idleReservedTopHeight:
        Math.max(1, Math.ceil((notch ? restingHeight - pillHeight : topOffset) + expandedHeight + idleWindowGap - idleWorkspaceTopGapCompensation))

    // =================================
    // SETTINGS WINDOW GEOMETRY
    // =================================

    property int settingsWindowRadius: 28

    property int settingsWindowInset: 12
    property int settingsWindowGap: 12

    property int settingsSidebarWidth: 196

    property int settingsPageInset: 16

    // A name with a folder is an icon from there: "control-centre/lock".
    function settingsIconSource(name) {
        const icon = String(name)
        return iconUrl(icon.indexOf("/") < 0 ? "settings/" + icon : icon)
    }

    // Idle transient states (level HUD and mini media display).
    property bool idleHudEnabled: root.preferences.idleHudEnabled
    property bool idleMediaMiniEnabled: root.preferences.idleMediaMiniEnabled
    property bool waveformPillEnabled: root.preferences.waveformPillEnabled

    // Parts around the Island that can be turned off (Settings > Island).
    property bool sidePillsTuckAway: root.preferences.sidePillsTuckAway
    property bool workspacePillEnabled: root.preferences.workspacePillEnabled
    property bool workspaceBadgeEnabled: root.preferences.workspaceBadgeEnabled
    property bool windowPillEnabled: root.preferences.windowPillEnabled
    property bool windowPillState: root.preferences.windowPillState
    property bool windowPillLayout: root.preferences.windowPillLayout
    property bool windowPillMode: root.preferences.windowPillMode
    property bool windowPillMinimised: root.preferences.windowPillMinimised
    property bool systemTrayEnabled: root.preferences.systemTrayEnabled
    property bool privacyDotsEnabled: root.preferences.privacyDotsEnabled
    property bool chargeIndicatorEnabled: root.preferences.chargeIndicatorEnabled
    property bool mediaAccentEnabled: root.preferences.mediaAccentEnabled

    property int idleHudWidth: 230

    // Gap between the round cover and the surface edge (idle and pill module).
    property int idleMediaArtPadding: root.preferences.idleMediaArtPadding

    // Cover and waveform on the ends of the idle surface and of the pill module.
    readonly property int mediaWaveBars: 5
    readonly property real mediaWaveBarWidth: 2.5
    readonly property real mediaWaveBarSpacing: 2.5
    readonly property real mediaWaveWidth: mediaWaveBars * mediaWaveBarWidth + (mediaWaveBars - 1) * mediaWaveBarSpacing

    // Corner ratio of the cover when the idle surface is hovered: a rounded
    // square (0.5 would be a circle, which is the compact shape).
    readonly property real mediaCoverHoverRatio: 0.30

    // Corner radius of the hovered idle surface (see LayoutMath.hoverSurfaceRadius).
    function hoverSurfaceRadius(media, surfaceWidth, surfaceHeight) {
        return LayoutMath.hoverSurfaceRadius(
            media,
            effectiveHoverContentScale,
            hoverContentHeaderHeight,
            hoverContentVerticalInset,
            hoverContentBlockHeight,
            mediaCoverHoverRatio,
            surfaceWidth,
            surfaceHeight
        )
    }

    // Cover size and edge margin between rest (0) and hovered (1).
    function mediaCover(progress, restArt, restEdge) {
        return LayoutMath.mediaCover(progress, restArt, restEdge, hoverContentBlockHeight, hoverContentVerticalInset)
    }

    function mediaDecor(surfaceHeight, trailingPad) {
        return LayoutMath.mediaDecor(surfaceHeight, idleMediaArtPadding, itemSpacing, trailingPad, mediaWaveWidth)
    }

    // Idle hover geometry.
    property int hoverHorizontalPadding: 22
    property int hoverAreaPaddingX: 24
    property int hoverAreaPaddingY: 8
    property int hoverMinWidth: 120

    // Spacing scale.
    property int spacingUnit: 4
    property int itemSpacing: 8
    property int dateSpacing: root.preferences.dateSpacing

    // Idle hover content geometry.
    property int hoverContentVerticalInset: root.preferences.hoverContentVerticalInset
    property int hoverContentHeaderHeight: 22

    // Header row + date row: the text block next to the cover. Hovered, the
    // cover is exactly this tall.
    readonly property real hoverContentBlockHeight:
        hoverContentHeaderHeight
        + dateSpacing
        + Math.max(dateFontSize + 2, 12)

    // Manual trim added to the computed optical balance (see IdleContent).
    property real hoverContentOpticalOffset: 0

    // Idle content.
    property int logoSize: 16
    property int clockFontSize: 14
    property int dateFontSize: 10
    // Hours and minutes of every clock, from Settings > Date & Time.
    property string clockSeparator: root.preferences.clockSeparator
    readonly property bool clockHour12: root.preferences.clockHourFormat === "12"
    // Seconds only on the Island (its clock then ticks every second); the
    // lock screen and the calendar keep hours and minutes.
    readonly property bool clockShowSeconds: root.preferences.clockShowSeconds === true
    readonly property string clockFormat: ClockFormat.timeFormat(root.clockSeparator, root.clockHour12, false)
    readonly property string idleClockFormat: ClockFormat.timeFormat(root.clockSeparator, root.clockHour12, root.clockShowSeconds)
    property string dateFormat: ClockFormat.dateFormat(root.preferences.dateStyle)
    property real hoverContentScale: root.preferences.hoverContentScale

    readonly property real effectiveHoverContentScale:
    motion.global.lowResourceMode
    ? 1.0 + (hoverContentScale - 1.0) * 0.5
    : hoverContentScale

   readonly property real expandedHeight:
    Math.ceil((hoverContentBlockHeight + hoverContentVerticalInset * 2) * effectiveHoverContentScale)

    // Pill Module geometry.
    property int moduleHeight: 44
    property int moduleHorizontalPadding: 12
    property int moduleSpacing: 4
    property int moduleItemPadding: 2

    // =================================
    // SYSTEM TRAY GEOMETRY
    // =================================

    property int systemTrayHeight: pillHeight

    // Reveal shortly before Idle morph completes.
    property real systemTrayRevealProgress: 0.82

    // System Tray fade-in/fade-out duration.
    property int systemTrayFadeDuration: 160
    property int systemTrayIconSize: 16

    property int systemTrayGap: 8

    property int systemTrayMaxVisibleItems: 3

    property int systemTrayExpandIconSize: 13

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    property int notificationCentreHeight: systemTrayHeight
    property int notificationCentreGap: systemTrayGap
    property int notificationCentreIconSize: 16

    // =================================
    // NOTIFICATION CENTRE POPUP (opens out of the island)
    // =================================

    property int notificationsPopupWidth: root.preferences.notificationsPopupWidth
    property int notificationsPopupGap: root.preferences.popupGap
    property int notificationsPopupOuterInset: 16
    property int notificationsPopupRadius: 36
    property int notificationsPopupPadding: 16
    // The coloured header card (R56).
    property int notificationsPopupHeaderHeight: 58
    property int notificationsPopupSectionSpacing: 10

    // The list scrolls past this height.
    property int notificationsPopupMaxListHeight: 540

    // Notification list.
    property int notificationsPopupRowHeight: 80
    property int notificationsPopupRowSpacing: 8
    property int notificationsPopupGroupHeaderHeight: 30
    property int notificationsPopupMaxRows: 8

    // Typography.
    property int notificationCentreHeaderFontSize: 15
    property int notificationCentreAppFontSize: 11
    property int notificationCentreSummaryFontSize: 12
    property int notificationCentreBodyFontSize: 11

    // =================================
    // NOTIFICATION BANNER (the resting island grows into it)
    // =================================

    property int notificationBannerWidth: 380
    property int notificationBannerPadding: 12
    property int notificationBannerRadius: 26

    // Text block and action row heights inside the banner.
    property int notificationBannerContentHeight: 46
    property int notificationBannerActionHeight: 28

    // Pill Module typography.
    property int moduleClockFontSize: 13
    property int moduleDateFontSize: 11
    property int moduleTextFontSize: 11
    readonly property string moduleClockFormat: root.idleClockFormat
    property string moduleDateFormat: "ddd, dd MMM"

    // Delayed module collapse.
    property int moduleCloseDelay: root.preferences.moduleCloseDelay

    
    // =================================
    // SYSTEM DASHBOARD
    // =================================

    property int dashboardPopupWidth: root.preferences.dashboardPopupWidth

    property int dashboardPopupGap: root.preferences.dashboardPopupGap
    property int dashboardPopupOuterInset: 20
    property int dashboardPopupRadius: 32

    property int dashboardPopupPadding: 16
    property int dashboardPopupHeaderHeight: 34

    property int dashboardPopupCardSpacing: 8

    // Fixed rows of the dashboard. The popup is exactly as tall as its content
    // (LayoutMath.dashboardLayout); the gauge row follows the popup width.
    // `dashboardInfoRows` is the number of hardware chip rows (4 chips, 2 columns).
    readonly property int dashboardIdentityHeight: 64
    readonly property int dashboardLiveHeight: 98
    readonly property int dashboardInfoRowHeight: 46
    readonly property int dashboardInfoRows: 2

    readonly property var dashboardLayout:
        LayoutMath.dashboardLayout(
            dashboardPopupWidth,
            dashboardPopupPadding,
            dashboardPopupCardSpacing,
            dashboardPopupHeaderHeight,
            dashboardIdentityHeight,
            dashboardLiveHeight,
            dashboardInfoRowHeight,
            dashboardInfoRows
        )

    readonly property real dashboardGaugeHeight: dashboardLayout.gauge
    readonly property real dashboardPopupHeight: dashboardLayout.height

    property int dashboardPopupTitleFontSize: 15
    property int dashboardPopupLabelFontSize: 11
    property int dashboardPopupValueFontSize: 11

    // =================================
    // SPOTLIGHT SEARCH
    // =================================

    property bool spotlightPopupMatchModuleWidth: root.preferences.spotlightPopupMatchModuleWidth

    property int spotlightPopupWidth: root.preferences.spotlightPopupWidth
    property int spotlightPopupHeight: root.preferences.spotlightPopupHeight

    property int spotlightPopupGap: root.preferences.spotlightPopupGap
    property int spotlightPopupOuterInset: 20
    property int spotlightPopupRadius: 32

    property int spotlightPopupPadding: 16
    property int spotlightPopupSearchHeight: 42

    property int spotlightPopupCategoryHeight: 28
    property int spotlightPopupCategorySpacing: 6
    property int spotlightPopupSectionSpacing: 10

    property int spotlightPopupResultHeight: 50
    property int spotlightPopupMaxResults: 40

    property int spotlightPopupFontSize: 12
    
    // =================================
    // CALENDAR POPUP SETTINGS
    // =================================

    // Window geometry
    property int calendarPopupWidth: root.preferences.calendarPopupWidth
    // Header, month, the chosen day's reminders (R55) and, when chosen, one
    // row of analog world clocks.
    // Exactly the content (header card, month 34, day names 24, six weeks, the
    // day's title 22 and its reminders, 8 between each) plus 16 above and
    // below; the popup centres it, so top and bottom air match (R55).
    property int calendarPopupHeight: root.calendarHeroHeight + 34 + 24 + root.calendarCellSize * 6 + 22
        + root.calendarReminderListHeight + 5 * 8 + 2 * 16
        + (root.calendarWorldClockZones.length > 0 ? 8 + root.calendarWorldClockHeight : 0)
    property int calendarPopupGap: root.preferences.popupGap

    // Calendar layout
    // Equal outer spacing around the calendar.
    property int calendarPopupOuterInset: 20

    // Calendar geometry
    property int calendarPopupRadius: 36

    readonly property real calendarContentPadding:
        concentricPopupPadding(calendarPopupRadius, calendarPopupOuterInset, calendarPopupWidth, calendarPopupHeight)

    property int calendarCellSize: 36
    // The coloured header card: the time, the date and the week (R56).
    readonly property int calendarHeroHeight: 92

    // Localization
    property string calendarLocaleName: "en_GB"
    // The calendar's grid: the first day of the week, week numbers, and the
    // world clocks under it (at most 4 there).
    readonly property string calendarGridLocaleName: ClockFormat.calendarLocale(root.preferences.calendarFirstDay)
    readonly property bool calendarWeekNumbers: root.preferences.calendarWeekNumbers === true
    readonly property var calendarWorldClockZones: root.preferences.calendarWorldClocks === false ? []
        : TimeDate.parseClocks(root.preferences.worldClocksJson).slice(0, 4)
    readonly property int calendarWorldClockHeight: 98
    // Three reminders fit; more scroll.
    readonly property int calendarReminderListHeight: 120

    // =================================
    // WEATHER POPUP SETTINGS
    // =================================

    // Notification schedule and Caffeine timer (persisted, edited in Settings > Notifications and Control Centre).
    property bool dndScheduleEnabled: root.preferences.dndScheduleEnabled
    property string dndScheduleStart: root.preferences.dndScheduleStart
    property string dndScheduleEnd: root.preferences.dndScheduleEnd

    // 0 = keep Caffeine on until it is switched off.
    property int caffeineAutoStopMinutes: root.preferences.caffeineAutoStopMinutes

    // Location, units (persisted preferences, edited in Settings > Weather).
    // An empty country code searches worldwide.
    property string weatherLocationName: root.preferences.weatherLocationName

    property string weatherCountryCode: root.preferences.weatherCountryCode

    // Forecast options
    property int weatherForecastDays: 5
    property int weatherHourlyItems: 12

    property string weatherTemperatureUnit: root.preferences.weatherTemperatureUnit

    property string weatherWindSpeedUnit: root.preferences.weatherWindSpeedUnit

    // Refresh policy
    property int weatherCacheMinutes: 30

    // Popup geometry
    property int weatherPopupWidth: root.preferences.weatherPopupWidth
    property int weatherPopupHeight: 448
    property int weatherPopupGap: root.preferences.popupGap

    property int weatherPopupOuterInset: 20
    property int weatherPopupRadius: 36

    // Loading and refresh
    property bool weatherAutoRefresh: true

    // Condition icon directory

    // Weather API attribution
    readonly property string weatherAttribution: "Weather data by Open-Meteo"

    // Convert WMO weather codes into descriptions.
    function weatherDescription(code) {
        if (code === 0) return "Clear sky"
        if (code === 1) return "Mainly clear"
        if (code === 2) return "Partly cloudy"
        if (code === 3) return "Overcast"

        if (code === 45 || code === 48)
            return "Fog"

        if (code >= 51 && code <= 57)
            return "Drizzle"

        if (code >= 61 && code <= 67)
            return "Rain"

        if (code >= 71 && code <= 77)
            return "Snow"

        if (code >= 80 && code <= 82)
            return "Rain showers"

        if (code === 85 || code === 86)
            return "Snow showers"

        if (code >= 95 && code <= 99)
            return "Thunderstorm"

        return "Unknown conditions"
    }

    // Select the appropriate condition icon.
    function weatherIconFile(code, isDay) {
        if (code === 0)
            return isDay ? "clear-day.svg" : "clear-night.svg"

        // The picture of a few clouds has the sun in it.
        if (code === 1 || code === 2)
            return isDay ? "partly-cloudy.svg" : "clear-night.svg"

        if (code === 3)
            return "cloudy.svg"

        if (code === 45 || code === 48)
            return "fog.svg"

        if (
            (code >= 51 && code <= 67)
            || (code >= 80 && code <= 82)
        )
            return "rain.svg"

        if (
            (code >= 71 && code <= 77)
            || code === 85
            || code === 86
        )
            return "snow.svg"

        if (code >= 95 && code <= 99)
            return "thunderstorm.svg"

        return "partly-cloudy.svg"
    }

    function weatherIconForCode(code, isDay) {
        return iconUrl("weather/" + weatherIconFile(code, isDay).replace(/\.svg$/, ""))
    }

    // =================================
    // POWER MANAGEMENT POPUP
    // =================================

    // Popup geometry
    property int powerPopupWidth: 360
    // Fits the content: the header card, mode title, mode tiles and the
    // battery details, with section spacing and padding.
    readonly property int powerPopupHeight:
        Math.round(
            powerHeroHeight + 18 + powerModeTileHeight + powerBatteryCardHeight
            + 3 * powerPopupSectionSpacing
            + 2 * powerContentPadding
        )
    readonly property int powerHeroHeight: 106
    property int powerBatteryCardHeight: 108
    property int powerPopupGap: root.preferences.popupGap
    
    readonly property real powerContentPadding:
        concentricPopupPadding(powerPopupRadius, powerPopupOuterInset, powerPopupWidth, powerPopupWidth)

    property int powerPopupOuterInset: 20
    property int powerPopupRadius: 36


    // Mode cards
    property int powerModeTileHeight: 82
    property int powerModeTileSpacing: 8
    property int powerPopupSectionSpacing: 10

    // Theme-aware power icons
    function powerModeIconSource(mode) {
        return iconUrl("power/" + String(mode))
    }    

    // =================================
    // INPUT & KEYBOARD POPUP
    // =================================

    property int inputPopupWidth: 500
    property int inputPopupHeight: 440
    property int inputPopupGap: root.preferences.popupGap
    property int inputPopupOuterInset: 20
    property int inputPopupRadius: 30

    // =================================
    // INPUT POPUP — CONTENT GEOMETRY
    // =================================

    readonly property real inputPopupContentPadding:
        concentricPopupPadding(inputPopupRadius, inputPopupOuterInset, inputPopupWidth, inputPopupHeight)

    property int inputPopupSidebarWidth: 126

    // =================================
    // INPUT SIDEBAR
    // =================================

    property int inputSidebarInset: 14

    property int inputSidebarHeadingTop: 14
    property int inputSidebarHeadingHeight: 28
    property int inputSidebarHeadingSpacing: 3
    property int inputSidebarHeadingFontSize: 12
    property real inputSidebarHeadingLetterSpacing: 1

    property int inputSidebarDividerTop: 44
    property int inputSidebarDividerHeight: 1

    property int inputSidebarNavigationInset: 10
    property int inputSidebarNavigationTop: 54
    property int inputSidebarNavigationSpacing: 6

    property int inputSidebarItemContentInset: 10
    property int inputSidebarItemContentSpacing: 9
    property int inputSidebarIconColumnWidth: 20
    property int inputSidebarItemFontSize: 11

    // Concentric nested radius tokens.

    property int inputPopupItemHeight: 44
    property int inputPopupEmojiCellSize: 42

    function inputIconSource(name) {
        return iconUrl("input/" + String(name))
    }

    // Icon dimensions
    property int inputPopupNavigationIconSize: 18
    property int inputPopupSearchIconSize: 16

    // Input popup edge fade.
    property real inputPopupEdgeFadeSize: 36
    property real inputPopupEdgeFadeStrength: 0.96

    // =================================
    // CONTROL CENTRE — GEOMETRY
    // =================================

    property int controlCentreWidth: 400

    property int controlCentreHeaderHeight: 38

    property int controlCentreGap: root.preferences.popupGap
    property int controlCentreOuterInset: 20
    property int controlCentrePadding: 16

    // RESTORED ORIGINAL CONFIGURATION
    property int controlCentreRadius: 34

    property int controlCentreCardSpacing: 10
    property int controlCentreSectionSpacing: 14

    // Collapsed Control Centre: the header and the chosen parts.
    // Excludes optional Power Actions and Details.

    readonly property int controlCentreHeight:
        controlCentrePadding * 2
        + controlCentreHeaderHeight
        + controlCentreParts.reduce((sum, part) =>
            sum + controlCentreSectionSpacing + controlCentrePartHeight(part.id), 0)

    // =================================
    // CONTROL CENTRE — ICONS
    // =================================

    property int controlCentreIconSize: 20

    property int controlCentrePowerButtonSize: 38

    property int controlCentrePowerActionSize: 76
    property int controlCentrePowerActionSpacing: 12
    property int controlCentrePowerActionIconSize: 30

    // =================================
    // CONTROL CENTRE — SYSTEM ACTIONS
    // =================================

    // Commands are argument arrays, not shell strings.
    // This allows SystemActionsManager to execute them safely.

    property var controlCentreSystemCommands: ({
        shutdown: ["systemctl", "poweroff"],
        reboot: ["systemctl", "reboot"],
        suspend: ["systemctl", "suspend"],

        // Disabled until hyprshutdown is installed.
        logout: ["hyprshutdown"],

        lock: ["hyprlock"]
    })

    // =================================
    // SYSTEM ACTION DIALOG COPY
    // =================================

    property var controlCentrePowerDialogCopy: ({

        shutdown: ({
            title: "Shut down?",
            message: "Your computer will be powered off.",
            confirm: "Shut down"
        }),

        reboot: ({
            title: "Restart your computer?",
            message: "Your computer will restart.",
            confirm: "Restart"
        }),

        lock: ({
            title: "The screen could not be locked",
            message: "The lock program did not start.",
            confirm: "Try again"
        }),

        logout: ({
            title: "Log out?",
            message: "Your current desktop session will end.",
            confirm: "Log out"
        }),

        fallback: ({
            title: "Confirm action",
            message: "",
            confirm: "Confirm"
        })
    })

    // =================================
    // CONTROL CENTRE — DIALOGS
    // =================================

    property int controlCentreDialogInset: 12
    property int controlCentreDialogContentInset: 14
    property int controlCentreDialogSpacing: 8

    property int controlCentreDialogButtonWidth: 82
    property int controlCentreDialogButtonHeight: 28

    property int controlCentreDialogTitleFontSize: 14
    property int controlCentreDialogFontSize: 11

    property real controlCentreDialogBackdropOpacity: 0.76

    // =================================
    // CONTROL CENTRE — ICON ASSETS
    // =================================


    function controlCentreAssetIconSource(name) {
        return iconUrl("control-centre/" + String(name))
    }

    
    // =================================
    // CONTROL CENTRE — SEMANTIC COLORS
    // =================================

    // Card hierarchy.
    // Typography.
    // Accent.
    // Borders and progress.
    // =================================
    // CONTROL CENTRE — COMPONENT SIZES
    // =================================

    property int controlCentreConnectivityHeight: 68

    // =================================
    // CONNECTIVITY DEVICE LIST
    // =================================

    property int controlCentreDeviceRowHeight: 40
    property int controlCentreDeviceRowSpacing: 4

    // Maximum number of simultaneously visible devices.
    property int controlCentreDeviceVisibleCount: 3

    property int controlCentreDeviceEmptyStateHeight: 52

    property int controlCentreDeviceEdgeFadeSize: 24
    property real controlCentreDeviceEdgeFadeStrength: 0.96

    property int controlCentreQuickToggleHeight: 76


    // =================================
    // QUICK TOGGLE CONFIGURATION
    // =================================

    property int controlCentreQuickToggleSpacing: 8
    property int controlCentreQuickToggleIconSize: 30


    // What the Control Centre shows, in order (Settings > Control Centre).
    readonly property var controlCentreParts: ControlCentreLayout.parts(root.preferences.controlCentreParts)
    readonly property var controlCentreQuickToggleItems: ControlCentreLayout.buttons(root.preferences.controlCentreButtons)
    property bool controlCentreButtonNames: root.preferences.controlCentreButtonNames

    readonly property var controlCentreQuickToggleGrid: ControlCentreLayout.grid(controlCentreQuickToggleItems.length)
    // The words under a button, with the space above them.
    readonly property int controlCentreQuickToggleNameHeight: controlCentreButtonNames ? 20 : 0
    readonly property int controlCentreQuickToggleRowHeight: controlCentreQuickToggleHeight + (controlCentreButtonNames ? 8 : 0)
    readonly property int controlCentreButtonsHeight:
        controlCentreQuickToggleGrid.rows * (controlCentreQuickToggleRowHeight + controlCentreQuickToggleSpacing)
        - controlCentreQuickToggleSpacing

    function controlCentrePartHeight(id) {
        switch (id) {
        case "media": return controlCentreMediaHeight
        case "levels": return controlCentreLevelsHeight
        case "connections": return controlCentreConnectivityHeight
        default: return controlCentreButtonsHeight
        }
    }

    // Compact card (thumbnail) or large card (blurred artwork background).
    property bool controlCentreMediaLarge: root.preferences.controlCentreMediaLarge

    readonly property int controlCentreMediaHeight: controlCentreMediaLarge ? 172 : 112

    // Volume + brightness card: two 34 px rows, 6 px gap, 10 px padding.
    property int controlCentreLevelsHeight: 94
    // =================================
    // CONNECTIVITY DETAILS LAYOUT
    // =================================

    property int controlCentreDetailsHeaderHeight: 30
    property int controlCentreDetailsHeaderFontSize: 15
    property int controlCentreDetailsActionsHeight: 34
    property int controlCentreDetailsContentSpacing: 8

    property real controlCentreExpandedDimOpacity: 0.40

    // =================================
    // CONNECTIVITY INTERACTIONS
    // =================================

    // iOS-style connectivity switch
    property int controlCentreRadioToggleWidth: 52
    property int controlCentreRadioToggleHeight: 30
    property int controlCentreRadioToggleThumbSize: 22
    property int controlCentreRadioToggleInset: 4
    property int controlCentreRadioToggleBorderWidth: 1

    // Scan action.
    property int controlCentreScanButtonSize: 32
    property int controlCentreScanIconSize: 18

    // Connectivity availability state.
    property real controlCentreUnavailableOpacity: 0.45

    // Maximum scan duration in milliseconds.
    property int controlCentreScanTimeout: 25000

    // Automatically calculate the height needed
    // for the configured number of visible devices.

    readonly property int controlCentreConnectivityDetailsHeight:
        controlCentrePadding * 2
        + controlCentreDetailsHeaderHeight
        + controlCentreDetailsActionsHeight
        + controlCentreDetailsContentSpacing * 2
        + controlCentreDeviceVisibleCount * controlCentreDeviceRowHeight
        + Math.max(0, controlCentreDeviceVisibleCount - 1) * controlCentreDeviceRowSpacing


    // =================================
    // CONTROL CENTRE — MEDIA PLAYER
    // =================================

    // Artwork geometry.
    property int controlCentreMediaArtworkInset: 12

    // Content geometry.
    property int controlCentreMediaContentGap: 12
    property int controlCentreMediaInfoSpacing: 4

    // Playback controls.
    property int controlCentreMediaControlButtonSize: 28
    property int controlCentreMediaControlSpacing: 8
    property int controlCentreMediaIconSize: 22
    property int controlCentreMediaPrimaryIconSize: 26

    readonly property int controlCentreMediaControlsWidth:
        controlCentreMediaControlButtonSize * 3
        + controlCentreMediaControlSpacing * 2

    property real controlCentreMediaDisabledOpacity: 0.48

    // Gaussian-style artwork blur.
    property real controlCentreMediaBlurAmount: 0.85
    property int controlCentreMediaBlurMax: 40

    // Large card: how much the blurred artwork is darkened (brightness
    // offset) and an additional black scrim on top.
    property real controlCentreMediaDarken: 0.3
    property real controlCentreMediaScrimOpacity: 0.5

    // Progress indicator.
    property int controlCentreMediaProgressHeight: 6

    // Typography.
    property int controlCentreMediaTitleFontSize: 13
    property int controlCentreMediaArtistFontSize: 11
    property int controlCentreMediaAlbumFontSize: 11


}
