.pragma library
.import "SystemShortcuts.js" as SystemShortcuts

// The installed apps as something to pick one from (AppPicker.qml). Pure and
// unit-tested; `entries` are Quickshell's DesktopEntries.

// [{ id, name, icon, command, terminal }], by name; what is typed is looked for
// in the name, and names that start with it come first. An app without a command
// or that asks not to be shown is left out.
function list(entries, query) {
    var want = String(query || "").trim().toLowerCase()
    var known = {}
    var out = []

    for (var i = 0; i < entries.length; ++i) {
        var e = entries[i]

        if (!e || e.noDisplay === true)
            continue

        var command = SystemShortcuts.entryCommand(e)
        var name = String(e.name || e.id || "")
        var at = name.toLowerCase().indexOf(want)

        if (command === "" || at < 0 || known[name + "\n" + command])
            continue

        known[name + "\n" + command] = true
        out.push({ id: String(e.id || ""), name: name, icon: String(e.icon || ""), command: command, terminal: e.runInTerminal === true, first: want !== "" && at === 0 })
    }

    return out.sort(function (a, b) {
        if (a.first !== b.first)
            return a.first ? -1 : 1

        var x = a.name.toLowerCase()
        var y = b.name.toLowerCase()

        return x < y ? -1 : x > y ? 1 : 0
    })
}
