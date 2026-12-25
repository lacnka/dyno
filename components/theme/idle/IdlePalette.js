.pragma library

.import "../PaletteCatalog.js" as PaletteCatalog
.import "../ColorMath.js" as ColorMath

// ========================================
// IDLE PALETTE
// Adaptive concentric color system
// ========================================

var toneConfig = {
    dark: {
        surfaceAccent: 0.0,
        outlineAccent: 0.25
    },

    light: {
        surfaceAccent: 0.035,
        outlineAccent: 0.20
    }
}

// ========================================
// PALETTE RESOLUTION
// ========================================

function getIdlePalette(themeId, appearanceMode) {

    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = PaletteCatalog.getPalette(themeId, mode)

    var tones = toneConfig[mode]

    var surface = ColorMath.blend(base.surface, base.primary, tones.surfaceAccent)

    var outline = ColorMath.blend(surface, base.primary, tones.outlineAccent)

    return {
        surface: surface,
        outline: outline,

        clock: base.textOnSurface,
        date: base.textOnSurfaceVariant
    }
}