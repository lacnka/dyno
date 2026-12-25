import QtQuick
import "../data/ConfigSchema.js" as ConfigSchema
import "../data/ConfigStore.js" as ConfigStore

// Applies the pure ConfigStore logic to the live preferences object (the
// JsonAdapter in shell.qml): validation of what was loaded, reset to
// defaults, export/import and profiles. File access stays in shell.qml.
QtObject {
    id: root

    // The JsonAdapter (or any object with the schema's properties).
    required property var preferences

    property string status: ""
    property bool statusIsError: false

    // Emitted with the text to be written to the export file.
    signal exportReady(string text)

    readonly property var profileNames: ConfigStore.profileNames(root.preferences.profilesJson)

    function report(message, isError) {
        root.status = message
        root.statusIsError = Boolean(isError)
    }

    // While the settings file is protected (saveBlocked), a reset, import or
    // profile change is refused: it could not be saved, and a success message
    // would hide the error that says why (R53).
    function refuseWhileBlocked() {
        if (!root.saveBlocked)
            return false

        root.report("Not done: the settings file is left untouched, so changes cannot be saved. Fix or remove the file first.", true)

        return true
    }

    function currentValues() {
        const values = {}

        for (const entry of ConfigSchema.SCHEMA)
            values[entry.k] = root.preferences[entry.k]

        return values
    }

    // Writes only what changed; every write is picked up by the debounced save.
    function apply(values) {
        const changed = ConfigStore.changedValues(root.currentValues(), values)

        for (const key in changed)
            root.preferences[key] = changed[key]

        return Object.keys(changed).length
    }

    // True when saving would destroy data (a newer or unreadable file).
    // shell.qml does not write the settings file while this is set.
    property bool saveBlocked: false

    // Emitted before a load changes anything that will be written back, so
    // the original file can be copied to settings.json.bak first.
    signal backupRequested()

    // No settings file yet: the defaults about to be written are current.
    function firstRun() {
        root.preferences.schemaVersion = ConfigStore.SCHEMA_VERSION
    }

    // The file could not be read as settings (damaged JSON, permissions).
    function loadFailed(reason) {
        root.saveBlocked = true
        root.backupRequested()

        root.report(
            "The settings file could not be read (" + reason
            + "). It was left untouched and changes are not saved until it is fixed or removed.",
            true
        )
    }

    // The file was read; `text` is what stands in it. Quickshell only warns
    // about text that is no JSON and leaves every setting at its default: saved
    // over the file, that would be the end of the person's settings.
    function fileLoaded(text) {
        const problem = ConfigStore.settingsProblem(text)

        if (problem !== "")
            root.loadFailed(problem)
        else
            root.normalizeLoaded()
    }

    // After the file was loaded: migrate old versions, fix invalid values.
    // schemaVersion is 0 when the file has no such field (a pre-0.3 file).
    function normalizeLoaded() {
        const stored = Number(root.preferences.schemaVersion)

        if (stored > ConfigStore.SCHEMA_VERSION) {
            root.saveBlocked = true
            root.backupRequested()

            root.report(
                "The settings file was written by a newer DynoShell (schema "
                + stored + "). It is left untouched and changes are not saved.",
                true
            )

            return 0
        }

        const version = stored >= 1 ? stored : 1

        const migrated = ConfigStore.migrate(root.currentValues(), version)

        const checked = ConfigStore.validate(ConfigSchema.SCHEMA, migrated.values)

        const pending = Object.keys(ConfigStore.changedValues(root.currentValues(), checked.values)).length

        if (version < ConfigStore.SCHEMA_VERSION || pending > 0)
            root.backupRequested()

        const fixed = root.apply(checked.values)

        if (root.preferences.schemaVersion !== ConfigStore.SCHEMA_VERSION)
            root.preferences.schemaVersion = ConfigStore.SCHEMA_VERSION

        for (const problem of checked.problems)
            console.warn("[Config]", problem)

        if (fixed > 0)
            root.report("Corrected " + fixed + " invalid setting(s) in the settings file.", false)

        return fixed
    }

    function resetToDefaults() {
        if (root.refuseWhileBlocked())
            return

        const values = ConfigStore.defaults(ConfigSchema.SCHEMA)

        // Saved profiles, alarms and typing results are the user's own data; keep them.
        for (const key of ConfigStore.USER_DATA)
            delete values[key]

        const count = root.apply(values)

        root.report("Settings reset to defaults (" + count + " changed).", false)
    }

    // The export holds settings only. Saved profiles stay on this machine, the
    // same as on import, so an export never carries a hidden second data set.
    function exportNow() {
        const values = root.currentValues()
        delete values.profilesJson

        root.exportReady(ConfigStore.exportText(values, ConfigSchema.SCHEMA))
    }

    function importText(text) {
        if (root.refuseWhileBlocked())
            return false

        const result = ConfigStore.importText(text, ConfigSchema.SCHEMA)

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        // An import never replaces the user's saved profiles.
        delete result.values.profilesJson

        const count = root.apply(result.values)

        root.report(
            "Imported " + count + " changed setting(s)"
            + (result.problems.length > 0
                ? "; " + result.problems.length + " that this version does not know or take were left out or corrected."
                : "."),
            false
        )

        return true
    }

    function saveProfile(name) {
        if (root.refuseWhileBlocked())
            return false

        const result = ConfigStore.saveProfile(
            root.preferences.profilesJson,
            name,
            root.currentValues(),
            ConfigSchema.SCHEMA
        )

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        root.preferences.profilesJson = result.text
        root.report("Profile \"" + String(name).trim() + "\" saved.", false)

        return true
    }

    function applyProfile(name) {
        if (root.refuseWhileBlocked())
            return false

        const result = ConfigStore.profileForApply(root.preferences.profilesJson, name, ConfigSchema.SCHEMA)

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        const count = root.apply(result.values)

        root.report("Profile \"" + name + "\" applied (" + count + " changed).", false)

        return true
    }

    function deleteProfile(name) {
        if (root.refuseWhileBlocked())
            return

        root.preferences.profilesJson = ConfigStore.deleteProfile(root.preferences.profilesJson, name)

        root.report("Profile \"" + name + "\" deleted.", false)
    }
}
