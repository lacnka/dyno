.pragma library

// Settings > About > DynoShell: who makes DynoShell, the project's badges and
// what is new in this version. Pure data and pure functions, unit-tested.
// Only public project facts live here: the GitHub name and project links.

var DEVELOPER = {
    name: "falaaaaaaafel",
    role: "Developer",
    url: "https://github.com/falaaaaaaafel"
}

var PROJECT = {
    url: "https://github.com/falaaaaaaafel/dynoshell",
    releasesUrl: "https://github.com/falaaaaaaafel/dynoshell/releases",
    checksUrl: "https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml",
    license: "GPL-3.0-or-later",
    licenseUrl: "https://github.com/falaaaaaaafel/dynoshell/blob/main/LICENSE"
}

// The README's badges, drawn by the page itself (no picture is fetched).
// tone names a colour the page draws; url, when set, opens on click.
function badges(version) {
    var v = String(version === undefined || version === null ? "" : version).trim()

    return [
        { id: "ci", label: "CI", value: "GitHub Actions", tone: "green", url: PROJECT.checksUrl },
        { id: "license", label: "License", value: "GPL v3+", tone: "blue", url: PROJECT.licenseUrl },
        { id: "version", label: "Version", value: v !== "" ? v : "unknown", tone: "green", url: PROJECT.releasesUrl },
        { id: "status", label: "Status", value: "stable", tone: "green", url: "" },
        { id: "hyprland", label: "Hyprland", value: "0.55+ (Lua config)", tone: "cyan", url: "" },
        { id: "quickshell", label: "Quickshell", value: "0.3.x", tone: "purple", url: "" },
        { id: "qt", label: "Qt", value: "6.12", tone: "green", url: "" }
    ]
}

// Shown under "What's new" for this version: short, plain lines.
var WHATS_NEW_VERSION = "1.5.0"

var WHATS_NEW = [
    { icon: "weather", title: "A new Weather popup", text: "The sky in the colour of the weather, the next 12 hours as a ribbon, and the days as bars. Click an hour to see it at the top." },
    { icon: "appearance", title: "Liquid glass", text: "The Island, popups and menus as panes of glass: Settings > Appearance > Glass. Off until you turn it on, with eight ready-made kinds." },
    { icon: "windows", title: "Faded colours", text: "Windows you are not using can lose some of their colour. Settings > Window Look > Gaps & corners." },
    { icon: "keyboard", title: "Settings by keyboard alone", text: "Tab goes to every control, Space presses, and the arrows move a slider or open the next page. A ring shows where you are." },
    { icon: "about", title: "Many bugs fixed", text: "Alarms, displays, sound, Wi-Fi, notifications, title bars and more. The whole list is in CHANGELOG.md." },
    { icon: "system", title: "Your settings are safer", text: "A damaged settings file is left alone, with a copy beside it. Before, the defaults were saved over it." },
    { icon: "backup", title: "Safer updates", text: "The updater makes sure that DynoShell is running at the end, and starts it itself if need be." },
    { icon: "notifications", title: "Bug reports in one command", text: "scripts/bug-report.sh writes one text file to send along. It hides names, networks and addresses, and sends nothing." }
]

// Whether the page may open a link: only https links to the project's own
// GitHub pages, with nothing a shell or a browser could read as more.
function isOpenable(url) {
    if (typeof url !== "string" || url.length === 0 || url.length > 200)
        return false

    if (!/^[A-Za-z0-9:\/._\-]+$/.test(url))
        return false

    if (url.indexOf("..") !== -1)
        return false

    return url === DEVELOPER.url
        || url.indexOf(DEVELOPER.url + "/") === 0
}
