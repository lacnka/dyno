.pragma library

// Pure helpers for Settings > Mouse & Touchpad, unit-tested
// (tests/unit/pointer-tools.test.cjs):
//   * reading an XCursor file (as unsigned 32-bit numbers, from `od -tu4`)
//     so a theme card can show the theme's real arrow;
//   * the cursor theme list from the folder scan;
//   * the test area (double-click timing, pointer trail, scroll meter).
//
// XCursor format (libXcursor): a header "Xcur", header size, version and the
// number of table entries; each entry is { type, nominal size, file position }.
// An image chunk is { header size (36), type, nominal size, version, width,
// height, x hotspot, y hotspot, delay } followed by width*height ARGB pixels
// (alpha premultiplied). Everything is little-endian 32-bit.

var XCURSOR_MAGIC = 1920295768       // "Xcur"
var XCURSOR_IMAGE = 4294770690       // 0xfffd0002
var MAX_TOC = 64
var MAX_SIDE = 64
var MAX_THEMES = 24

// "  12  34\n 56" -> [12, 34, 56]
function numbers(text) {
    return String(text || "").split(/\s+/).filter(function (t) { return t !== "" })
        .map(function (t) { return Number(t) })
        .filter(function (n) { return isFinite(n) && n >= 0 && n === Math.floor(n) })
}

// Header and table -> the image entries [{ size, position }], or [] when the
// numbers are not an XCursor file.
function tocEntries(nums) {
    if (!nums || nums.length < 4 || nums[0] !== XCURSOR_MAGIC)
        return []

    var start = nums[1] / 4
    var count = Math.min(nums[3], MAX_TOC)
    var out = []

    if (start !== Math.floor(start) || start < 4)
        return []

    for (var i = 0; i < count; i++) {
        var at = start + i * 3

        if (at + 2 >= nums.length)
            break

        if (nums[at] === XCURSOR_IMAGE)
            out.push({ size: nums[at + 1], position: nums[at + 2] })
    }

    return out
}

// The entry closest to `want` pixels (a tie takes the larger one); null when
// there is none.
function pickImage(entries, want) {
    var best = null

    ;(entries || []).forEach(function (e) {
        if (e.size <= 0 || e.size > MAX_SIDE)
            return

        if (best === null) {
            best = e
            return
        }

        var d = Math.abs(e.size - want)
        var bd = Math.abs(best.size - want)

        if (d < bd || (d === bd && e.size > best.size))
            best = e
    })

    return best
}

// Bytes to read for one image chunk of the given nominal size (the real width
// may differ a little; the largest side allowed is read).
function chunkBytes(size) {
    var side = Math.min(MAX_SIDE, Math.max(1, size))

    return 36 + side * side * 4 * 2
}

// An image chunk -> { width, height, xhot, yhot, pixels }, or null.
function imageFromChunk(nums) {
    if (!nums || nums.length < 9 || nums[0] !== 36 || nums[1] !== XCURSOR_IMAGE)
        return null

    var w = nums[4]
    var h = nums[5]

    if (w < 1 || h < 1 || w > MAX_SIDE || h > MAX_SIDE || nums.length < 9 + w * h)
        return null

    return { width: w, height: h, xhot: nums[6], yhot: nums[7], pixels: nums.slice(9, 9 + w * h) }
}

// Premultiplied ARGB -> "rgba(r,g,b,a)", or "" for a clear pixel.
function cssColor(argb) {
    var a = Math.floor(argb / 16777216) % 256

    if (a === 0)
        return ""

    function channel(shift) {
        var c = Math.floor(argb / shift) % 256

        return Math.min(255, Math.round(c * 255 / a))
    }

    return "rgba(" + channel(65536) + "," + channel(256) + "," + channel(1) + "," + Math.round(a / 255 * 1000) / 1000 + ")"
}

// The image as runs of one colour per row: [{ x, y, w, color }], so a Canvas
// paints it with few fillRect calls.
function runs(image) {
    var out = []

    if (!image)
        return out

    for (var y = 0; y < image.height; y++) {
        var x = 0

        while (x < image.width) {
            var color = cssColor(image.pixels[y * image.width + x])
            var end = x + 1

            while (end < image.width && image.pixels[y * image.width + end] === image.pixels[y * image.width + x])
                end++

            if (color !== "")
                out.push({ x: x, y: y, w: end - x, color: color })

            x = end
        }
    }

    return out
}

// ---------------------------------------------------------------------------
// Theme scan
//
// The scan prints, per theme folder:
//   T<TAB>name<TAB>folder<TAB>kind<TAB>cursor file ("" when none)
//   H<TAB>numbers of the cursor file's header and table (XCursor only)
// kind is "xcursor", "hyprcursor" or "both". Folders are scanned from the
// person's own to the system's, so the first theme of a name wins.

function parseThemeScan(text) {
    var out = []
    var seen = {}
    var current = null

    String(text || "").split("\n").forEach(function (line) {
        var parts = line.split("\t")

        if (parts[0] === "T" && parts.length >= 5) {
            current = null

            var name = parts[1]

            if (name === "" || seen[name] || out.length >= MAX_THEMES || /[\/\x00-\x1f]/.test(name))
                return

            if (["xcursor", "hyprcursor", "both"].indexOf(parts[3]) < 0)
                return

            seen[name] = true
            current = { name: name, folder: parts[2], kind: parts[3], file: parts[4], entries: [] }
            out.push(current)
        } else if (parts[0] === "H" && current !== null) {
            current.entries = tocEntries(numbers(parts[1]))
        }
    })

    return out.sort(function (a, b) {
        var x = a.name.toLowerCase()
        var y = b.name.toLowerCase()

        return x < y ? -1 : x > y ? 1 : 0
    })
}

// What the second step must read: [{ name, file, position, bytes }].
function previewRequests(themes, want) {
    var out = []

    ;(themes || []).forEach(function (t) {
        var e = t.file !== "" ? pickImage(t.entries, want) : null

        if (e !== null)
            out.push({ name: t.name, file: t.file, position: e.position, bytes: chunkBytes(e.size) })
    })

    return out
}

// The second step prints "I<TAB>name<TAB>numbers" per theme -> { name: runs data }.
function parsePreviews(text) {
    var out = {}

    String(text || "").split("\n").forEach(function (line) {
        var parts = line.split("\t")

        if (parts[0] !== "I" || parts.length < 3)
            return

        var image = imageFromChunk(numbers(parts[2]))

        if (image !== null)
            out[parts[1]] = { width: image.width, height: image.height, runs: runs(image) }
    })

    return out
}

// "Bibata-Modern-Ice" -> "Bibata Modern Ice"
function themeLabel(name) {
    return String(name || "").replace(/[-_]+/g, " ").replace(/\s+/g, " ").trim()
}

// ---------------------------------------------------------------------------
// Test area

// A second click `gap` ms after the first, against the double-click time.
function doubleClickVerdict(gap, limit) {
    if (!(gap >= 0))
        return ""

    if (gap <= limit * 0.5)
        return "Quick double-click"

    if (gap <= limit)
        return "Double-click"

    return "Two single clicks (too slow for a double-click)"
}

// The trail with a new point added and old ones dropped: [{ x, y, t }].
function trailWith(points, x, y, now, lifeMs, max) {
    var kept = (points || []).filter(function (p) { return now - p.t < lifeMs })

    kept.push({ x: x, y: y, t: now })

    return kept.length > max ? kept.slice(kept.length - max) : kept
}

function trailAfter(points, now, lifeMs) {
    return (points || []).filter(function (p) { return now - p.t < lifeMs })
}

// One wheel event (angleDelta, 120 per notch) -> notches, signed. A touchpad
// sends small steps; they add up to fractions of a notch.
function wheelNotches(angleDelta) {
    var n = Number(angleDelta) / 120

    return isFinite(n) ? Math.round(n * 100) / 100 : 0
}

// The scroll meter's fill (0..1) for a running total of notches.
function meterLevel(total, full) {
    if (!(full > 0))
        return 0

    return Math.max(0, Math.min(1, Math.abs(total) / full))
}
