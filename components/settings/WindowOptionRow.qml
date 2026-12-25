import QtQuick
import "../data/WindowOptions.js" as WindowOptions

// One row of WindowOptions.js (R70): it shows the value Hyprland has now, and
// its button gives the option back to the person's own config once it was
// changed here. Dimmed while the option does nothing, and while the running
// Hyprland does not have it (then it says so).
OptionRow {
    id: root

    // InputOptionsManager.
    required property var manager

    readonly property string missing: WindowOptions.missing(root.option, root.info)

    now: root.manager.effective[root.option.key]
    changed: Object.prototype.hasOwnProperty.call(root.manager.values, root.option.key)
    usable: root.missing === "" && WindowOptions.inUse(root.option, root.manager.effective)
    note: root.missing !== "" ? root.missing : WindowOptions.noteOf(root.option, root.now)

    info: root.manager.hyprInfo
    context: root.manager.colourContext

    onEdited: next => root.manager.setOption(root.option.key, next)
    onUndone: root.manager.resetOption(root.option.key)
}
