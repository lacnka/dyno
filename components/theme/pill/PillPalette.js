.pragma library

.import "../PaletteCatalog.js" as PaletteCatalog

function getPillPalette(themeId, appearanceMode) {

    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = PaletteCatalog.getPalette(themeId, mode)

    return {
        clearSurfaceColor: "transparent",

        // Normal state.
        moduleIconColor: base.textOnSurface,
        moduleLabelColor: base.textOnSurface,

        moduleClockColor: base.textOnSurface,
        moduleSecondaryColor: base.textOnSurfaceVariant,

        // Active and hover state.
        activeColor: base.primary
    }
}