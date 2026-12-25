.pragma library

// Colour filters of Settings > Accessibility (R53), in plain JavaScript so the
// page can draw a "before / after" picture. The same numbers are in the
// screen shaders (assets/shaders/*.frag) that Hyprland applies to the whole
// screen; tests/unit/colour-filters.test.cjs checks that they agree.

var NAMES = ["off", "greyscale", "invert", "protan", "deutan", "tritan"]

// Row-major 3x3 matrices.
var RGB_TO_LMS = [[17.8824, 43.5161, 4.11935], [3.45565, 27.1554, 3.86714], [0.0299566, 0.184309, 1.46709]]

var LMS_TO_RGB = [
    [0.0809444479, -0.130504409, 0.116721066],
    [-0.0102485335, 0.0540193266, -0.113614708],
    [-0.000365296938, -0.00412161469, 0.693511405]
]

// How each kind of colour blindness sees LMS (row-major).
var SIMULATE = {
    protan: [[0, 2.02344, -2.52581], [0, 1, 0], [0, 0, 1]],
    deutan: [[1, 0, 0], [0.494207, 0, 1.24827], [0, 0, 1]],
    tritan: [[1, 0, 0], [0, 1, 0], [-0.395913, 0.801109, 0]]
}

function mul(m, v) {
    return [
        m[0][0] * v[0] + m[0][1] * v[1] + m[0][2] * v[2],
        m[1][0] * v[0] + m[1][1] * v[1] + m[1][2] * v[2],
        m[2][0] * v[0] + m[2][1] * v[1] + m[2][2] * v[2]
    ]
}

function clamp01(x) {
    return x < 0 ? 0 : x > 1 ? 1 : x
}

// What the eye with that colour blindness sees (no correction).
function simulate(name, rgb) {
    var sim = SIMULATE[name]
    if (!sim)
        return rgb.slice()
    return mul(LMS_TO_RGB, mul(sim, mul(RGB_TO_LMS, rgb)))
}

// The filter applied to one colour, [r, g, b] in 0..1. An unknown name
// leaves the colour as it is.
function apply(name, rgb) {
    var c = [clamp01(Number(rgb[0]) || 0), clamp01(Number(rgb[1]) || 0), clamp01(Number(rgb[2]) || 0)]

    if (name === "greyscale") {
        var y = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
        return [y, y, y]
    }
    if (name === "invert")
        return [1 - c[0], 1 - c[1], 1 - c[2]]
    if (!SIMULATE[name])
        return c

    // Daltonisation: the difference the eye loses is moved into channels it sees.
    var seen = simulate(name, c)
    var lost = [c[0] - seen[0], c[1] - seen[1], c[2] - seen[2]]
    return [clamp01(c[0]), clamp01(c[1] + lost[0] * 0.7 + lost[1]), clamp01(c[2] + lost[0] * 0.7 + lost[2])]
}

function toHex(rgb) {
    var s = "#"
    for (var i = 0; i < 3; i++) {
        var v = Math.round(clamp01(rgb[i]) * 255).toString(16)
        s += v.length < 2 ? "0" + v : v
    }
    return s
}

// "#rrggbb" in, "#rrggbb" out. Anything that is not "#rrggbb" comes back as is.
function hex(name, colour) {
    var m = /^#([0-9a-fA-F]{6})$/.exec(String(colour))
    if (!m)
        return colour
    var n = parseInt(m[1], 16)
    return toHex(apply(name, [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]))
}
