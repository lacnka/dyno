import QtQuick
import Quickshell.Services.UPower
import "../data/PowerRules.js" as PowerRules

QtObject {

    // =================================
    // BATTERY DEVICE
    // =================================

    // Physical battery: used for battery health.
    readonly property var physicalBattery: {
        const devices = UPower.devices.values

        return devices.find(device =>
            device
            && device.isLaptopBattery
            && device.isPresent
            && device.ready
        ) ?? null
    }

    // DisplayDevice: used for system-wide battery information.
    readonly property var battery: {
        const display = UPower.displayDevice

        // A desktop's display device is "ready" but holds no battery (it
        // showed a red 0 %); only a present battery counts (R53).
        if (display && display.ready && display.isPresent)
            return display

        return physicalBattery
    }

    readonly property var batteryHealthDevice: physicalBattery ?? battery

    readonly property bool batteryAvailable: battery !== null && battery !== undefined && battery.ready

    // =================================
    // BATTERY PERCENTAGE
    // =================================

    function normalizePercentage(value) {
        const raw = Number(value)

        if (!Number.isFinite(raw) || raw < 0)
            return -1

        // Supports both fractional and 0-100 values.
        const percentage = raw <= 1
            ? raw * 100
            : raw

        return Math.max(0, Math.min(100, Math.round(percentage)))
    }

    readonly property int batteryPercentage: batteryAvailable ? normalizePercentage(battery.percentage) : -1

    // =================================
    // BATTERY STATUS
    // =================================

    readonly property string batteryStatus: {
        if (!batteryAvailable)
            return "Battery unavailable"

        switch (battery.state) {
        case UPowerDeviceState.Charging:
            return "Charging"

        case UPowerDeviceState.Discharging:
            return "On battery"

        case UPowerDeviceState.FullyCharged:
            return "Fully charged"

        case UPowerDeviceState.PendingCharge:
            return "Plugged in"

        case UPowerDeviceState.PendingDischarge:
            return "On battery"

        case UPowerDeviceState.Empty:
            return "Battery empty"

        default:
            return "Unknown"
        }
    }

    // What the idle Island shows next to the clock:
    //   "charging"  the battery is charging;
    //   "plugged"   a charger is connected but nothing is charging (the battery
    //               is full, or charging is held back);
    //   ""          on battery, no battery (a desktop PC) or an unknown state.
    readonly property string chargeMode: {
        if (!batteryAvailable)
            return ""

        switch (battery.state) {
        case UPowerDeviceState.Charging:
            return "charging"

        case UPowerDeviceState.FullyCharged:
        case UPowerDeviceState.PendingCharge:
            return "plugged"

        default:
            return ""
        }
    }

    // =================================
    // ON BATTERY, FULL (Settings > Power, PowerAutomation)
    // =================================

    // Running from the battery (UPower's own answer, so a desktop is never on battery).
    readonly property bool runningOnBattery: UPower.onBattery === true

    readonly property bool discharging:
        batteryAvailable
        && (battery.state === UPowerDeviceState.Discharging
            || battery.state === UPowerDeviceState.PendingDischarge
            || battery.state === UPowerDeviceState.Empty)

    readonly property bool fullyCharged: batteryAvailable && battery.state === UPowerDeviceState.FullyCharged

    // Other things with a battery that UPower knows (a mouse, headphones...):
    // [{ name, kind, percent, charging }]. Types: quickshell's UPowerDeviceType
    // (1 line power, 2 battery, 4 monitor, 11 computer are not shown).
    readonly property var otherDevices: {
        const devices = UPower.devices && UPower.devices.values ? UPower.devices.values : []
        const out = []
        for (const device of devices) {
            if (!device || !device.ready || device.isLaptopBattery)
                continue
            const type = Number(device.type)
            if (type === 0 || type === 1 || type === 2 || type === 4 || type === 11)
                continue
            const percent = PowerRules.devicePercent(device.percentage)
            if (percent < 0)
                continue
            const kind = PowerRules.deviceKind(type)
            out.push({
                name: String(device.model || "").trim() !== "" ? String(device.model).trim() : kind,
                kind: kind,
                percent: percent,
                charging: device.state === UPowerDeviceState.Charging
            })
        }
        return out
    }

    // =================================
    // BATTERY TIME ESTIMATE
    // =================================

    function formatDuration(seconds) {
        const totalMinutes = Math.round(seconds / 60)

        const hours = Math.floor(totalMinutes / 60)
        const minutes = totalMinutes % 60

        if (hours <= 0)
            return minutes + " min"

        if (minutes <= 0)
            return hours + " hr"

        return hours + " hr " + minutes + " min"
    }

    readonly property string batteryTimeText: {
        if (!batteryAvailable)
            return "Estimate unavailable"

        if (
            battery.state === UPowerDeviceState.FullyCharged
        ) {
            return "Fully charged"
        }

        const charging = battery.state === UPowerDeviceState.Charging

        const seconds = Number(charging ? battery.timeToFull : battery.timeToEmpty)

        if (!Number.isFinite(seconds) || seconds <= 0)
            return batteryStatus

        return charging
            ? "Full in " + formatDuration(seconds)
            : formatDuration(seconds) + " remaining"
    }

    // =================================
    // BATTERY HEALTH
    // =================================

    readonly property string batteryHealthText: {
        const device = batteryHealthDevice

        if (
            !device
            || !device.healthSupported
        ) {
            return "Unavailable"
        }

        const health = normalizePercentage(device.healthPercentage)

        if (health < 0)
            return "Unavailable"

        return health + "%"
    }
    
    // =================================
    // BATTERY ENERGY
    // =================================

    readonly property string batteryEnergyText: {
        if (!batteryAvailable)
            return "--"

        const energy = Number(battery.energy)
        const capacity = Number(battery.energyCapacity)

        if (
            !Number.isFinite(energy)
            || !Number.isFinite(capacity)
            || capacity <= 0
        ) {
            return "--"
        }

        return energy.toFixed(1)
            + " / "
            + capacity.toFixed(1)
            + " Wh"
    }

    // =================================
    // CHARGE / DISCHARGE RATE
    // =================================

    readonly property string batteryRateText: {
        if (!batteryAvailable)
            return "--"

        const rate = Number(battery.changeRate)

        if (
            !Number.isFinite(rate)
            || Math.abs(rate) < 0.05
        ) {
            return "Power rate unavailable"
        }

        const watts = Math.abs(rate).toFixed(1)

        return rate > 0
            ? "Charging at " + watts + " W"
            : "Using " + watts + " W"
    }

    // =================================
    // POWER PROFILES
    // =================================

    readonly property bool maxModeAvailable: PowerProfiles.hasPerformanceProfile

    // Lite = Balanced
    // Eco  = PowerSaver
    // Max  = Performance

    readonly property string activeMode: {
        const profile = PowerProfiles.profile

        if (profile === PowerProfile.Balanced)
            return "lite"

        if (profile === PowerProfile.PowerSaver)
            return "eco"

        if (profile === PowerProfile.Performance)
            return "max"

        return "unknown"
    }

    // Change the actual system power profile.
    function setMode(mode) {
        switch (mode) {
        case "lite":
            PowerProfiles.profile = PowerProfile.Balanced
            return true

        case "eco":
            PowerProfiles.profile = PowerProfile.PowerSaver
            return true

        case "max":
            if (!maxModeAvailable)
                return false

            PowerProfiles.profile = PowerProfile.Performance
            return true
        }

        return false
    }
}