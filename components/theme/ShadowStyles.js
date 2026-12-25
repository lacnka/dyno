.pragma library

// Ready-made shapes for DynoShell's own shadow (R70, Settings > Appearance >
// Shadows). A style sets the preferences it names and leaves the rest, so the
// chosen colour stays; only the glow brings its own.
var STYLES = [
    { id: "soft", label: "Soft", values: { shadowOpacity: 0.28, shadowBlur: 24, shadowSpread: 0, shadowOffsetX: 0, shadowOffsetY: 8 } },
    { id: "deep", label: "Deep", values: { shadowOpacity: 0.45, shadowBlur: 40, shadowSpread: 2, shadowOffsetX: 0, shadowOffsetY: 14 } },
    { id: "crisp", label: "Crisp", values: { shadowOpacity: 0.4, shadowBlur: 8, shadowSpread: 0, shadowOffsetX: 0, shadowOffsetY: 3 } },
    { id: "side", label: "Side light", values: { shadowOpacity: 0.32, shadowBlur: 20, shadowSpread: 0, shadowOffsetX: 9, shadowOffsetY: 9 } },
    { id: "glow", label: "Glow", values: { shadowOpacity: 0.6, shadowBlur: 36, shadowSpread: 3, shadowOffsetX: 0, shadowOffsetY: 0, shadowColor: "theme" } }
]

// The style the preferences match, or "" for an own shape.
function styleOf(preferences) {
    for (var i = 0; i < STYLES.length; i++) {
        var values = STYLES[i].values
        var same = Object.keys(values).every(function (key) {
            var now = preferences[key]
            return typeof values[key] === "number" ? Math.abs(now - values[key]) < 0.001 : now === values[key]
        })

        if (same)
            return STYLES[i].id
    }

    return ""
}

function apply(id, preferences) {
    STYLES.forEach(function (style) {
        if (style.id === id)
            Object.keys(style.values).forEach(function (key) { preferences[key] = style.values[key] })
    })
}
