import QtQuick

// Stub of Quickshell's QsMenuOpener: the children of a stand-in menu handle
// are its `entries` list. Like the real one (src/core/qsmenu.cpp), an opener
// holds a reference to its menu while it is set and drops it when the menu
// changes; a stand-in menu whose last reference goes empties its whole tree,
// as Quickshell deletes a DBus menu whose handle has no reference left.
QtObject {
    id: opener

    property var menu: null
    property var held: null

    onMenuChanged: {
        const previous = opener.held
        opener.held = opener.menu
        if (opener.menu && opener.menu.ref) opener.menu.ref()
        if (previous && previous.unref) previous.unref()
    }

    Component.onDestruction: if (opener.held && opener.held.unref) opener.held.unref()

    readonly property var children: ({ values: menu && menu.alive !== false && menu.entries ? menu.entries : [] })
}
