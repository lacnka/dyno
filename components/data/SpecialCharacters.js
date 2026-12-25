.pragma library

// Characters that are hard to type on most layouts, for the picker on the
// Keyboard page (a click copies one), and examples of the Compose key.
// Pure and unit-tested (tests/unit/special-characters.test.cjs).

// "character name" pairs, separated by "|".
var GROUPS = [
    { id: "accents", title: "Accented letters", icon: "type", text:
        "à a grave|á a acute|â a circumflex|ä a diaeresis|ã a tilde|å a ring|ā a macron|ą a ogonek|æ ae|" +
        "ç c cedilla|č c caron|ć c acute|ď d caron|đ d stroke|è e grave|é e acute|ê e circumflex|ë e diaeresis|ē e macron|ę e ogonek|ě e caron|" +
        "ğ g breve|ì i grave|í i acute|î i circumflex|ï i diaeresis|ı dotless i|ł l stroke|ñ n tilde|ń n acute|ň n caron|" +
        "ò o grave|ó o acute|ô o circumflex|ö o diaeresis|õ o tilde|ø o stroke|ő o double acute|œ oe|ř r caron|" +
        "ś s acute|š s caron|ş s cedilla|ß sharp s|ť t caron|ù u grave|ú u acute|û u circumflex|ü u diaeresis|ů u ring|ű u double acute|" +
        "ý y acute|ÿ y diaeresis|ź z acute|ż z dot|ž z caron|þ thorn|ð eth|" +
        "À A grave|Á A acute|Â A circumflex|Ä A diaeresis|Å A ring|Æ AE|Ç C cedilla|È E grave|É E acute|Ê E circumflex|" +
        "Ñ N tilde|Ó O acute|Ö O diaeresis|Ø O stroke|Œ OE|Š S caron|Ü U diaeresis|Ž Z caron|ẞ capital sharp s" },
    { id: "currency", title: "Currency", icon: "coins", text:
        "€ euro|£ pound|¥ yen yuan|¢ cent|$ dollar|₹ indian rupee|₽ ruble|₩ won|₺ turkish lira|₫ dong|₱ peso|₦ naira|" +
        "₪ shekel|₴ hryvnia|₸ tenge|฿ baht|₿ bitcoin|¤ currency|Rp rupiah" },
    { id: "punctuation", title: "Punctuation", icon: "quote", text:
        "– en dash|— em dash|… ellipsis|« left guillemet|» right guillemet|‹ single left guillemet|› single right guillemet|" +
        "“ left double quote|” right double quote|‘ left single quote|’ right single quote apostrophe|„ low double quote|‚ low single quote|" +
        "¡ inverted exclamation|¿ inverted question|• bullet|· middle dot|§ section|¶ pilcrow paragraph|† dagger|‡ double dagger|" +
        "° degree|′ prime minute|″ double prime second|‰ per mille|№ numero|‽ interrobang|※ reference mark" },
    { id: "maths", title: "Maths", icon: "calculator", text:
        "± plus minus|× multiply times|÷ divide|≠ not equal|≈ almost equal|≤ less or equal|≥ greater or equal|∞ infinity|" +
        "√ square root|∑ sum|∏ product|∫ integral|∂ partial|∆ increment delta|∇ nabla|π pi|µ micro|" +
        "² squared|³ cubed|¹ superscript one|½ half|⅓ third|¼ quarter|¾ three quarters|" +
        "∈ element of|∉ not element of|∩ intersection|∪ union|⊂ subset|⊃ superset|∧ and|∨ or|¬ not|∀ for all|∃ exists|∅ empty set|≡ identical|∝ proportional" },
    { id: "arrows", title: "Arrows", icon: "arrow-right", text:
        "← left arrow|→ right arrow|↑ up arrow|↓ down arrow|↔ left right arrow|↕ up down arrow|⇐ left double arrow|⇒ right double arrow implies|" +
        "⇔ left right double arrow iff|↩ return arrow|↪ hook arrow|⟵ long left arrow|⟶ long right arrow|↗ north east arrow|↘ south east arrow|" +
        "↖ north west arrow|↙ south west arrow|⤴ arrow up curve|⤵ arrow down curve|⏎ return symbol" },
    { id: "greek", title: "Greek", icon: "type", text:
        "α alpha|β beta|γ gamma|δ delta|ε epsilon|ζ zeta|η eta|θ theta|ι iota|κ kappa|λ lambda|μ mu|ν nu|ξ xi|ο omicron|" +
        "π pi|ρ rho|σ sigma|ς final sigma|τ tau|υ upsilon|φ phi|χ chi|ψ psi|ω omega|" +
        "Γ capital gamma|Δ capital delta|Θ capital theta|Λ capital lambda|Ξ capital xi|Π capital pi|Σ capital sigma|Φ capital phi|Ψ capital psi|Ω capital omega ohm" },
    { id: "symbols", title: "Symbols", icon: "star", text:
        "© copyright|® registered|™ trademark|✓ check mark|✗ cross ballot|★ black star|☆ white star|♥ heart|♦ diamond|♣ club|♠ spade|" +
        "☺ smiley|☼ sun|☾ moon|♪ note|♫ notes|⌘ command|⌥ option|⇧ shift|⌫ backspace|⌨ keyboard|✉ envelope|☎ telephone|⚠ warning|" +
        "♂ male|♀ female|⚥ intersex|☮ peace|☯ yin yang|∴ therefore|∵ because" }
]

var parsed = null

function groups() {
    if (parsed !== null)
        return parsed
    parsed = GROUPS.map(function (g) {
        var items = g.text.split("|").map(function (pair) {
            var at = pair.indexOf(" ")
            return { text: pair.slice(0, at), name: pair.slice(at + 1) }
        })
        return { id: g.id, title: g.title, icon: g.icon, items: items }
    })
    return parsed
}

function group(id) {
    var all = groups()
    for (var i = 0; i < all.length; i++)
        if (all[i].id === id)
            return all[i]
    return null
}

// Characters whose name has every word of `query` (or that are `query`).
function search(query, limit) {
    var q = String(query || "").trim().toLowerCase()
    var words = q.split(/\s+/).filter(function (w) { return w !== "" })
    var max = limit > 0 ? limit : 80
    var out = []
    if (words.length === 0)
        return out
    var all = groups()
    for (var g = 0; g < all.length; g++) {
        for (var i = 0; i < all[g].items.length && out.length < max; i++) {
            var item = all[g].items[i]
            var ok = item.text.toLowerCase() === q
            if (!ok) {
                ok = true
                for (var w = 0; w < words.length && ok; w++)
                    ok = (" " + item.name).indexOf(" " + words[w]) >= 0
            }
            if (ok && !out.some(function (o) { return o.text === item.text }))
                out.push(item)
        }
    }
    return out
}

// What the Compose key does, as examples: press Compose, then the keys.
var COMPOSE_EXAMPLES = [
    { keys: ["'", "e"], result: "é" }, { keys: ["`", "a"], result: "à" }, { keys: ["^", "o"], result: "ô" },
    { keys: ["\"", "u"], result: "ü" }, { keys: ["~", "n"], result: "ñ" }, { keys: [",", "c"], result: "ç" },
    { keys: ["o", "a"], result: "å" }, { keys: ["s", "s"], result: "ß" }, { keys: ["a", "e"], result: "æ" },
    { keys: ["=", "e"], result: "€" }, { keys: ["-", "l"], result: "£" }, { keys: ["o", "c"], result: "©" },
    { keys: ["-", ">"], result: "→" }, { keys: ["+", "-"], result: "±" }, { keys: ["1", "2"], result: "½" },
    { keys: ["-", "-", "-"], result: "—" }, { keys: [".", "."], result: "…" }, { keys: ["<", "<"], result: "«" }
]
