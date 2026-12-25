pragma Singleton
import QtQuick
QtObject {
    property var applications: ({ values: [] })
    signal applicationsChanged2()

    // By the name of the desktop file or the class it says.
    function heuristicLookup(name) {
        const same = text => String(text || "").toLowerCase() === String(name).toLowerCase()
        return applications.values.filter(e => e && (same(e.id) || same(e.startupClass)))[0] || null
    }
}
