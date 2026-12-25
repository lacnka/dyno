.pragma library

// Pure logic of the configuration store: versioned schema migration,
// validation and clamping, export/import text, and named profiles.
// The schema (ConfigSchema.js) is passed in. No I/O; unit-tested with Node
// (tests/unit/config-store.test.cjs).

var SCHEMA_VERSION = 4
var FORMAT = "dynoshell-settings"

// MIGRATIONS[n] upgrades values written by schema version n to n + 1.
//   1 -> 2: settings.json becomes a validated, versioned file; values were
//           written by hand-edited or older builds, so nothing is renamed,
//           only the version is raised and validation runs afterwards.
//   2 -> 3: the hovered idle surface spent 6 px of its height on the gap between
//           the clock and the date and only 4 px on the edges. The default
//           edge inset is now 7; a stored 4 (the old default) is raised to
//           it, any other value was chosen by the user and is kept.
//   3 -> 4: the shadow colour can follow the theme, and does unless something
//           else is chosen (R70): the old default, black, becomes the new one.
//           A colour written by hand (there was no control for it) stays; its
//           alpha was never used and is dropped.
var MIGRATIONS = {
    1: function (values) { return values },
    2: function (values) {
        var next = shallowCopy(values)

        if (next.hoverContentVerticalInset === 4)
            next.hoverContentVerticalInset = 8

        return next
    },
    3: function (values) {
        var next = shallowCopy(values)

        if (/^#(?:[0-9A-Fa-f]{2})?000000$/.test(next.shadowColor))
            next.shadowColor = "theme~70"
        else if (/^#[0-9A-Fa-f]{8}$/.test(next.shadowColor))
            next.shadowColor = "#" + next.shadowColor.slice(3)

        return next
    }
}

// Returns { values, from, to, applied } for values written by `version`.
function migrate(values, version, migrations, target) {
    var steps = migrations || MIGRATIONS
    var goal = target === undefined ? SCHEMA_VERSION : target
    var current = Number(version)
    var result = shallowCopy(values)
    var applied = 0

    if (!isFinite(current) || current < 1)
        current = 1

    var from = current

    while (current < goal) {
        var step = steps[current]

        if (typeof step !== "function")
            break

        result = step(result)
        current++
        applied++
    }

    return { values: result, from: from, to: current, applied: applied }
}

function shallowCopy(object) {
    var copy = {}

    for (var key in object)
        copy[key] = object[key]

    return copy
}

function defaults(schema) {
    var values = {}

    for (var i = 0; i < schema.length; ++i)
        values[schema[i].k] = schema[i].d

    return values
}

function findEntry(schema, key) {
    for (var i = 0; i < schema.length; ++i)
        if (schema[i].k === key)
            return schema[i]

    return null
}

// Coerces one value. Returns { ok, value, note }; when ok is false the
// default is returned in `value`.
function coerce(entry, raw) {
    var fallback = { ok: false, value: entry.d }

    if (entry.t === "bool") {
        if (typeof raw === "boolean")
            return { ok: true, value: raw }

        return fallback
    }

    if (entry.t === "int" || entry.t === "real") {
        var number = typeof raw === "number" ? raw : NaN

        if (!isFinite(number))
            return fallback

        if (entry.t === "int")
            number = Math.round(number)

        var low = entry.min === undefined ? -Infinity : entry.min
        var high = entry.max === undefined ? Infinity : entry.max
        var clamped = Math.max(low, Math.min(high, number))

        return { ok: true, value: clamped, note: clamped !== number ? "clamped" : "" }
    }

    if (entry.t === "string") {
        if (typeof raw !== "string")
            return fallback

        if (entry.maxLength !== undefined && raw.length > entry.maxLength)
            return fallback

        if (entry.oneOf && entry.oneOf.indexOf(raw) < 0)
            return fallback

        if (entry.pattern && !new RegExp(entry.pattern).test(raw))
            return fallback

        return { ok: true, value: raw }
    }

    return fallback
}

// Keeps known keys only; invalid values fall back to their default.
// Keys that are absent stay absent (a profile or import may be partial).
// Returns { values, problems: [string] }.
function validate(schema, values) {
    var clean = {}
    var problems = []

    for (var key in values) {
        var entry = findEntry(schema, key)

        if (!entry) {
            if (key !== "schemaVersion")
                problems.push("Unknown setting ignored: " + key)

            continue
        }

        var result = coerce(entry, values[key])

        if (!result.ok)
            problems.push("Invalid value for " + key + "; using the default.")
        else if (result.note === "clamped")
            problems.push("Value for " + key + " was out of range and was clamped.")

        clean[key] = result.value
    }

    return { values: clean, problems: problems }
}

// Values that differ from the given current values.
function changedValues(current, next) {
    var changed = {}

    for (var key in next)
        if (current[key] !== next[key])
            changed[key] = next[key]

    return changed
}

// =================================
// EXPORT / IMPORT
// =================================

function exportText(values, schema) {
    var out = {}

    for (var i = 0; i < schema.length; ++i) {
        var key = schema[i].k

        if (values[key] !== undefined)
            out[key] = values[key]
    }

    return JSON.stringify({
        format: FORMAT,
        schemaVersion: SCHEMA_VERSION,
        values: out
    }, null, 2)
}

// Why `text` cannot be a settings file; "" when it can. An empty file holds
// nothing that could be lost.
function settingsProblem(text) {
    if (String(text || "").trim() === "")
        return ""

    try {
        var data = JSON.parse(text)
    } catch (e) {
        return "it is not valid JSON"
    }

    return data !== null && typeof data === "object" && !Array.isArray(data) ? "" : "it does not hold settings"
}

// Returns { ok, error, values, problems, migratedFrom }.
function importText(text, schema, migrations) {
    var parsed

    try {
        parsed = JSON.parse(String(text || ""))
    } catch (error) {
        return { ok: false, error: "The file is not valid JSON.", values: {}, problems: [] }
    }

    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed))
        return { ok: false, error: "Unexpected file content.", values: {}, problems: [] }

    var version = parsed.schemaVersion
    var payload = parsed.values

    // A bare settings.json (flat object written by the adapter) is accepted too.
    if (parsed.format === undefined && payload === undefined) {
        payload = parsed
        version = parsed.schemaVersion === undefined ? 1 : parsed.schemaVersion
    } else if (parsed.format !== FORMAT || !payload || typeof payload !== "object") {
        return { ok: false, error: "This is not a DynoShell settings file.", values: {}, problems: [] }
    }

    if (Number(version) > SCHEMA_VERSION)
        return {
            ok: false,
            error: "The file was written by a newer DynoShell (schema " + version + ").",
            values: {},
            problems: []
        }

    var migrated = migrate(payload, version, migrations)
    var checked = validate(schema, migrated.values)

    return {
        ok: true,
        error: "",
        values: checked.values,
        problems: checked.problems,
        migratedFrom: migrated.from
    }
}

// =================================
// PROFILES  (stored as one JSON object string: { name: values })
// =================================

// Stored profile: { schemaVersion, values }. A flat object (written before
// profiles carried a version) is read as schema 1. Maps use null-prototype
// objects so a name such as "constructor" or "__proto__" is just a name.
function parseProfiles(text) {
    try {
        var parsed = JSON.parse(String(text || "{}"))

        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed))
            return Object.create(null)

        var profiles = Object.create(null)

        Object.keys(parsed).forEach(function (name) {
            if (validProfileName(name) && parsed[name] && typeof parsed[name] === "object")
                profiles[name] = parsed[name]
        })

        return profiles
    } catch (error) {
        return Object.create(null)
    }
}

function hasProfile(profiles, name) {
    return Object.prototype.hasOwnProperty.call(profiles, name)
}

// { version, values } for either profile format.
function profileEntry(raw) {
    if (raw && typeof raw.schemaVersion === "number" && raw.values && typeof raw.values === "object")
        return { version: raw.schemaVersion, values: raw.values }

    return { version: 1, values: raw }
}

function validProfileName(name) {
    var text = String(name === undefined ? "" : name)

    return text.length > 0 && text.length <= 32 && text === text.trim() && !/[\u0000-\u001f]/.test(text)
}

function profileNames(text) {
    return Object.keys(parseProfiles(text)).sort(function (a, b) {
        return a.toLowerCase() < b.toLowerCase() ? -1 : a.toLowerCase() > b.toLowerCase() ? 1 : 0
    })
}

// Profiles hold appearance and layout, not machine-specific or personal values,
// and never the safety settings (screen lock, idle and power): applying a
// "look" profile must not turn the lock screen off (R53).
// The user's own data kept in the settings file: saved profiles, alarms and typing-test results. A profile never
// saves or applies them (applying an old profile used to bring back its old profile list, wiping the newer ones,
// and roll back alarms), and "Reset to defaults" keeps them (R67).
// The mode to go back to after the automatic power saver is no choice of a look either (R75).
var USER_DATA = ["profilesJson", "alarmsJson", "typingResultsJson", "powerSaverPrevious"]

var PROFILE_EXCLUDED = USER_DATA.concat(["weatherLocationName", "weatherCountryCode", "notificationMutedApps", "osLogoId", "keybindingsJson", "terminalApp", "environmentJson", "startupAppsJson", "adminWindowEnabled", "hyprlandConfigJson", "inputOptionsJson", "titleBarsJson", "settingsWindowJson", "displaySettingsJson", "wallpaperPerMonitorJson",
    // Habits and safety, not a look (R75): a profile saved before "Record copied items" was turned off must not turn it on.
    "clipboardRecordingEnabled", "updateChannel", "updateAutoCheck", "worldClocksJson", "alarmRiseSeconds", "alarmSnoozeMinutes", "alarmRingMinutes",
    "soundQuietHours", "soundQuietFrom", "soundQuietTo", "dndScheduleEnabled", "dndScheduleStart", "dndScheduleEnd", "caffeineAutoStopMinutes",
    "nightLightEnabled", "nightLightMode", "nightLightFrom", "nightLightTo", "nightLightTemperature",
    "batteryLowNotice", "batteryLowLevel", "batteryFullNotice", "notificationSuppressDaemonBanners",
    "lockScreenEnabled", "lockBeforeSleep", "idleLockMinutes", "idleScreensOffMinutes", "idleSleepMinutes", "idleSleepOnBatteryOnly", "powerSaverOnBattery", "powerSaverBelow"])

function profileValues(values, schema) {
    var out = {}

    for (var i = 0; i < schema.length; ++i) {
        var key = schema[i].k

        if (PROFILE_EXCLUDED.indexOf(key) < 0 && values[key] !== undefined)
            out[key] = values[key]
    }

    return out
}

// Returns { ok, error, text }.
function saveProfile(text, name, values, schema) {
    var trimmed = String(name === undefined ? "" : name).trim()

    if (!validProfileName(trimmed))
        return { ok: false, error: "Use 1 to 32 characters for the profile name.", text: String(text || "{}") }

    var profiles = parseProfiles(text)

    profiles[trimmed] = { schemaVersion: SCHEMA_VERSION, values: profileValues(values, schema) }

    var out = JSON.stringify(profiles)
    var limit = profilesLimit(schema)

    // Over the stored limit the whole profiles text would be thrown away as
    // invalid on the next load: refuse instead and keep the existing ones.
    if (limit > 0 && out.length > limit)
        return { ok: false, error: "There is no room for another profile. Delete one first.", text: String(text || "{}") }

    return { ok: true, error: "", text: out }
}

function profilesLimit(schema) {
    for (var i = 0; i < schema.length; ++i)
        if (schema[i].k === "profilesJson" && schema[i].maxLength !== undefined)
            return schema[i].maxLength

    return 0
}

function deleteProfile(text, name) {
    var profiles = parseProfiles(text)

    if (hasProfile(profiles, name))
        delete profiles[name]

    return JSON.stringify(profiles)
}

// Returns { ok, error, values, problems }.
function profileForApply(text, name, schema, migrations) {
    var profiles = parseProfiles(text)

    if (!hasProfile(profiles, name))
        return { ok: false, error: "No such profile.", values: {}, problems: [] }

    var entry = profileEntry(profiles[name])

    if (entry.version > SCHEMA_VERSION)
        return { ok: false, error: "This profile was saved by a newer DynoShell.", values: {}, problems: [] }

    var migrated = migrate(entry.values, entry.version, migrations)
    var checked = validate(schema, migrated.values)

    // A profile saved before a key was excluded still never applies it.
    PROFILE_EXCLUDED.forEach(function (key) { delete checked.values[key] })

    return { ok: true, error: "", values: checked.values, problems: checked.problems }
}
