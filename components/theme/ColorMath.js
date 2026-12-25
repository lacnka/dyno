.pragma library

// ========================================
// COLOR MATH
// Shared color calculation utilities
// ========================================

function parseHex(value) {
    if (typeof value !== "string")
        return null

    var hex = value.trim()

    if (hex.charAt(0) === "#")
        hex = hex.substring(1)

    if (hex.length === 3) {
        hex = hex.charAt(0) + hex.charAt(0) + hex.charAt(1) + hex.charAt(1) + hex.charAt(2) + hex.charAt(2)
    }

    if (!/^[0-9a-fA-F]{6}$/.test(hex))
        return null

    return [parseInt(hex.substring(0, 2), 16), parseInt(hex.substring(2, 4), 16), parseInt(hex.substring(4, 6), 16)]
}

function toHex(value) {
    var hex = Math.round(value)
        .toString(16)
        .toUpperCase()

    return hex.length < 2 ? "0" + hex : hex
}

// Blend two colors.
// amount: 0 = source, 1 = target.
function blend(source, target, amount) {
    var first = parseHex(source)
    var second = parseHex(target)

    if (!first)
        return target

    if (!second)
        return source

    var ratio = Number(amount)

    if (isNaN(ratio))
        ratio = 0

    ratio = Math.max(0, Math.min(1, ratio))

    var red = first[0] +
        (second[0] - first[0]) * ratio

    var green = first[1] +
        (second[1] - first[1]) * ratio

    var blue = first[2] +
        (second[2] - first[2]) * ratio

    return "#" +
        toHex(red) +
        toHex(green) +
        toHex(blue)
}


// How much of the text colour a hover adds on top of a background. Drawn from
// the background it sits on, so it shows in every theme and in light and dark
// mode (a fixed hover colour can be the same colour as the background).
var HOVER_TINT = 0.12

function hoverOn(background, ink) {
    return blend(background, ink, HOVER_TINT)
}
