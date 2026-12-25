import QtQuick
import "../data/InputSettings.js" as InputSettings

// One connected mouse or touchpad (Settings > Mouse & Touchpad). Folded, it
// says whether the device follows the general settings or has its own; open,
// "Own settings" turns on speed, acceleration, scroll speed, natural
// scrolling and left-handed buttons for this device alone (Hyprland's
// hl.device). Turning it off forgets them: the device follows the general
// settings again.
SettingsExpander {
    id: root

    required property var manager
    required property var device          // { name, touchpad }

    readonly property var own: InputSettings.deviceEffective(root.manager.values, root.device.name, root.manager.effective)

    title: InputSettings.deviceLabel(root.device.name)
    icon: root.device.touchpad ? "touchpad" : "mouse"
    description: root.own.custom
        ? "Own settings · speed " + root.own.speed.toFixed(1) + (root.own.acceleration === "flat" ? ", flat" : "")
        : "Follows the general settings"

    function set(key, value) {
        root.manager.setDeviceOption(root.device.name, key, value)
    }

    SettingsToggle {
        settings: root.settings
        title: "Own settings for this device"
        icon: "layers"
        description: "Off: it uses the settings above, like every other " + (root.device.touchpad ? "touchpad." : "mouse.")
        value: root.own.custom

        onValueEdited: nextValue => {
            if (nextValue)
                root.set("speed", root.own.speed)
            else
                root.manager.resetDevice(root.device.name)
        }
    }

    SettingsSlider {
        visible: root.own.custom
        settings: root.settings
        title: "Speed"
        icon: "speed"
        value: root.own.speed
        minimum: -1
        maximum: 1
        stepSize: 0.1
        decimals: 1

        onValueEdited: nextValue => root.set("speed", nextValue)
    }

    SettingsChoice {
        visible: root.own.custom
        settings: root.settings
        title: "Acceleration"
        icon: "cursor"
        options: [{ value: "adaptive", label: "Adaptive" }, { value: "flat", label: "Flat (none)" }]
        value: root.own.acceleration

        onValueEdited: nextValue => root.set("acceleration", nextValue)
    }

    SettingsSlider {
        visible: root.own.custom
        settings: root.settings
        title: "Scroll speed"
        icon: "scroll"
        value: root.own.scrollSpeed
        minimum: 0.1
        maximum: 5
        stepSize: 0.1
        decimals: 1
        unit: "x"

        onValueEdited: nextValue => root.set("scrollSpeed", nextValue)
    }

    SettingsToggle {
        visible: root.own.custom
        settings: root.settings
        title: "Natural scrolling"
        icon: "scroll"
        value: root.own.naturalScroll

        onValueEdited: nextValue => root.set("naturalScroll", nextValue)
    }

    SettingsToggle {
        visible: root.own.custom
        settings: root.settings
        title: "Left-handed"
        icon: "swap"
        value: root.own.leftHanded

        onValueEdited: nextValue => root.set("leftHanded", nextValue)
    }
}
