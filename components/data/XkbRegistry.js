.pragma library

// The keyboard layouts and their variants that this computer knows, read
// from xkeyboard-config's rules file (/usr/share/X11/xkb/rules/evdev.xml),
// plus the names of the languages they are for. Pure and unit-tested
// (tests/unit/xkb-registry.test.cjs); LanguageManager.qml reads the file.

// ISO 639 language codes (the three-letter code the rules file uses, with
// the two-letter code locales use) and their English names. Languages not
// listed fall back to the name of their layout.
var LANGUAGES = {
    afr: ["af", "Afrikaans"], amh: ["am", "Amharic"], ara: ["ar", "Arabic"],
    asm: ["as", "Assamese"], ast: ["", "Asturian"], aze: ["az", "Azerbaijani"],
    bak: ["ba", "Bashkir"], bel: ["be", "Belarusian"], ben: ["bn", "Bangla"],
    ber: ["", "Berber"], bod: ["bo", "Tibetan"], bos: ["bs", "Bosnian"],
    bre: ["br", "Breton"], bul: ["bg", "Bulgarian"], cat: ["ca", "Catalan"],
    ceb: ["", "Cebuano"], ces: ["cs", "Czech"], chr: ["", "Cherokee"],
    chv: ["cv", "Chuvash"], crh: ["", "Crimean Tatar"], cym: ["cy", "Welsh"],
    dan: ["da", "Danish"], deu: ["de", "German"], div: ["dv", "Dhivehi"],
    dzo: ["dz", "Dzongkha"], ell: ["el", "Greek"], eng: ["en", "English"],
    epo: ["eo", "Esperanto"], est: ["et", "Estonian"], eus: ["eu", "Basque"],
    ewe: ["ee", "Ewe"], fao: ["fo", "Faroese"], fas: ["fa", "Persian"],
    fil: ["", "Filipino"], fin: ["fi", "Finnish"], fra: ["fr", "French"],
    fur: ["", "Friulian"], gla: ["gd", "Scottish Gaelic"], gle: ["ga", "Irish"],
    glg: ["gl", "Galician"], gsw: ["", "Swiss German"], guj: ["gu", "Gujarati"],
    hau: ["ha", "Hausa"], haw: ["", "Hawaiian"], hbs: ["sh", "Serbo-Croatian"],
    heb: ["he", "Hebrew"], hin: ["hi", "Hindi"], hrv: ["hr", "Croatian"],
    hun: ["hu", "Hungarian"], hye: ["hy", "Armenian"], ibo: ["ig", "Igbo"],
    iku: ["iu", "Inuktitut"], ind: ["id", "Indonesian"], isl: ["is", "Icelandic"],
    ita: ["it", "Italian"], jav: ["jv", "Javanese"], jpn: ["ja", "Japanese"],
    kab: ["", "Kabyle"], kan: ["kn", "Kannada"], kat: ["ka", "Georgian"],
    kaz: ["kk", "Kazakh"], khm: ["km", "Khmer"], kik: ["ki", "Kikuyu"],
    kir: ["ky", "Kyrgyz"], kok: ["", "Konkani"], kor: ["ko", "Korean"],
    kur: ["ku", "Kurdish"], lao: ["lo", "Lao"], lav: ["lv", "Latvian"],
    lit: ["lt", "Lithuanian"], ltz: ["lb", "Luxembourgish"], mai: ["", "Maithili"],
    mal: ["ml", "Malayalam"], mar: ["mr", "Marathi"], mkd: ["mk", "Macedonian"],
    mlt: ["mt", "Maltese"], mni: ["", "Manipuri"], mon: ["mn", "Mongolian"],
    mri: ["mi", "Maori"], msa: ["ms", "Malay"], mya: ["my", "Burmese"],
    nep: ["ne", "Nepali"], nld: ["nl", "Dutch"], nno: ["nn", "Norwegian Nynorsk"],
    nob: ["nb", "Norwegian Bokmål"], nor: ["no", "Norwegian"], oci: ["oc", "Occitan"],
    ori: ["or", "Odia"], oss: ["os", "Ossetic"], pan: ["pa", "Punjabi"],
    pol: ["pl", "Polish"], por: ["pt", "Portuguese"], pus: ["ps", "Pashto"],
    ron: ["ro", "Romanian"], rus: ["ru", "Russian"], sah: ["", "Yakut"],
    san: ["sa", "Sanskrit"], sat: ["", "Santali"], scn: ["", "Sicilian"],
    sin: ["si", "Sinhala"], slk: ["sk", "Slovak"], slv: ["sl", "Slovenian"],
    sme: ["se", "Northern Sami"], snd: ["sd", "Sindhi"], spa: ["es", "Spanish"],
    sqi: ["sq", "Albanian"], srp: ["sr", "Serbian"], sun: ["su", "Sundanese"],
    swa: ["sw", "Swahili"], swe: ["sv", "Swedish"], syr: ["", "Syriac"],
    tam: ["ta", "Tamil"], tat: ["tt", "Tatar"], tel: ["te", "Telugu"],
    tgk: ["tg", "Tajik"], tgl: ["tl", "Tagalog"], tha: ["th", "Thai"],
    tsn: ["tn", "Tswana"], tuk: ["tk", "Turkmen"], tur: ["tr", "Turkish"],
    udm: ["", "Udmurt"], uig: ["ug", "Uyghur"], ukr: ["uk", "Ukrainian"],
    urd: ["ur", "Urdu"], uzb: ["uz", "Uzbek"], vie: ["vi", "Vietnamese"],
    wol: ["wo", "Wolof"], yor: ["yo", "Yoruba"], zho: ["zh", "Chinese"]
}

// The English name of a language code (two or three letters), "" if unknown.
function languageName(code) {
    var c = String(code || "").toLowerCase()
    if (LANGUAGES[c])
        return LANGUAGES[c][1]
    for (var k in LANGUAGES)
        if (LANGUAGES[k][0] !== "" && LANGUAGES[k][0] === c)
            return LANGUAGES[k][1]
    return ""
}

function decode(text) {
    return String(text)
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">")
        .replace(/&quot;/g, "\"").replace(/&apos;/g, "'")
        .replace(/&#(\d+);/g, function (m, n) { return String.fromCharCode(Number(n)) })
        .replace(/&amp;/g, "&")
}

function tag(block, name) {
    var m = new RegExp("<" + name + ">([\\s\\S]*?)</" + name + ">").exec(block)
    return m ? decode(m[1].trim()) : ""
}

function all(block, name) {
    var re = new RegExp("<" + name + ">([\\s\\S]*?)</" + name + ">", "g")
    var out = []
    var m
    while ((m = re.exec(block)) !== null)
        out.push(decode(m[1].trim()))
    return out
}

// The text of evdev.xml -> [{ code, label, short, languages: [iso639],
// variants: [{ name, label, languages }] }], sorted by label. Exotic
// entries (popularity="exotic") are kept and marked, so a search finds them.
function parse(xml) {
    var text = String(xml || "")
    var start = text.indexOf("<layoutList>")
    var end = text.indexOf("</layoutList>")
    if (start < 0 || end < 0)
        return []

    var list = text.slice(start, end)
    var layouts = []
    var re = /<layout(\s[^>]*)?>([\s\S]*?)<\/layout>/g
    var m

    while ((m = re.exec(list)) !== null) {
        var body = m[2]
        var variantsAt = body.indexOf("<variantList>")
        var head = variantsAt >= 0 ? body.slice(0, variantsAt) : body
        var code = tag(head, "name")
        if (!/^[a-z][a-z0-9_-]*$/i.test(code))
            continue

        var layout = {
            code: code,
            label: tag(head, "description") || code,
            short: tag(head, "shortDescription") || code,
            languages: all(head, "iso639Id"),
            exotic: /popularity="exotic"/.test(m[1] || "") || /popularity="exotic"/.test(head),
            variants: []
        }

        if (variantsAt >= 0) {
            var vre = /<variant(\s[^>]*)?>([\s\S]*?)<\/variant>/g
            var v
            var vtext = body.slice(variantsAt)
            while ((v = vre.exec(vtext)) !== null) {
                var name = tag(v[2], "name")
                if (!/^[a-z0-9][a-z0-9_+-]*$/i.test(name))
                    continue
                layout.variants.push({
                    name: name,
                    label: tag(v[2], "description") || name,
                    languages: all(v[2], "iso639Id"),
                    exotic: /popularity="exotic"/.test(v[1] || "") || /popularity="exotic"/.test(v[2])
                })
            }
        }

        layouts.push(layout)
    }

    layouts.sort(function (a, b) { return a.label.localeCompare(b.label) })
    return layouts
}

function find(layouts, code) {
    for (var i = 0; i < (layouts || []).length; i++)
        if (layouts[i].code === code)
            return layouts[i]
    return null
}

// "Layout (variant)" for a spec such as "de(nodeadkeys)" or "us".
function specLabel(layouts, spec) {
    var parts = splitSpec(spec)
    var layout = find(layouts, parts.layout)
    if (!layout)
        return parts.variant ? parts.layout + " (" + parts.variant + ")" : parts.layout
    if (!parts.variant)
        return layout.label
    for (var i = 0; i < layout.variants.length; i++)
        if (layout.variants[i].name === parts.variant)
            return layout.variants[i].label
    return layout.label + " (" + parts.variant + ")"
}

// "de(nodeadkeys)" -> { layout: "de", variant: "nodeadkeys" }.
function splitSpec(spec) {
    var s = String(spec || "").trim()
    var m = /^([a-z][a-z0-9_-]*)(?:\(([a-z0-9][a-z0-9_+-]*)\))?$/i.exec(s)
    if (!m)
        return { layout: "", variant: "" }
    return { layout: m[1].toLowerCase(), variant: m[2] || "" }
}

function joinSpec(layout, variant) {
    return variant ? layout + "(" + variant + ")" : layout
}

// The names of a layout's languages ("German"), falling back to the layout's
// own label when no name is known.
function languagesOf(layout, variant) {
    var codes = (variant && variant.languages.length > 0) ? variant.languages : layout.languages
    var names = []
    for (var i = 0; i < codes.length; i++) {
        var n = languageName(codes[i])
        if (n && names.indexOf(n) < 0)
            names.push(n)
    }
    return names
}

// Every layout and variant as one flat list for a search box:
// [{ spec, label, layout, variant, languages: [names], exotic }].
function entries(layouts) {
    var out = []
    for (var i = 0; i < (layouts || []).length; i++) {
        var l = layouts[i]
        // "custom" is a placeholder for a file the person writes, not a layout.
        if (l.code === "custom")
            continue
        out.push({ spec: l.code, label: l.label, layout: l.code, variant: "", languages: languagesOf(l, null), exotic: l.exotic })
        for (var j = 0; j < l.variants.length; j++) {
            var v = l.variants[j]
            out.push({ spec: joinSpec(l.code, v.name), label: v.label, layout: l.code, variant: v.name,
                       languages: languagesOf(l, v), exotic: v.exotic })
        }
    }
    return out
}

// Entries matching every word of `query` in their label, code, variant or
// language names; the plain layouts first, then by label. An empty query
// gives the plain (non-exotic) layouts.
function search(list, query, limit) {
    var words = String(query || "").toLowerCase().split(/\s+/).filter(function (w) { return w !== "" })
    var max = limit > 0 ? limit : 200
    var hits = []

    for (var i = 0; i < (list || []).length; i++) {
        var e = list[i]
        if (words.length === 0) {
            if (e.variant === "" && !e.exotic)
                hits.push(e)
            continue
        }
        var hay = (e.label + " " + e.spec + " " + e.languages.join(" ")).toLowerCase()
        var ok = true
        for (var w = 0; w < words.length && ok; w++)
            ok = hay.indexOf(words[w]) >= 0
        if (ok)
            hits.push(e)
    }

    hits.sort(function (a, b) {
        if ((a.variant === "") !== (b.variant === ""))
            return a.variant === "" ? -1 : 1
        if (a.exotic !== b.exotic)
            return a.exotic ? 1 : -1
        return a.label.localeCompare(b.label)
    })
    return hits.slice(0, max)
}

// The variants of one layout as entries (the plain layout first).
function variantsOf(list, layoutCode) {
    return (list || []).filter(function (e) { return e.layout === layoutCode })
}

// Hyprland's kb_layout and kb_variant strings ("us,de", ",nodeadkeys") ->
// specs ["us", "de(nodeadkeys)"]. Entries that are not a plain layout name
// are dropped.
function specsFromOptions(layoutText, variantText) {
    var layouts = String(layoutText || "").split(",")
    var variants = String(variantText || "").split(",")
    var out = []
    for (var i = 0; i < layouts.length; i++) {
        var layout = layouts[i].trim()
        var variant = (variants[i] || "").trim()
        if (!/^[a-z][a-z0-9_-]*$/i.test(layout))
            continue
        if (variant !== "" && !/^[a-z0-9][a-z0-9_+-]*$/i.test(variant))
            variant = ""
        out.push(joinSpec(layout.toLowerCase(), variant))
    }
    return out
}

// The reverse: specs -> { layout: "us,de", variant: ",nodeadkeys" }.
function optionsFromSpecs(specs) {
    var layouts = []
    var variants = []
    for (var i = 0; i < (specs || []).length; i++) {
        var p = splitSpec(specs[i])
        if (p.layout === "")
            continue
        layouts.push(p.layout)
        variants.push(p.variant)
    }
    return { layout: layouts.join(","), variant: variants.some(function (v) { return v !== "" }) ? variants.join(",") : "" }
}

// Which of `specs` Hyprland's active keymap name ("German (no dead keys)")
// is: its index, or -1. A variant's own name wins over its layout's.
function indexForKeymap(layouts, specs, keymapName) {
    var name = String(keymapName || "").trim()
    if (name === "")
        return -1
    for (var i = 0; i < (specs || []).length; i++)
        if (specLabel(layouts, specs[i]) === name)
            return i
    return -1
}

// The short code shown on the Island for a spec ("de(nodeadkeys)" -> "DE"),
// from the rules file's shortDescription; "" when the layout is unknown.
function shortCode(layouts, spec) {
    var layout = find(layouts, splitSpec(spec).layout)
    return layout ? String(layout.short).slice(0, 3).toUpperCase() : ""
}

// The spec whose layout or variant is called `keymapName` in the rules file,
// "" if none (for a keymap set outside DynoShell).
function specForKeymap(layouts, keymapName) {
    var name = String(keymapName || "").trim()
    for (var i = 0; i < (layouts || []).length; i++) {
        var l = layouts[i]
        if (l.label === name)
            return l.code
        for (var j = 0; j < l.variants.length; j++)
            if (l.variants[j].label === name)
                return joinSpec(l.code, l.variants[j].name)
    }
    return ""
}
