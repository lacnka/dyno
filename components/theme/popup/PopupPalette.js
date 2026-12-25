
.pragma library

.import "../PaletteCatalog.js" as PaletteCatalog
.import "../ColorMath.js" as ColorMath
.import "../AccentDerive.js" as AccentDerive

// ========================================
// POPUP PALETTE
// Adaptive concentric color system
// ========================================

// Centralized accent tint intensity.
// Dark mode: visible warm accent surfaces.
// Light mode: subtle adaptive accent surfaces.

var toneConfig = {
    dark: {
        surface: 0.08,
        container: 0.12,
        elevated: 0.12,
        hover: 0.10,
        pressed: 0.10
    },

    light: {
        surface: 0.015,
        container: 0.025,
        elevated: 0.03,
        hover: 0.025,
        pressed: 0.03
    }
}

// `mediaHex` / `mediaStrength` move the accent towards the colour of the cover
// that is playing (see AccentDerive); strength 0 leaves the theme untouched.
function getPopupPalette(
    themeId,
    appearanceMode,
    sharedSurfaceColor,
    mediaHex,
    mediaStrength
) {
    var mode = appearanceMode === "light"
        ? "light"
        : "dark"

    var base = AccentDerive.apply(PaletteCatalog.getPalette(themeId, mode), mode, mediaHex, mediaStrength)

    var tones = toneConfig[mode]

    // =================================
    // ADAPTIVE POPUP SURFACES
    // =================================

    var popupSurface = ColorMath.blend(base.surface, base.primary, tones.surface)

    var popupContainer = ColorMath.blend(base.surfaceContainer, base.primary, tones.container)

    var popupContainerHigh = ColorMath.blend(base.surfaceContainerHigh, base.primary, tones.elevated)

    var popupHover = ColorMath.blend(base.hoverContainer, base.primary, tones.hover)

    var popupPressed = ColorMath.blend(base.pressedContainer, base.primary, tones.pressed)

    // =================================
    // SHARED SEMANTIC COLORS
    // =================================

    return {
        common: {
            background: base.background,
            scrim: base.scrim,

            surface: popupSurface,
            surfaceContainer: popupContainer,
            surfaceContainerHigh: popupContainerHigh,

            outline: base.surfaceOutline,
            outlineVariant: base.surfaceOutlineVariant,

            text: base.textOnSurface,
            secondaryText: base.textOnSurfaceVariant,

            accent: base.primary,
            textOnAccent: base.textOnPrimary,

            accentContainer: base.primaryContainer,
            textOnAccentContainer: base.textOnPrimaryContainer,

            selected: base.selectedContainer,
            onSelected: base.textOnSelectedContainer,

            hover: popupHover,
            pressed: popupPressed,

            success: base.success,
            textOnSuccess: base.textOnSuccess,

            warning: base.warning,
            textOnWarning: base.textOnWarning,

            error: base.error,
            textOnError: base.textOnError
        },

        // =================================
        // CALENDAR
        // =================================

        calendar: {
            surface: popupContainer,
            text: base.textOnSurface,
            secondaryText: base.textOnSurfaceVariant,

            // The chosen day and today are drawn from the accent (R56).
            accent: base.primary
        },

        // =================================
        // POWER MANAGEMENT
        // =================================

        power: {
            surface: popupContainer,

            text: base.textOnSurface,
            secondaryText: base.textOnSurfaceVariant,

            accent: base.primary,

            card: popupContainerHigh,
            cardHover: popupHover,

            // The chosen mode wears the header's gradient (R56).
            progressTrack: base.surfaceOutlineVariant
        },

        // =================================
        // INPUT & KEYBOARD
        // =================================

        input: {
            surface: popupSurface,

            // Edge fade follows the actual Island surface.

            card: popupContainer,

            text: base.textOnSurface,
            secondaryText: base.textOnSurfaceVariant,

            accent: base.primary,

            hover: popupHover,
            selected: base.selectedContainer,

            outline: base.surfaceOutlineVariant
        },

        // =================================
        // CONTROL CENTRE
        // =================================

        controlCentre: {
            card: popupContainer,
            elevated: popupContainerHigh,

            text: base.textOnSurface,
            secondaryText: base.textOnSurfaceVariant,

            accent: base.primary,
            outline: base.surfaceOutlineVariant,

            // The media card is white on artwork or the header card (R56).
            mediaProgressTrack: base.surfaceOutlineVariant
        }
    }
}
