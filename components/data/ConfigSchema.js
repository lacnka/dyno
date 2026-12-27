.pragma library

// Declarative description of every persisted preference: type, default and
// constraints. It must list exactly the properties of the JsonAdapter in
// shell.qml (same names, types and defaults); scripts/validate-static.py
// enforces that, so there is one place to look when a preference is added.
//
//   t: "bool" | "int" | "real" | "string"
//   d: default value
//   min / max: numeric range (values outside are clamped)
//   oneOf: allowed strings
//   pattern: regular expression a string must match
//   maxLength: longest accepted string

var HHMM = "^([01]\\d|2[0-3]):[0-5]\\d$"

// A colour of ThemeTints.js (R70): "#RRGGBB", "black", "white" or a theme colour, with a tint strength.
var TINT = "^(#[0-9A-Fa-f]{6}|black|white|theme(-(light|dark|left|right|opposite))?)(~(100|[1-9]?[0-9]))?$"

var SCHEMA = [
    { k: "osLogoId", t: "string", d: "cachyos", maxLength: 64 },
    // Icon styles (R61): the style id, single-icon swaps, and the icon theme for app icons ("" = the system's).
    { k: "iconStyle", t: "string", d: "lucide", pattern: "^[a-z0-9-]{1,40}$" },
    { k: "iconOverridesJson", t: "string", d: "{}", maxLength: 32768 },
    { k: "appIconTheme", t: "string", d: "", pattern: "^[A-Za-z0-9 ._+-]{0,128}$" },
    // Ringtones (R63): sounds for events, the pack, volume, quiet rules, alarms.
    { k: "soundsEnabled", t: "bool", d: true },
    // Every pack of Ringtones.PACKS; ringtones.test.cjs fails if the two lists differ (R67).
    { k: "soundPack", t: "string", d: "glass", oneOf: ["glass", "wood", "bubbles", "bells", "kalimba", "aurora",
        "acorn", "timber", "lilac", "tropic", "felt", "parlor", "lullaby", "nocturne", "belfry", "windchime", "halo",
        "prism", "lyre", "sakura", "mbira", "willow", "reed", "mist", "cumulus", "dewdrop", "pixel", "neon", "byte",
        "orbit"] },
    { k: "soundVolume", t: "int", d: 70, min: 0, max: 100 },
    { k: "soundEventsJson", t: "string", d: "{}", maxLength: 32768 },
    { k: "soundAppTonesJson", t: "string", d: "{}", maxLength: 32768 },
    { k: "soundUiClicks", t: "bool", d: false },
    { k: "soundDndMutes", t: "bool", d: true },
    { k: "soundQuietHours", t: "bool", d: false },
    { k: "soundQuietFrom", t: "string", d: "22:00", pattern: HHMM },
    { k: "soundQuietTo", t: "string", d: "07:00", pattern: HHMM },
    { k: "soundQuietFullscreen", t: "bool", d: true },
    { k: "alarmsJson", t: "string", d: "[]", maxLength: 65536 },
    { k: "alarmRiseSeconds", t: "int", d: 30, min: 0, max: 120 },
    { k: "alarmSnoozeMinutes", t: "int", d: 9, min: 1, max: 60 },
    { k: "alarmRingMinutes", t: "int", d: 10, min: 1, max: 60 },
    { k: "accentThemeId", t: "string", d: "amber", maxLength: 64 },
    { k: "appearanceMode", t: "string", d: "dark", oneOf: ["dark", "light"] },
    { k: "customAccentColor", t: "string", d: "#4F8CFF", pattern: "^#[0-9A-Fa-f]{6}$" },
    { k: "surfaceTint", t: "string", d: "none", oneOf: ["none", "subtle", "strong"] },
    { k: "contrastLevel", t: "string", d: "standard", oneOf: ["standard", "high"] },
    { k: "darkSurfaceStyle", t: "string", d: "black", oneOf: ["black", "graphite"] },

    // Liquid glass for the Island, its pills, popups and menus (R76).
    { k: "glassEnabled", t: "bool", d: false },
    { k: "glassPills", t: "bool", d: true },
    { k: "glassPopups", t: "bool", d: true },
    { k: "glassMenus", t: "bool", d: true },
    { k: "glassClearness", t: "int", d: 40, min: 0, max: 100 },
    { k: "glassPopupClearness", t: "int", d: 40, min: 0, max: 100 },
    { k: "glassReadable", t: "bool", d: true },
    { k: "glassColour", t: "string", d: "theme", pattern: TINT },
    { k: "glassColourStrength", t: "int", d: 0, min: 0, max: 100 },
    { k: "glassGrain", t: "int", d: 0, min: 0, max: 100 },
    { k: "glassLight", t: "int", d: 60, min: 0, max: 100 },
    { k: "glassLightAngle", t: "int", d: 330, min: 0, max: 355 },
    { k: "glassFarLight", t: "int", d: 55, min: 0, max: 100 },
    { k: "glassRimWidth", t: "int", d: 100, min: 50, max: 300 },
    { k: "glassRimColour", t: "string", d: "white", pattern: TINT },
    { k: "glassThickness", t: "int", d: 50, min: 0, max: 100 },
    { k: "glassRainbow", t: "int", d: 0, min: 0, max: 100 },
    { k: "glassXray", t: "bool", d: false },
    { k: "glassSolidOnBattery", t: "bool", d: false },
    // The look the person had made before picking a ready-made one (Glass.lookText).
    { k: "glassOwnLook", t: "string", d: "", maxLength: 1024 },

    { k: "shadowEnabled", t: "bool", d: true },
    { k: "shadowColor", t: "string", d: "theme~70", pattern: TINT },
    { k: "shadowOpacity", t: "real", d: 0.28, min: 0, max: 1 },
    { k: "shadowBlur", t: "real", d: 24, min: 0, max: 48 },
    { k: "shadowSpread", t: "real", d: 0, min: 0, max: 16 },
    { k: "shadowOffsetX", t: "real", d: 0, min: -24, max: 24 },
    { k: "shadowOffsetY", t: "real", d: 8, min: -24, max: 24 },

    // The corners of the Island, its pills and popups (R72).
    { k: "cornerStyle", t: "string", d: "squircle", oneOf: ["round", "squircle", "notch"] },
    { k: "cornerSmoothness", t: "int", d: 60, min: 0, max: 100 },
    { k: "popupCornerSize", t: "int", d: 100, min: 40, max: 130 },

    { k: "topOffset", t: "int", d: 15, min: 8, max: 48 },
    { k: "clockSeparator", t: "string", d: ".", oneOf: [".", ":"] },
    { k: "clockHourFormat", t: "string", d: "24", oneOf: ["24", "12"] },
    { k: "clockShowSeconds", t: "bool", d: false },
    { k: "dateStyle", t: "string", d: "short", oneOf: ["short", "weekday-day", "day-month", "month-day", "weekday", "long", "numeric-dmy", "numeric-mdy", "iso"] },
    { k: "calendarFirstDay", t: "string", d: "monday", oneOf: ["monday", "sunday"] },
    { k: "calendarWeekNumbers", t: "bool", d: false },
    { k: "calendarWorldClocks", t: "bool", d: true },
    { k: "worldClocksJson", t: "string", d: "[]", maxLength: 1024 },
    { k: "idleWindowGap", t: "int", d: 6, min: 0, max: 32 },
    { k: "dashboardPopupGap", t: "int", d: 12, min: 0, max: 40 },
    { k: "spotlightPopupGap", t: "int", d: 12, min: 0, max: 40 },
    { k: "hoverContentScale", t: "real", d: 1.2, min: 1, max: 1.4 },
    { k: "hoverContentVerticalInset", t: "int", d: 8, min: 0, max: 12 },
    { k: "dateSpacing", t: "int", d: 0, min: 0, max: 12 },

    { k: "animationsEnabled", t: "bool", d: true },
    { k: "reducedMotion", t: "bool", d: false },
    { k: "lowResourceMode", t: "bool", d: false },
    { k: "motionSpeed", t: "real", d: 1.15, min: 0.5, max: 2 },
    { k: "motionPreset", t: "string", d: "snappy", oneOf: ["snappy", "gentle-spring", "smooth", "custom", "reduced-motion"] },

    { k: "lockScreenEnabled", t: "bool", d: true },

    { k: "dndScheduleEnabled", t: "bool", d: false },
    { k: "dndScheduleStart", t: "string", d: "22:00", pattern: HHMM },
    { k: "dndScheduleEnd", t: "string", d: "07:00", pattern: HHMM },
    { k: "caffeineAutoStopMinutes", t: "int", d: 0, min: 0, max: 1440 },
    { k: "controlCentreMediaLarge", t: "bool", d: false },
    // ControlCentreLayout.js reads these two.
    { k: "controlCentreParts", t: "string", d: "media,levels,connections,buttons", pattern: "^[a-z,]{0,256}$" },
    { k: "controlCentreButtons", t: "string", d: "dnd,caffeine,screenshot,recording,localsend,darkmode", pattern: "^[a-z,]{0,256}$" },
    { k: "controlCentreButtonNames", t: "bool", d: false },
    { k: "notificationSuppressDaemonBanners", t: "bool", d: true },
    { k: "notificationMutedApps", t: "string", d: "[]", maxLength: 4096 },

    { k: "weatherLocationName", t: "string", d: "Jakarta, Indonesia", maxLength: 64 },
    { k: "weatherCountryCode", t: "string", d: "ID", pattern: "^([A-Za-z]{2})?$" },
    { k: "weatherTemperatureUnit", t: "string", d: "celsius", oneOf: ["celsius", "fahrenheit"] },
    { k: "weatherWindSpeedUnit", t: "string", d: "kmh", oneOf: ["kmh", "ms", "mph", "kn"] },

    { k: "dashboardPopupWidth", t: "int", d: 460, min: 360, max: 640 },
    { k: "spotlightPopupWidth", t: "int", d: 560, min: 420, max: 800 },
    { k: "spotlightPopupHeight", t: "int", d: 500, min: 360, max: 900 },
    { k: "spotlightPopupMatchModuleWidth", t: "bool", d: true },

    // Saved profiles: one JSON object { name: values } (see ConfigStore.js).
    { k: "idleHudEnabled", t: "bool", d: true },
    { k: "idleMediaMiniEnabled", t: "bool", d: true },
    { k: "sidePillsTuckAway", t: "bool", d: false },
    { k: "waveformPillEnabled", t: "bool", d: true },
    { k: "workspacePillEnabled", t: "bool", d: true },
    { k: "workspaceBadgeEnabled", t: "bool", d: true },
    // R71 the pill about windows, left of the island, and what it shows.
    { k: "windowPillEnabled", t: "bool", d: true },
    { k: "windowPillState", t: "bool", d: true },
    { k: "windowPillLayout", t: "bool", d: true },
    { k: "windowPillMode", t: "bool", d: true },
    { k: "windowPillMinimised", t: "bool", d: true },
    { k: "systemTrayEnabled", t: "bool", d: true },
    { k: "privacyDotsEnabled", t: "bool", d: true },
    { k: "chargeIndicatorEnabled", t: "bool", d: true },
    { k: "interfaceFont", t: "string", d: "", maxLength: 128 },
    // R53 Settings > Accessibility
    { k: "textScale", t: "real", d: 1, min: 1, max: 1.3 },
    { k: "boldText", t: "bool", d: false },
    { k: "visualAlert", t: "bool", d: false },
    // R53: the last typing speed test results (TypingTest.parseResults reads it).
    { k: "typingResultsJson", t: "string", d: "[]", maxLength: 4096 },
    // R54 Settings > Updates
    { k: "updateChannel", t: "string", d: "stable", oneOf: ["stable", "main"] },
    { k: "updateAutoCheck", t: "bool", d: true },
    { k: "surfaceOutlineEnabled", t: "bool", d: false },
    { k: "surfaceOutlineWidth", t: "real", d: 1, min: 0.5, max: 2 },
    { k: "moduleCloseDelay", t: "int", d: 450, min: 150, max: 2000 },
    { k: "popupGap", t: "int", d: 12, min: 0, max: 40 },
    { k: "notificationsPopupWidth", t: "int", d: 400, min: 340, max: 520 },
    { k: "calendarPopupWidth", t: "int", d: 360, min: 340, max: 460 },
    { k: "weatherPopupWidth", t: "int", d: 360, min: 340, max: 460 },
    { k: "wallpaperShuffle", t: "bool", d: false },
    { k: "wallpaperPauseOnBattery", t: "bool", d: false },
    { k: "wifiSortOrder", t: "string", d: "signal", oneOf: ["signal", "name"] },
    { k: "wifiHideWeak", t: "bool", d: false },
    { k: "bluetoothHideUnnamed", t: "bool", d: false },
    { k: "idleMediaArtPadding", t: "int", d: 3, min: 0, max: 8 },
    { k: "clipboardRecordingEnabled", t: "bool", d: true },
    { k: "keyboardLayoutPerWindow", t: "bool", d: false },
    { k: "keyboardIndicatorStyle", t: "string", d: "both", oneOf: ["both", "code", "icon"] },
    { k: "mediaAccentEnabled", t: "bool", d: true },
    // 1.4.0: longer, because apps can have a shortcut (their command is in it).
    { k: "keybindingsJson", t: "string", d: "{}", maxLength: 65536 },
    { k: "terminalApp", t: "string", d: "", pattern: "^[A-Za-z0-9._+/-]{0,120}$" },
    { k: "inputOptionsJson", t: "string", d: "{}", maxLength: 131072 },
    // R71 title bars (TitleBars.js) and where the Settings window was (WindowMemory.js).
    { k: "titleBarsJson", t: "string", d: "{}", maxLength: 16384 },
    // R77 windows without focus lose colour (the same plugin): how much, in percent.
    { k: "windowFadeEnabled", t: "bool", d: false },
    { k: "windowFadeAmount", t: "int", d: 40, min: 5, max: 100 },
    { k: "settingsWindowJson", t: "string", d: "{}", maxLength: 512 },
    { k: "displaySettingsJson", t: "string", d: "{}", maxLength: 4096 },
    // 1.4.0 DynoShell as the Hyprland config (HyprlandSetup.js).
    { k: "environmentJson", t: "string", d: "[]", maxLength: 524288 },
    { k: "startupAppsJson", t: "string", d: "[]", maxLength: 262144 },
    { k: "adminWindowEnabled", t: "bool", d: true },
    { k: "hyprlandConfigJson", t: "string", d: "{}", maxLength: 32768 },
    { k: "nightLightEnabled", t: "bool", d: false },
    { k: "nightLightMode", t: "string", d: "always", oneOf: ["always", "schedule"] },
    { k: "nightLightFrom", t: "string", d: "20:00", pattern: HHMM },
    { k: "nightLightTo", t: "string", d: "07:00", pattern: HHMM },
    { k: "nightLightTemperature", t: "int", d: 4000, min: 1500, max: 6500 },
    { k: "powerSaverOnBattery", t: "bool", d: false },
    { k: "powerSaverBelow", t: "int", d: 0, min: 0, max: 50 },
    // Written by DynoShell: the mode to go back to while its power saver is on.
    { k: "powerSaverPrevious", t: "string", d: "", oneOf: ["", "lite", "max"] },
    { k: "batteryLowNotice", t: "bool", d: false },
    { k: "batteryLowLevel", t: "int", d: 15, min: 5, max: 50 },
    { k: "batteryFullNotice", t: "bool", d: false },
    { k: "idleLockMinutes", t: "int", d: 0, min: 0, max: 120 },
    { k: "idleScreensOffMinutes", t: "int", d: 0, min: 0, max: 120 },
    { k: "idleSleepMinutes", t: "int", d: 0, min: 0, max: 120 },
    { k: "idleSleepOnBatteryOnly", t: "bool", d: true },
    { k: "lockBeforeSleep", t: "bool", d: false },
    { k: "wallpaperEnabled", t: "bool", d: false },
    { k: "wallpaperPath", t: "string", d: "", maxLength: 1024 },
    { k: "wallpaperFolder", t: "string", d: "", maxLength: 1024 },
    { k: "wallpaperFill", t: "string", d: "fill", oneOf: ["fill", "fit", "stretch", "center", "tile"] },
    { k: "wallpaperColor", t: "string", d: "#101014", pattern: "^#[0-9A-Fa-f]{6}$" },
    { k: "wallpaperSlideshowMinutes", t: "int", d: 0, min: 0, max: 1440 },
    { k: "wallpaperDim", t: "real", d: 0, min: 0, max: 0.6 },
    { k: "wallpaperPerMonitorJson", t: "string", d: "{}", maxLength: 4096 },
    { k: "wallpaperParallax", t: "bool", d: false },
    { k: "wallpaperParallaxAmount", t: "int", d: 10, min: 2, max: 30 },
    { k: "wallpaperParallaxWorkspaces", t: "int", d: 10, min: 2, max: 20 },
    { k: "wallpaperParallaxDirection", t: "string", d: "horizontal", oneOf: ["horizontal", "vertical"] },
    { k: "profilesJson", t: "string", d: "{}", maxLength: 65536 }
]
