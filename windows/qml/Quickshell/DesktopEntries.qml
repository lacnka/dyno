pragma Singleton
import QtQuick

// The apps of the Start menu.
QtObject {
    id: root

    property var applications: ({ values: root.entries(Native.apps) })

    function entries(list) {
        return list.map(a => Object.assign({ genericName: "", comment: "", keywords: [], categories: [], noDisplay: false,
            runInTerminal: false, startupClass: "", command: [a.id], execString: a.id, actions: [],
            execute: () => Native.launch(a.id) }, a))
    }

    function heuristicLookup(name) {
        const want = String(name || "").toLowerCase()
        return want === "" ? null : root.applications.values.filter(e => e.id.toLowerCase() === want || e.name.toLowerCase() === want || String(e.program).toLowerCase() === want)[0] || null
    }
}
