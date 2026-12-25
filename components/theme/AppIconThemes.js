.pragma library

// App icon themes (R61): the freedesktop icon themes installed on the
// computer, and the picture a chosen theme has for an app's icon name.
// Used for app icons only (Spotlight results, the tray, notifications);
// DynoShell's own icons are styled by IconStyles.js. Pure functions; the
// files are listed by AppIconThemeManager.qml.

var THEME_PATTERN = /^[A-Za-z0-9 ._+-]{1,128}$/

function validTheme(id) {
    var s = String(id || "")
    return THEME_PATTERN.test(s) && s !== "." && s !== ".." && s.indexOf("/") < 0
}

// Lines "id<TAB>Name<TAB>1" (1 = has icon directories; cursor-only themes
// have none) -> [{ id, name }], sorted by name, first of each id kept.
function parseThemeList(text) {
    var seen = {}
    var out = []
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; ++i) {
        var f = lines[i].split("\t")
        if (f.length < 3 || f[2].trim() !== "1")
            continue
        var id = f[0].trim()
        if (!validTheme(id) || seen[id] || id === "default" || id === "hicolor")
            continue
        seen[id] = true
        var name = f[1].trim()
        out.push({ id: id, name: name !== "" ? name.slice(0, 80) : id })
    }
    out.sort(function (a, b) { return a.name.toLowerCase() < b.name.toLowerCase() ? -1 : (a.name.toLowerCase() > b.name.toLowerCase() ? 1 : 0) })
    return out
}

// How good a file is: scalable SVG first, then the largest PNG.
function score(path) {
    if (/\.svg$/i.test(path))
        return 100000
    var m = path.match(/\/(\d+)(?:x\d+)?(?:@(\d)x)?\//)
    return m ? Number(m[1]) * (m[2] ? Number(m[2]) : 1) : 1
}

// `find` output (one path per line) -> { iconName: path } with the best file
// per name.
function buildIndex(text) {
    var best = {}
    var scores = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; ++i) {
        var p = lines[i].trim()
        if (p.charAt(0) !== "/" || !/\.(svg|png)$/i.test(p))
            continue
        var name = p.slice(p.lastIndexOf("/") + 1).replace(/\.(svg|png)$/i, "")
        if (name === "")
            continue
        var s = score(p)
        if (!(name in scores) || s > scores[name]) {
            scores[name] = s
            best[name] = p
        }
    }
    return best
}

// The icon name inside what an app gives: a plain name, or Qt's
// "image://icon/name" (tray items). "" for paths and pictures.
function iconName(value) {
    var s = String(value || "")
    if (s.indexOf("image://icon/") === 0)
        s = s.slice("image://icon/".length).split("?")[0]
    if (s === "" || s.charAt(0) === "/" || s.indexOf("://") >= 0 || s.indexOf("/") >= 0)
        return ""
    return s
}

// The chosen theme's file for an app icon, as a URL, or "".
function lookup(index, value) {
    var name = iconName(value)
    if (name === "" || !index)
        return ""
    var p = index[name] || index[name.toLowerCase()]
    return p ? "file://" + encodeURI(p) : ""
}
