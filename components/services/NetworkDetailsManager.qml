import QtQuick
import Quickshell.Io
import "../data/NetworkSettings.js" as NetworkSettings

// Network details that Quickshell cannot show or change by itself: IP address,
// router, DNS, hardware address, saved password, private Wi-Fi address, low
// data mode, VPN, hidden networks and the hotspot (Settings > Wi-Fi, Network,
// VPN).
//
//   * Everything goes through `nmcli`, one command at a time, each with a
//     time limit. The command lists are built only by NetworkSettings.js,
//     from values that passed its checks; saved connections are identified by
//     their UUID, never by name.
//   * A password is never part of a command line. It is sent on standard
//     input to a small script that hands it to nmcli in a private temporary
//     file, which is removed afterwards.
//   * After a change to the IP address, DNS, MTU or hardware address of the
//     connection that is in use, the manager checks that the internet still
//     works and puts the old settings back if it stopped working (only when
//     NetworkManager can tell). "Back to automatic" needs no such check.
//   * Nothing is polled: it reads when asked and after each change.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // True once the shell is ready to run commands.
    property bool ready: false

    // A command that has not answered by then is given up (seconds in the text).
    property int commandTimeoutMs: 15000
    // Starting a connection takes longer. nmcli itself gives up after
    // NetworkSettings.UP_WAIT_SECONDS (40 s), so it always answers before this.
    property int activateTimeoutMs: 50000
    // How long to wait after a change before checking the internet.
    property int checkDelayMs: 4000

    // False when `nmcli` could not be started.
    property bool available: true

    property string status: ""
    property bool statusIsError: false

    // Saved connections ([{ name, uuid, type, kind, device }]) and the UUIDs in use.
    property var connections: []
    property var activeIds: []

    readonly property var vpns: NetworkSettings.vpnList(root.connections, root.activeIds)

    // The connection shown in a details panel. `loading` is true while it is read.
    property var details: ({ uuid: "", loading: false })

    // A password that was asked for ("Show password"), and whose it is.
    property string passwordUuid: ""
    property string savedPassword: ""

    // True while a change that can cut the connection is being checked.
    property bool applying: false

    // A change asked for while another was still being applied
    // ({ uuid, changes, guard }); it is applied right after, not dropped.
    property var pendingChange: null

    readonly property bool busy: root.job !== null || root.jobs.length > 0

    readonly property string hotspotUuid: {
        const list = root.connections.filter(c => c.name === NetworkSettings.HOTSPOT_NAME && c.kind === "wifi")
        return list.length > 0 ? list[0].uuid : ""
    }
    readonly property bool hotspotActive: root.hotspotUuid !== "" && root.activeIds.indexOf(root.hotspotUuid) >= 0

    // =================================
    // ONE COMMAND AT A TIME
    // =================================

    property var jobs: []
    property var job: null

    // Starts `argv` when it is its turn. `done` gets { ok, code, out, err, missing }.
    // `stdin` (text or null) is written to the program's standard input.
    function run(argv, stdin, done, timeoutMs) {
        if (!Array.isArray(argv))
            return false

        root.jobs = root.jobs.concat([{
            argv: argv,
            stdin: stdin === undefined ? null : stdin,
            done: done,
            timeout: timeoutMs || root.commandTimeoutMs
        }])

        pumpTimer.restart()
        return true
    }

    Timer {
        id: pumpTimer

        interval: 0
        repeat: false

        onTriggered: root.pump()
    }

    function pump() {
        // A program that was given up on may still be stopping: wait for it.
        if (root.job !== null || root.jobs.length === 0 || runner.running)
            return

        const next = root.jobs[0]

        root.jobs = root.jobs.slice(1)
        root.job = next

        runner.stdinEnabled = next.stdin !== null
        runner.command = next.argv
        runner.running = true

        if (next.stdin !== null)
            runner.write(next.stdin)

        watchdog.interval = next.timeout
        watchdog.restart()
    }

    function finishJob(result) {
        watchdog.stop()

        const finished = root.job

        root.job = null

        if (finished !== null && finished.done)
            finished.done(result)

        pumpTimer.restart()
    }

    Command {
        id: runner

        // English messages, and names with accents as they are (R75). An own
        // LANGUAGE would translate even in this locale.
        environment: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" })

        stdout: StdioCollector {
            id: runnerOutput
        }

        stderr: StdioCollector {
            id: runnerError
        }

        onExited: (exitCode, exitStatus) => {
            if (root.job === null)
                return

            root.available = !runner.missing

            root.finishJob({
                ok: exitCode === 0,
                code: runner.missing ? -1 : exitCode,
                out: runner.missing ? "" : String(runnerOutput.text),
                err: runner.missing ? "" : String(runnerError.text),
                missing: runner.missing
            })
        }

        // One that was given up on has ended: the next may start.
        onRunningChanged: {
            if (!runner.running)
                pumpTimer.restart()
        }
    }

    Timer {
        id: watchdog

        repeat: false

        onTriggered: {
            if (root.job === null)
                return

            // Give up first, then stop the program (its exit is then ignored).
            root.finishJob({ ok: false, code: -2, out: "", err: "", missing: false, timedOut: true })
            runner.running = false
        }
    }

    // =================================
    // WORDS
    // =================================

    function report(text, isError) {
        root.status = text
        root.statusIsError = isError
    }

    function reportFailure(result, fallback) {
        if (result.missing) {
            root.report("NetworkManager's nmcli program was not found. Install NetworkManager to use this page.", true)
            return
        }

        if (result.timedOut) {
            root.report("NetworkManager did not answer in time. Try again in a moment.", true)
            return
        }

        root.report(NetworkSettings.failureText(result.err, fallback), true)
    }

    // =================================
    // SAVED CONNECTIONS
    // =================================

    function refresh(then) {
        root.run(NetworkSettings.listCommand(), null, listed => {
            if (!listed.ok) {
                root.reportFailure(listed, "Could not read the saved connections.")

                if (then)
                    then(false)

                return
            }

            root.connections = NetworkSettings.parseConnections(listed.out)

            root.run(NetworkSettings.activeCommand(), null, active => {
                if (active.ok)
                    root.activeIds = NetworkSettings.activeUuids(active.out)

                if (then)
                    then(true)
            })
        })
    }

    onReadyChanged: {
        if (root.ready)
            root.refresh()
    }

    // The UUID of a saved connection, or "".
    function uuidFor(kind, name, device) {
        const found = NetworkSettings.findProfile(root.connections, kind, name, device || "")

        return found ? found.uuid : ""
    }

    function connectionFor(uuid) {
        return root.connections.find(c => c.uuid === uuid) || null
    }

    // =================================
    // DETAILS
    // =================================

    property int detailsToken: 0

    // Reads one saved connection: its settings, and what the adapter is using
    // while it is connected.
    function openDetails(uuid) {
        const token = ++root.detailsToken
        const known = root.connectionFor(uuid)

        // A password that is on show stays while its own connection is read again.
        if (root.passwordUuid !== uuid)
            root.hidePassword()

        if (root.pendingChange !== null && root.pendingChange.uuid !== uuid)
            root.pendingChange = null

        if (known === null || NetworkSettings.showCommand(uuid) === null) {
            root.details = { uuid: "", loading: false, found: false }
            return
        }

        // Read again, the panel keeps what it shows until the answer is there: it
        // folded up and opened again, and the page jumped (R75).
        const same = root.details.uuid === uuid

        root.details = {
            uuid: uuid, name: known.name, kind: known.kind, device: known.device,
            loading: true, found: true,
            profile: same ? root.details.profile || null : null,
            live: same ? root.details.live || null : null,
            accessPoint: same ? root.details.accessPoint || null : null
        }

        const data = { profile: null, live: null, accessPoint: null }

        function finish() {
            if (token !== root.detailsToken)
                return

            root.details = {
                uuid: uuid, name: known.name, kind: known.kind, device: known.device,
                loading: false, found: data.profile !== null,
                profile: data.profile, live: data.live, accessPoint: data.accessPoint
            }

            root.runPending()
        }

        root.run(NetworkSettings.showCommand(uuid), null, shown => {
            if (token !== root.detailsToken)
                return

            if (!shown.ok) {
                root.reportFailure(shown, "Could not read this connection.")
                finish()
                return
            }

            data.profile = NetworkSettings.parseProfile(shown.out)

            const live = known.kind === "wifi" || known.kind === "ethernet"
            const deviceCommand = live ? NetworkSettings.deviceShowCommand(known.device) : null

            if (deviceCommand === null) {
                finish()
                return
            }

            root.run(deviceCommand, null, device => {
                if (token !== root.detailsToken)
                    return

                if (device.ok)
                    data.live = NetworkSettings.parseDevice(device.out)

                const apCommand = known.kind === "wifi" ? NetworkSettings.wifiListCommand(known.device) : null

                if (apCommand === null) {
                    finish()
                    return
                }

                root.run(apCommand, null, list => {
                    if (token !== root.detailsToken)
                        return

                    if (list.ok)
                        data.accessPoint = NetworkSettings.parseActiveAccessPoint(list.out)

                    finish()
                })
            })
        })
    }

    function closeDetails() {
        root.detailsToken++
        root.pendingChange = null
        root.hidePassword()
        root.details = { uuid: "", loading: false }
    }

    // Reads the open connection again (after a change, or when it connected
    // or disconnected). Nothing happens if that panel was closed, or another
    // one opened, in the meantime.
    function reloadDetails() {
        if (root.details.uuid === "")
            return

        const uuid = root.details.uuid
        const token = root.detailsToken

        root.refresh(() => {
            if (token === root.detailsToken && root.details.uuid === uuid)
                root.openDetails(uuid)
        })
    }

    // Applies a change that waited for the one before it.
    function runPending() {
        const next = root.pendingChange

        if (next === null || root.applying || root.details.loading === true)
            return

        root.pendingChange = null

        if (next.uuid === root.details.uuid && root.details.found === true)
            root.applyChanges(next.changes, next.guard)
    }

    // =================================
    // CHANGING A CONNECTION
    // =================================

    // `changes` is what NetworkSettings.modifyCommand accepts. `guard` (default
    // true) turns on the internet check and the automatic undo.
    function applyChanges(changes, guard) {
        const uuid = root.details.uuid

        if (uuid === "")
            return false

        const command = NetworkSettings.modifyCommand(uuid, root.details.kind, changes)

        if (command === null) {
            root.report("Check the values and try again.", true)
            return false
        }

        // Another change is still running (or the panel is being read again
        // after it): this one follows it. Changes that wait are combined.
        if (root.applying || root.details.loading === true) {
            const before = root.pendingChange !== null && root.pendingChange.uuid === uuid ? root.pendingChange : null

            root.pendingChange = {
                uuid: uuid,
                changes: Object.assign({}, before !== null ? before.changes : {}, changes),
                guard: (before !== null && before.guard) || guard !== false
            }

            return true
        }

        const active = root.details.device !== ""
        const reactivate = NetworkSettings.needsReactivate(changes) && active
        const snapshot = root.details.profile
        const kind = root.details.kind

        if (!reactivate) {
            root.applying = true

            root.run(command, null, changed => {
                root.applying = false

                if (changed.ok)
                    root.report("Saved.", false)
                else
                    root.reportFailure(changed, "Could not save the change.")

                root.reloadDetails()
            })

            return true
        }

        root.applying = true

        const watch = guard !== false

        function done() {
            root.applying = false
            root.reloadDetails()
        }

        function afterUp(upResult, before) {
            if (!upResult.ok) {
                // The new settings did not start: put the old ones back.
                root.undo(changes, snapshot, uuid, kind, done, "The new settings could not be started, so the old ones were restored.")
                return
            }

            if (!watch) {
                root.report("Saved and applied.", false)
                done()
                return
            }

            root.after(root.checkDelayMs, () => {
                root.run(NetworkSettings.connectivityCommand(), null, check => {
                    const now = NetworkSettings.connectivityState(check.out)

                    if (NetworkSettings.shouldRevert(before, now)) {
                        root.undo(changes, snapshot, uuid, kind, done, "The internet stopped working with the new settings, so the old ones were restored.")
                        return
                    }

                    root.report(now === "good"
                        ? "Saved and applied. The internet works."
                        : now === "bad"
                            ? "Saved and applied. The internet does not seem to work. If the change caused it, press Back to automatic."
                            : "Saved and applied. The internet could not be checked. If it stopped working, press Back to automatic.", false)
                    done()
                })
            })
        }

        function applyIt(before) {
            root.run(command, null, changed => {
                if (!changed.ok) {
                    root.reportFailure(changed, "Could not save the change.")
                    done()
                    return
                }

                root.run(NetworkSettings.upCommand(uuid), null, up => afterUp(up, before), root.activateTimeoutMs)
            })
        }

        if (!watch) {
            applyIt("unknown")
            return true
        }

        root.run(NetworkSettings.connectivityCommand(), null, first => applyIt(NetworkSettings.connectivityState(first.out)))

        return true
    }

    // Puts the old settings back and starts the connection again.
    function undo(changes, snapshot, uuid, kind, done, message) {
        const back = NetworkSettings.revertChanges(changes, snapshot)
        const command = back === null ? null : NetworkSettings.modifyCommand(uuid, kind, back)

        if (command === null) {
            root.report("The change could not be undone automatically. Press Back to automatic.", true)
            done()
            return
        }

        root.run(command, null, restored => {
            if (!restored.ok) {
                root.report("The change could not be undone automatically. Press Back to automatic.", true)
                done()
                return
            }

            root.run(NetworkSettings.upCommand(uuid), null, up => {
                root.report(up.ok ? message : "The old settings were saved, but the connection could not be started again.", true)
                done()
            }, root.activateTimeoutMs)
        })
    }

    // Everything automatic again: IP address, DNS, search domains and MTU.
    function backToAutomatic() {
        return root.applyChanges({
            ipv4: { method: "auto" },
            dns: { v4: [], v6: [] },
            dnsSearch: [],
            mtu: 0
        }, false)
    }

    // Waits, then runs `then`.
    function after(ms, then) {
        settle.then = then
        settle.interval = Math.max(0, ms)
        settle.restart()
    }

    Timer {
        id: settle

        property var then: null

        repeat: false

        onTriggered: {
            const next = settle.then

            settle.then = null

            if (next)
                next()
        }
    }

    // =================================
    // CONNECT, DISCONNECT, FORGET
    // =================================

    function connectTo(uuid) {
        const command = NetworkSettings.upCommand(uuid)

        if (command === null)
            return false

        return root.run(command, null, result => {
            if (result.ok)
                root.report("Connected.", false)
            else
                root.reportFailure(result, "The connection could not be started.")

            root.refresh()
        }, root.activateTimeoutMs)
    }

    function disconnectFrom(uuid) {
        const command = NetworkSettings.downCommand(uuid)

        if (command === null)
            return false

        return root.run(command, null, result => {
            if (result.ok)
                root.report("Disconnected.", false)
            else
                root.reportFailure(result, "Could not disconnect.")

            root.refresh()
        })
    }

    // Deletes a saved connection (the page asks the person first).
    function forget(uuid) {
        const command = NetworkSettings.deleteCommand(uuid)

        if (command === null)
            return false

        if (root.details.uuid === uuid)
            root.closeDetails()

        return root.run(command, null, result => {
            if (result.ok)
                root.report("Removed.", false)
            else
                root.reportFailure(result, "Could not remove it.")

            root.refresh()
        })
    }

    // =================================
    // SAVED PASSWORD
    // =================================

    function showPassword(uuid) {
        const command = NetworkSettings.passwordCommand(uuid)

        if (command === null)
            return false

        return root.run(command, null, result => {
            if (!result.ok) {
                root.reportFailure(result, "Could not read the saved password.")
                return
            }

            const text = String(result.out).replace(/\r?\n$/, "")

            if (text === "") {
                root.report("No password is saved here. The network may be open, or the system keeps the password in a keyring.", true)
                return
            }

            root.passwordUuid = uuid
            root.savedPassword = text
        })
    }

    function hidePassword() {
        root.passwordUuid = ""
        root.savedPassword = ""
    }

    function copyPassword() {
        const line = NetworkSettings.passwordLine(root.savedPassword)

        if (line === null || root.savedPassword === "")
            return false

        return root.run(NetworkSettings.copyCommand(), line, result => {
            if (result.ok)
                root.report("Password copied.", false)
            else if (result.code === 127)
                root.report("Copying needs the wl-clipboard package (wl-copy).", true)
            else
                root.report("The password could not be copied.", true)
        })
    }

    // =================================
    // HIDDEN NETWORKS AND HOTSPOT
    // =================================

    function joinHidden(ssid, secured, password, device) {
        if (root.applying)
            return false

        const problem = NetworkSettings.ssidProblem(ssid)

        if (problem !== "") {
            root.report(problem, true)
            return false
        }

        const passwordProblem = secured ? NetworkSettings.wifiPasswordProblem(password) : ""

        if (passwordProblem !== "") {
            root.report(passwordProblem, true)
            return false
        }

        const add = NetworkSettings.addHiddenCommand(ssid, secured, device || "")

        if (add === null) {
            root.report("Check the network name and try again.", true)
            return false
        }

        root.applying = true

        root.run(add, null, added => {
            const uuid = added.ok ? NetworkSettings.addedUuid(added.out) : ""

            if (uuid === "") {
                if (added.ok)
                    root.report("NetworkManager did not say which connection it made.", true)
                else
                    root.reportFailure(added, "Could not add the network.")

                root.applying = false
                root.runPending()
                root.refresh()
                return
            }

            const up = secured
                ? NetworkSettings.upWithPasswordCommand(uuid)
                : NetworkSettings.upCommand(uuid)

            root.run(up, secured ? NetworkSettings.passwordLine(password) : null, joined => {
                if (joined.ok) {
                    root.report("Connected to " + ssid + ".", false)
                    root.applying = false
                    root.runPending()
                    root.refresh()
                    return
                }

                root.reportFailure(joined, "Could not connect. Check the name and the password.")

                // Do not leave a connection that never worked.
                root.run(NetworkSettings.deleteCommand(uuid), null, () => {
                    root.applying = false
                    root.runPending()
                    root.refresh()
                })
            }, root.activateTimeoutMs)
        })

        return true
    }

    // Shares the connection through a Wi-Fi adapter. NetworkManager makes the password.
    function startHotspot(ssid, device) {
        if (root.applying)
            return false

        const command = NetworkSettings.hotspotCommand(ssid, device)

        if (command === null) {
            const problem = NetworkSettings.ssidProblem(ssid)

            root.report(problem !== "" ? problem : "Choose a Wi-Fi adapter first.", true)
            return false
        }

        root.applying = true

        return root.run(command, null, started => {
            if (started.ok)
                root.report("Hotspot started.", false)
            else
                root.reportFailure(started, "The hotspot could not be started. The adapter may not support it.")

            root.applying = false
            root.runPending()
            root.refresh()
        }, root.activateTimeoutMs)
    }

    function stopHotspot() {
        if (root.hotspotUuid === "")
            return false

        return root.disconnectFrom(root.hotspotUuid)
    }

    // =================================
    // VPN
    // =================================

    function importVpn(kind, path, added) {
        if (root.applying)
            return false

        const command = NetworkSettings.importCommand(kind, path)

        if (command === null) {
            const problem = NetworkSettings.vpnFileProblem(path)

            root.report(problem !== "" ? problem : "Choose WireGuard or OpenVPN.", true)
            return false
        }

        root.applying = true

        return root.run(command, null, imported => {
            if (imported.ok) {
                root.report("VPN added.", false)
                if (added)
                    added()
            } else
                root.reportFailure(imported, "The file could not be imported.")

            root.applying = false
            root.runPending()
            root.refresh()
        }, root.activateTimeoutMs)
    }
}
