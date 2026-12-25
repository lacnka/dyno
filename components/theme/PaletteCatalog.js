
.pragma library

.import "AccentGenerator.js" as AccentGenerator
.import "ColorMath.js" as ColorMath

// =========================================
// UNIVERSAL COLOR PALETTE CATALOG
// =========================================

// Neutral surfaces and semantic status colors.
// Shared by all accent themes for consistency.

var basePalettes = {
    dark: {
        background: "#000000",

        surface: "#030303",
        surfaceContainer: "#080808",
        surfaceContainerHigh: "#111111",

        surfaceOutline: "#343434",
        surfaceOutlineVariant: "#202020",

        textOnSurface: "#F5F5F5",
        textOnSurfaceVariant: "#B6B6B6",

        hoverContainer: "#151515",
        pressedContainer: "#202020",

        scrim: "#000000",

        success: "#8BD5A8",
        textOnSuccess: "#0A2B1C",

        warning: "#F3C66D",
        textOnWarning: "#352400",

        error: "#FFB4AB",
        textOnError: "#690005"
    },

    light: {
        background: "#F6F7FB",
        surface: "#FFFFFF",
        surfaceContainer: "#EEF1F7",
        surfaceContainerHigh: "#E4E9F1",

        surfaceOutline: "#727D8D",
        surfaceOutlineVariant: "#D2D8E2",

        textOnSurface: "#1A202A",
        textOnSurfaceVariant: "#505B6A",

        hoverContainer: "#E7EDF6",
        pressedContainer: "#DCE4EF",
        scrim: "#172235",

        success: "#176B45",
        textOnSuccess: "#FFFFFF",

        warning: "#805600",
        textOnWarning: "#FFFFFF",

        error: "#BA1A1A",
        textOnError: "#FFFFFF"

    }
}

// =========================================
// TECHNICAL COLORS
// =========================================

// Colours that do not vary with the theme (none at the moment).
var technicalColors = {}

// =========================================
// ACCENT THEMES
// =========================================

var accentThemes = {
    "pixel-blue": {
        label: "Pixel Blue",

        dark: {
            primary: "#B4CBEA",
            textOnPrimary: "#1E3249",
            primaryContainer: "#304C6B",
            textOnPrimaryContainer: "#E0ECFA",
            selectedContainer: "#304963",
            textOnSelectedContainer: "#E0ECFA"
        },

        light: {
            primary: "#355F91",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#D6E5F7",
            textOnPrimaryContainer: "#102C49",
            selectedContainer: "#D8E7F8",
            textOnSelectedContainer: "#102C49"
        }
    },

    "mint-green": {
        label: "Mint Green",

        dark: {
            primary: "#A3D7BF",
            textOnPrimary: "#15372A",
            primaryContainer: "#28533E",
            textOnPrimaryContainer: "#D1F3DF",
            selectedContainer: "#254437",
            textOnSelectedContainer: "#D1F3DF"
        },

        light: {
            primary: "#286B4C",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#D1F0DD",
            textOnPrimaryContainer: "#0D3A25",
            selectedContainer: "#CDEAD9",
            textOnSelectedContainer: "#0D3A25"
        }
    },

    lavender: {
        label: "Lavender",

        dark: {
            primary: "#D0BCFF",
            textOnPrimary: "#34245D",
            primaryContainer: "#4B3976",
            textOnPrimaryContainer: "#E9DDFF",
            selectedContainer: "#45346B",
            textOnSelectedContainer: "#E9DDFF"
        },

        light: {
            primary: "#6750A4",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#E9DDFF",
            textOnPrimaryContainer: "#22005D",
            selectedContainer: "#E4D8FA",
            textOnSelectedContainer: "#22005D"
        }
    },

    rose: {
        label: "Rose",

        dark: {
            primary: "#FFB4D0",
            textOnPrimary: "#4B1730",
            primaryContainer: "#66334B",
            textOnPrimaryContainer: "#FFD9E7",
            selectedContainer: "#593047",
            textOnSelectedContainer: "#FFD9E7"
        },

        light: {
            primary: "#A23E69",
            textOnPrimary: "#FFFFFF",
            primaryContainer: "#FFD9E7",
            textOnPrimaryContainer: "#3E0922",
            selectedContainer: "#F8D2E1",
            textOnSelectedContainer: "#3E0922"
        }
    },

    amber: {
        label: "Deep Orange",

        dark: {
            primary: "#FF8A3D",
            textOnPrimary: "#301100",

            primaryContainer: "#6F2B0A",
            textOnPrimaryContainer: "#FFDBC8",

            selectedContainer: "#5A2008",
            textOnSelectedContainer: "#FFDBC8"
        },

        light: {
            primary: "#A64200",
            textOnPrimary: "#FFFFFF",

            primaryContainer: "#FFDBC8",
            textOnPrimaryContainer: "#351000",

            selectedContainer: "#FFDCCB",
            textOnSelectedContainer: "#351000"
        }
    }
}

// =========================================
// GENERATED ACCENT THEMES
// =========================================

// Each is one hue (OKLCH degrees) and chroma; AccentGenerator builds its
// tokens for dark and light at fixed perceived tones. Ids never change once
// released (they are stored in the preferences).
var FAMILIES = [
    { id: "classic", label: "Classic" },
    { id: "blue", label: "Blue" },
    { id: "teal", label: "Cyan and teal" },
    { id: "green", label: "Green" },
    { id: "warm", label: "Yellow and orange" },
    { id: "red", label: "Red and pink" },
    { id: "purple", label: "Purple" },
    { id: "neutral", label: "Neutral and earth" }
]

var GENERATED = [
    { id: "sky", label: "Sky", family: "blue", hue: 236, chroma: 0.12 },
    { id: "azure", label: "Azure", family: "blue", hue: 248, chroma: 0.15 },
    { id: "cobalt", label: "Cobalt", family: "blue", hue: 262, chroma: 0.17 },
    { id: "sapphire", label: "Sapphire", family: "blue", hue: 268, chroma: 0.13 },
    { id: "denim", label: "Denim", family: "blue", hue: 255, chroma: 0.08 },
    { id: "ocean", label: "Ocean", family: "blue", hue: 230, chroma: 0.10 },
    { id: "steel", label: "Steel", family: "blue", hue: 245, chroma: 0.05 },
    { id: "ice", label: "Ice", family: "blue", hue: 222, chroma: 0.07 },
    { id: "cornflower", label: "Cornflower", family: "blue", hue: 272, chroma: 0.10 },

    { id: "cyan", label: "Cyan", family: "teal", hue: 212, chroma: 0.13 },
    { id: "aqua", label: "Aqua", family: "teal", hue: 202, chroma: 0.11 },
    { id: "teal", label: "Teal", family: "teal", hue: 190, chroma: 0.10 },
    { id: "lagoon", label: "Lagoon", family: "teal", hue: 196, chroma: 0.14 },
    { id: "turquoise", label: "Turquoise", family: "teal", hue: 180, chroma: 0.12 },
    { id: "glacier", label: "Glacier", family: "teal", hue: 206, chroma: 0.06 },
    { id: "seafoam", label: "Seafoam", family: "teal", hue: 172, chroma: 0.08 },

    { id: "emerald", label: "Emerald", family: "green", hue: 158, chroma: 0.15 },
    { id: "jade", label: "Jade", family: "green", hue: 166, chroma: 0.10 },
    { id: "forest", label: "Forest", family: "green", hue: 150, chroma: 0.11 },
    { id: "fern", label: "Fern", family: "green", hue: 140, chroma: 0.14 },
    { id: "sage", label: "Sage", family: "green", hue: 145, chroma: 0.05 },
    { id: "lime", label: "Lime", family: "green", hue: 128, chroma: 0.17 },
    { id: "olive", label: "Olive", family: "green", hue: 114, chroma: 0.08 },
    { id: "matcha", label: "Matcha", family: "green", hue: 132, chroma: 0.09 },
    { id: "moss", label: "Moss", family: "green", hue: 136, chroma: 0.065 },

    { id: "lemon", label: "Lemon", family: "warm", hue: 102, chroma: 0.15 },
    { id: "gold", label: "Gold", family: "warm", hue: 88, chroma: 0.13 },
    { id: "honey", label: "Honey", family: "warm", hue: 76, chroma: 0.13 },
    { id: "saffron", label: "Saffron", family: "warm", hue: 68, chroma: 0.16 },
    { id: "tangerine", label: "Tangerine", family: "warm", hue: 56, chroma: 0.17 },
    { id: "apricot", label: "Apricot", family: "warm", hue: 62, chroma: 0.11 },
    { id: "copper", label: "Copper", family: "warm", hue: 46, chroma: 0.12 },
    { id: "rust", label: "Rust", family: "warm", hue: 40, chroma: 0.15 },
    { id: "terracotta", label: "Terracotta", family: "warm", hue: 34, chroma: 0.10 },

    { id: "coral", label: "Coral", family: "red", hue: 30, chroma: 0.15 },
    { id: "scarlet", label: "Scarlet", family: "red", hue: 26, chroma: 0.19 },
    { id: "crimson", label: "Crimson", family: "red", hue: 20, chroma: 0.17 },
    { id: "ruby", label: "Ruby", family: "red", hue: 10, chroma: 0.16 },
    { id: "cherry", label: "Cherry", family: "red", hue: 15, chroma: 0.13 },
    { id: "raspberry", label: "Raspberry", family: "red", hue: 2, chroma: 0.16 },
    { id: "flamingo", label: "Flamingo", family: "red", hue: 6, chroma: 0.12 },
    { id: "blush", label: "Blush", family: "red", hue: 12, chroma: 0.07 },
    { id: "peony", label: "Peony", family: "red", hue: 352, chroma: 0.13 },
    { id: "bubblegum", label: "Bubblegum", family: "red", hue: 346, chroma: 0.15 },

    { id: "magenta", label: "Magenta", family: "purple", hue: 336, chroma: 0.18 },
    { id: "fuchsia", label: "Fuchsia", family: "purple", hue: 328, chroma: 0.19 },
    { id: "orchid", label: "Orchid", family: "purple", hue: 322, chroma: 0.13 },
    { id: "plum", label: "Plum", family: "purple", hue: 318, chroma: 0.09 },
    { id: "grape", label: "Grape", family: "purple", hue: 306, chroma: 0.14 },
    { id: "amethyst", label: "Amethyst", family: "purple", hue: 300, chroma: 0.12 },
    { id: "violet", label: "Violet", family: "purple", hue: 294, chroma: 0.17 },
    { id: "iris", label: "Iris", family: "purple", hue: 286, chroma: 0.14 },
    { id: "indigo", label: "Indigo", family: "purple", hue: 278, chroma: 0.16 },
    { id: "periwinkle", label: "Periwinkle", family: "purple", hue: 282, chroma: 0.09 },
    { id: "lilac", label: "Lilac", family: "purple", hue: 310, chroma: 0.07 },

    { id: "graphite", label: "Graphite", family: "neutral", hue: 260, chroma: 0 },
    { id: "slate", label: "Slate", family: "neutral", hue: 252, chroma: 0.025 },
    { id: "pewter", label: "Pewter", family: "neutral", hue: 220, chroma: 0.015 },
    { id: "mist", label: "Mist", family: "neutral", hue: 200, chroma: 0.025 },
    { id: "stone", label: "Stone", family: "neutral", hue: 85, chroma: 0.018 },
    { id: "sand", label: "Sand", family: "neutral", hue: 78, chroma: 0.04 },
    { id: "mocha", label: "Mocha", family: "neutral", hue: 52, chroma: 0.045 },
    { id: "taupe", label: "Taupe", family: "neutral", hue: 32, chroma: 0.03 },
    { id: "khaki", label: "Khaki", family: "neutral", hue: 100, chroma: 0.04 }
]

var CLASSIC = [
    { id: "pixel-blue", label: "Pixel Blue" },
    { id: "mint-green", label: "Mint Green" },
    { id: "lavender", label: "Lavender" },
    { id: "rose", label: "Rose" },
    { id: "amber", label: "Amber" }
]

// The theme built from the person's own colour (customAccentColor).
var CUSTOM_ID = "custom"
var DEFAULT_CUSTOM_ACCENT = "#4F8CFF"

function generated(themeId) {
    for (var i = 0; i < GENERATED.length; ++i)
        if (GENERATED[i].id === themeId)
            return GENERATED[i]

    return null
}

function isKnownTheme(themeId) {
    return accentThemes[themeId] !== undefined || generated(themeId) !== null || themeId === CUSTOM_ID
}

// =========================================
// PALETTE OPTIONS (Settings > Appearance)
// =========================================

// Defaults keep every palette exactly as it was before these options.
var DEFAULT_OPTIONS = {
    accent: DEFAULT_CUSTOM_ACCENT, // used by the "custom" theme
    tint: "none",                  // surfaces tinted with the accent: none | subtle | strong
    contrast: "standard",          // standard | high
    dark: "black"                  // dark surfaces: black | graphite
}

var OPTION_VALUES = {
    tint: ["none", "subtle", "strong"],
    contrast: ["standard", "high"],
    dark: ["black", "graphite"]
}

var TINT_AMOUNT = { none: 0, subtle: 0.05, strong: 0.10 }

function validOptions(options) {
    var o = options || {}
    var out = {}

    out.accent = AccentGenerator.parseHex(o.accent) ? "#" + String(o.accent).replace(/^#/, "").toUpperCase() : DEFAULT_OPTIONS.accent

    for (var key in OPTION_VALUES)
        out[key] = OPTION_VALUES[key].indexOf(o[key]) >= 0 ? o[key] : DEFAULT_OPTIONS[key]

    return out
}

// One text that names a theme with its options, used as `themeId` by every
// colour system (ColorManager, island, popups, lock screen). With all
// options at their defaults it is the plain theme id, so nothing changes for
// a theme without options. Example: "custom;accent=#FF8800;tint=subtle".
function themeKey(themeId, options) {
    var o = validOptions(options)
    var parts = [String(themeId || "")]

    if (themeId === CUSTOM_ID)
        parts.push("accent=" + o.accent)

    if (o.tint !== DEFAULT_OPTIONS.tint)
        parts.push("tint=" + o.tint)

    if (o.contrast !== DEFAULT_OPTIONS.contrast)
        parts.push("contrast=" + o.contrast)

    if (o.dark !== DEFAULT_OPTIONS.dark)
        parts.push("dark=" + o.dark)

    return parts.join(";")
}

// { id, options } from a theme key (unknown parts are ignored, bad values
// fall back to the defaults).
function parseThemeKey(key) {
    var parts = String(key || "").split(";")
    var raw = {}

    for (var i = 1; i < parts.length; ++i) {
        var eq = parts[i].indexOf("=")

        if (eq > 0)
            raw[parts[i].slice(0, eq)] = parts[i].slice(eq + 1)
    }

    return { id: parts[0], options: validOptions(raw) }
}

// Surfaces for "graphite" dark mode: lifted from black, still dark.
var GRAPHITE = {
    background: "#0C0D10",
    surface: "#131418",
    surfaceContainer: "#1A1C21",
    surfaceContainerHigh: "#23252B",
    surfaceOutline: "#454850",
    surfaceOutlineVariant: "#2E3037",
    hoverContainer: "#24262C",
    pressedContainer: "#2E3037"
}

var HIGH_CONTRAST = {
    dark: {
        textOnSurface: "#FFFFFF",
        textOnSurfaceVariant: "#D8D8D8",
        surfaceOutline: "#7A7A7A",
        surfaceOutlineVariant: "#4A4A4A"
    },
    light: {
        textOnSurface: "#05080D",
        textOnSurfaceVariant: "#2C3542",
        surfaceOutline: "#3F4855",
        surfaceOutlineVariant: "#9AA3B0"
    }
}

var TINTED_KEYS = [
    "background", "surface", "surfaceContainer", "surfaceContainerHigh",
    "surfaceOutline", "surfaceOutlineVariant", "hoverContainer", "pressedContainer"
]

// The six accent tokens of a theme id (unknown ids give Pixel Blue).
function accentTokens(themeId, mode, options) {
    if (themeId === CUSTOM_ID)
        return AccentGenerator.tokensFromHex(validOptions(options).accent, mode)

    var seed = generated(themeId)

    if (seed)
        return AccentGenerator.tokens(seed.hue, seed.chroma, mode)

    var theme = accentThemes[themeId] || accentThemes["pixel-blue"]

    return theme[mode]
}

// =========================================
// PALETTE RESOLUTION
// =========================================

// `themeId` is a theme id or a theme key (see themeKey).
function getPalette(themeId, appearanceMode) {
    var parsed = parseThemeKey(themeId)
    var options = parsed.options

    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = basePalettes[mode]
    var accent = accentTokens(parsed.id, mode, options)

    var result = {}

    // Copy neutral and semantic tokens.
    for (var key in base)
        result[key] = base[key]

    if (mode === "dark" && options.dark === "graphite")
        for (var g in GRAPHITE)
            result[g] = GRAPHITE[g]

    if (options.contrast === "high")
        for (var h in HIGH_CONTRAST[mode])
            result[h] = HIGH_CONTRAST[mode][h]

    // Copy shared technical tokens.
    for (var technicalKey in technicalColors)
        result[technicalKey] = technicalColors[technicalKey]

    // Merge the selected accent palette.
    for (var accentKey in accent)
        result[accentKey] = accent[accentKey]

    // Surfaces take on a little of the accent.
    var tint = TINT_AMOUNT[options.tint]

    if (tint > 0)
        for (var i = 0; i < TINTED_KEYS.length; ++i)
            result[TINTED_KEYS[i]] = ColorMath.blend(result[TINTED_KEYS[i]], accent.primary, tint)

    return result
}

// =========================================
// THEME LIST (Settings > Appearance)
// =========================================

// Every named theme: { id, label, family }.
function getThemeList() {
    var list = CLASSIC.map(function (t) {
        return { id: t.id, label: t.label, family: "classic" }
    })

    GENERATED.forEach(function (t) {
        list.push({ id: t.id, label: t.label, family: t.family })
    })

    return list
}

function getFamilies() {
    return FAMILIES.slice()
}

function themesIn(familyId) {
    return getThemeList().filter(function (t) { return t.family === familyId })
}

function themeLabel(themeId) {
    if (themeId === CUSTOM_ID)
        return "Custom"

    var list = getThemeList()

    for (var i = 0; i < list.length; ++i)
        if (list[i].id === themeId)
            return list[i].label

    return ""
}
