"""Copies the shell to windows/build/shell and changes the few places where Windows needs something else. The files of the
shell itself stay as they are. A place that is not found any more stops the build."""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
OUT = HERE / "build" / "shell"

# Pages about Hyprland, or about something Windows has its own settings for.
HIDDEN = ["windows", "windowlook", "windowmotion", "workspaces", "windowrules", "vpn", "network", "display", "keyboard", "pointer", "hyprland"]

CHANGES = {
    # A window is moved by Windows, not with Hyprland's Lua.
    "components/services/WindowManager.qml": [
        ("        const lua = WindowActions.lua(address, what)\n", "        Native.windowAction(String(address), String(what))\n        again.restart()\n        return true\n        const lua = \"\"\n"),
    ],
    # The second lock screen, behind the one of Windows (dynowin/lock.py).
    "components/services/LockScreenManager.qml": [
        ('avatarFound && avatarPath !== "" ? "file://" + avatarPath : ""', "SecondLock.avatar"),
        ("        if (root.phase !== \"unlocked\" || root.preparing || root.capturing)\n", "        SecondLock.askedFor()\n\n        if (root.phase !== \"unlocked\" || root.preparing || root.capturing)\n"),
    ],
    "components/lock/LockPasswordField.qml": [
        ("hasText: input.length > 0\n", "hasText: input.length > 0 || !SecondLock.passcodeSet\n"),
        ("if (!root.acceptsInput || input.length === 0)", "if (!root.acceptsInput || !root.hasText)"),
    ],
    "components/lock/LockScreenContent.qml": [
        ("            font.pixelSize: 12\n        }\n    }\n", """            font.pixelSize: 12
        }

        Text {
            textFormat: Text.PlainText
            anchors.horizontalCenter: parent.horizontalCenter

            visible: SecondLock.passcodeSet
            text: "Forgot passcode?"
            color: Qt.rgba(1, 1, 1, forgotArea.containsMouse ? 0.95 : 0.6)

            font.family: root.fontFamily
            font.pixelSize: 12

            MouseArea {
                id: forgotArea

                anchors.fill: parent
                anchors.margins: -6
                enabled: root.manager.phase === "locked"
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: SecondLock.forgot()
            }
        }
    }
"""),
    ],
    "components/settings/SettingsTextField.qml": [
        ("    property bool draft: false\n", "    property bool draft: false\n    property bool hidden: false\n"),
        ("            id: input\n", "            id: input\n            echoMode: root.hidden ? TextInput.Password : TextInput.Normal\n"),
    ],
    "components/settings/PageStage.qml": [("Your own screen locker is used", "Only Windows locks")],
    # Updates: the page and its service as they are, with dynowin/updater.py behind them.
    "components/services/UpdateManager.qml": [
        ("readonly property string headline: UpdateModel", 'readonly property string headline: Native.updateProgress !== "" ? Native.updateProgress : UpdateModel'),
    ],
    "components/settings/pages/UpdatesPage.qml": [
        ("    SettingsChoice {\n", "    SettingsChoice {\n        visible: false\n"),
        ('label: "At next login"', 'label: "At next start"'),
        ('label: "Not at next login"', 'label: "Not at next start"'),
        ("A few seconds after you log in, and not on a metered connection. Nothing is installed without you.",
         "And right after DynoShell starts, not on a metered connection. A new version is downloaded and then waits for you."),
        ('"Updates come only from github.com/lacnka/dyno. Your settings are backed up before each one, "\n', '"Updates come only from github.com/lacnka/dyno. DynoShell closes and comes back by itself in about half a minute, with your settings. "\n'),
        ('"and if the new version does not start within 30 seconds the one before comes back by itself. "\n', '"If the new version does not start, the one before comes back."\n'),
        ('            + "In a terminal: dynoshell-update, dynoshell-update --status, dynoshell-update --rollback."\n', ""),
    ],
    "components/data/UpdateModel.js": [("installs when you next log in.", "installs when DynoShell starts next.")],
    "components/data/Recording.js": [(r"if (/\.mkv$/.test(line))", r"if (/\.(mkv|mp4)$/.test(line))")],
    "components/settings/SettingsMovedLink.qml": [("    id: root\n", "    id: root\n    opacity: HIDDEN.indexOf(root.page) >= 0 ? 0 : 1\n    enabled: opacity > 0\n".replace("HIDDEN", json.dumps(HIDDEN)))],
    "components/settings/pages/AccessibilityPage.qml": [
        ("    readonly property bool hasOptions: ", "    readonly property bool hasOptions: false && "),
        ("Uses hyprsunset.", ""),
    ],
    "components/popup/SystemDashboardPopup.qml": [('" · Linux "', '" · "')],
    "components/settings/pages/AboutPage.qml": [("A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system.",
                                                "DynoShell for Windows: the original interface, on a layer that talks to Windows instead of Hyprland.")],
    "components/data/ConfigSchema.js": [('{ k: "sidePillsTuckAway", t: "bool", d: false }', '{ k: "sidePillsTuckAway", t: "bool", d: true }')],
    "shell.qml": [
        ("property bool sidePillsTuckAway: false", "property bool sidePillsTuckAway: true"),
        ("    // Unlocking is the usual way back from sleep: catch up on alarms.\n", """    // Win+L, sleep, a closed lid: up while Windows is locked, so it is there when you are back.
    Connections {
        target: SecondLock
        function onSessionLockedChanged() {
            if (SecondLock.sessionLocked && lockScreenManager.enabled)
                lockScreenManager.startLock(true)
        }
    }

    // Unlocking is the usual way back from sleep: catch up on alarms.
"""),
        # The Island floats over a maximised app: no strip of the screen is kept free for it.
        ("        exclusiveZone: appSettings.idleReservedTopHeight\n", "        exclusiveZone: 0\n"),
        ("onMinimiseRequested: windowBackend.run(settingsPlace.address, \"minimise\")", "onMinimiseRequested: settingsFrame.showMinimized()"),
        ("onMaximiseRequested: windowBackend.run(settingsPlace.address, \"maximise\")", "onMaximiseRequested: settingsFrame.toggleMaximised()"),
    ],
}


def catalog(text):
    """The Settings window without the hidden pages, also in its search."""
    return text + "\n" + """
var HIDDEN = %s
function shown(id) { return HIDDEN.indexOf(id) < 0 }
PAGES = PAGES.filter(function (p) { return shown(p.id) })
GROUPS = GROUPS.filter(function (g) { return PAGES.some(function (p) { return p.group === g.id }) })
var NO_OPTIONS = ["Screen zoom", "Shortcut zoom level", "Keep the cursor centred", "Cursor size", "Hide the cursor while typing", "Hide when not moved",
    "Find my cursor now", "Colour filter", "Repeat rate", "Repeat delay", "Balance", "Only the wallpaper shows through", "Lock shortcut", "Update channel"]
ENTRIES.push({ page: "lockscreen", title: "Passcode", keywords: "passcode password pin second lock code change remove" })
PAGES.forEach(function (p) { if (p.id === "lockscreen") p.subtitle = "A second lock screen after the one of Windows, with a passcode of its own." })
ENTRIES = ENTRIES.filter(function (e) { return shown(e.page) && NO_OPTIONS.indexOf(e.title) < 0 })
""" % json.dumps(HIDDEN)


NEWS = [
    ("lock", "Only ever one", "Started twice, DynoShell had two lock screens that took the keyboard from each other. That cannot happen any more."),
    ("controlcentre", "Your own Control Centre", "Choose what it shows, in which order, and its buttons, with four new ones. Settings > Control Centre."),
    ("reset", "It updates itself", "A new version is fetched for you and waits. One click installs it, one goes back. Settings > Updates."),
    ("island", "Only the Island at rest", "The pills beside it come when you point at it and go a moment after you leave. Settings > Island & Popups."),
    ("lock", "A second lock screen", "After the one of Windows, with a passcode of its own. Settings > Lock Screen."),
    ("layers", "It goes on after unlocking", "The Island stood still after Windows was locked and opened again."),
]


def news(text):
    """Settings > About: the number of the Windows version and what is new in it."""
    start, end = text.index('var WHATS_NEW_VERSION = '), text.index("// Whether the page may open a link")
    items = [{"icon": icon, "title": title, "text": line} for icon, title, line in NEWS]
    version = (HERE / "VERSION").read_text(encoding="utf-8").strip()
    return text[:start] + f"var WHATS_NEW_VERSION = {json.dumps(version)}\n\nvar WHATS_NEW = {json.dumps(items, indent=4)}\n\n" + text[end:]


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    for name in ("shell.qml", "IslandSettings.qml", "VERSION", "LICENSE", "NOTICE"):
        shutil.copy2(PROJECT / name, OUT / name)
    for name in ("components", "assets"):
        shutil.copytree(PROJECT / name, OUT / name)
    shutil.copytree(HERE / "overrides", OUT, dirs_exist_ok=True)
    for name, changes in CHANGES.items():
        path = OUT / name
        text = path.read_text(encoding="utf-8")
        for old, new in changes:
            if text.count(old) != 1:
                raise SystemExit(f"{name}: expected once, found {text.count(old)} times: {old!r}")
            text = text.replace(old, new)
        path.write_text(text, encoding="utf-8", newline="\n")
    # The Windows version has numbers and news of its own.
    shutil.copy2(HERE / "VERSION", OUT / "VERSION")
    path = OUT / "components/settings/AboutInfo.js"
    path.write_text(news(path.read_text(encoding="utf-8")), encoding="utf-8", newline="\n")
    path = OUT / "components/settings/SettingsCatalog.js"
    path.write_text(catalog(path.read_text(encoding="utf-8")), encoding="utf-8", newline="\n")
    # Windows draws with Direct3D: the shaders again, with that in them too.
    qsb = shutil.which("pyside6-qsb", path=os.pathsep.join([str(Path(sys.executable).parent), str(Path(sys.executable).parent / "Scripts"), os.environ["PATH"]]))
    if qsb is None:
        raise SystemExit("pyside6-qsb is missing: pip install -r windows/requirements.txt")
    for shader in sorted((OUT / "assets/ui-shaders").glob("*.frag")):
        subprocess.run([qsb, "--glsl", "100 es,300 es,120,150", "--hlsl", "50", "-o", str(shader) + ".qsb", str(shader)], check=True)
    print("staged", OUT)


if __name__ == "__main__":
    main()
