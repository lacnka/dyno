import QtQuick

// The picture at the top of a tab of the Windows group: WindowStage with the
// values of the page. Each tab shows in it what it sets.
WindowStage {
    id: root

    // The page (WindowPage).
    required property var page

    settings: root.page.settings
    effective: root.page.effective
    context: root.page.hasOptions ? root.page.inputOptionsManager.colourContext : ({})
    animation: root.page.shell("windowAnimation", "hyprland")
    speed: root.page.shell("animationSpeed", 5)
    curve: root.page.curveOf(root.page.shell("animationCurve", "dynoshell"))
}
