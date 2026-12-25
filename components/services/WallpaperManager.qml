import QtQuick
import Quickshell
import Quickshell.Io
import "../data/Wallpaper.js" as Wallpaper

// The wallpaper DynoShell draws (Settings > Wallpaper): the picture of each
// screen, the folder of pictures, the slideshow, and other wallpaper
// programs that would draw at the same time.
//
// Light by design: nothing runs while the wallpaper is off. The folder is
// listed once (`find`) when the Settings page opens or the slideshow starts;
// the slideshow is one timer; the other programs are looked for once
// (`pgrep`) when the page opens or the wallpaper is turned on.
QtObject {
    id: root

    // Bound to preferences in shell.qml.
    property bool turnedOn: false
    property string path: ""
    property string folder: ""
    property int slideshowMinutes: 0
    property bool shuffle: false
    property bool pauseOnBattery: false
    property bool runningOnBattery: false
    property string perScreenText: "{}"

    // True while Settings > Wallpaper is open.
    property bool browsing: false

    property string home: Quickshell.env("HOME") || ""

    readonly property string folderPath: Wallpaper.expandHome(root.folder, root.home)
    readonly property var perScreen: Wallpaper.parsePerScreen(root.perScreenText)
    readonly property bool slideshowOn: root.turnedOn && root.slideshowMinutes > 0 && root.folderPath !== ""

    // The folder's pictures, and whether it was read.
    property var images: []
    property bool listed: false
    property string listProblem: ""

    // The slideshow's picture (not stored: it changes too often) and since when.
    property string slideshowPath: ""
    property real changedAt: 0
    property bool started: false

    // The time source; tests replace it.
    property var clock: function () { return Date.now() }

    readonly property real turnMs: Math.max(1, root.slideshowMinutes) * 60000

    function start() {
        const now = root.clock()
        const zone = new Date(now).getTimezoneOffset()
        const turn = Wallpaper.turnAt(now, root.slideshowMinutes, zone)
        root.started = true
        root.slideshowPath = Wallpaper.startPath(root.images, turn, root.shuffle)
        root.changedAt = turn * root.turnMs + zone * 60000
    }

    // Other wallpaper programs that are running: ["swww-daemon", ...].
    property var others: []

    // The screens' names, for "Set the picture for".
    readonly property var screenNames: Quickshell.screens.map(screen => screen.name)

    function pathFor(screenName) {
        return Wallpaper.expandHome(Wallpaper.pathFor(screenName, root.perScreen, root.slideshowOn ? root.slideshowPath : "", root.path), root.home)
    }

    function list() {
        const command = Wallpaper.listCommand(root.folderPath)
        if (command.length === 0) {
            root.images = []
            root.listed = root.folder !== ""
            root.listProblem = root.folder !== "" ? "Use a full folder path, for example ~/Pictures/Wallpapers." : ""
            return
        }
        if (lister.running) {
            root.listAgain = true
            return
        }
        root.listingFolder = root.folderPath
        lister.command = command
        lister.running = true
    }

    property string listingFolder: ""

    // A wallpaper folder found by itself (the user's Pictures folder from
    // user-dirs.dirs, then ~/Pictures/Wallpapers and the like), only asked
    // for while no folder is set. "" until found.
    property string guessedFolder: ""
    property bool guessed: false

    function guessFolder() {
        if (userDirs.running || guesser.running || root.home === "")
            return
        userDirs.running = true
    }

    property bool listAgain: false

    function lookForOthers() {
        if (!finder.running)
            finder.running = true
    }

    function stopOther(name) {
        const command = Wallpaper.stopCommand(name)
        if (command.length === 0 || stopper.running)
            return false
        stopper.command = command
        stopper.running = true
        return true
    }

    function nextPicture() {
        if (root.images.length === 0)
            return
        root.changedAt = root.clock()
        const current = root.slideshowPath || root.path
        root.slideshowPath = root.shuffle
            ? Wallpaper.shufflePath(root.images, current, Math.random())
            : Wallpaper.nextPath(root.images, current)
    }

    onBrowsingChanged: if (root.browsing) { root.list(); root.lookForOthers(); if (root.folder === "" && !root.guessed) root.guessFolder() }
    onFolderPathChanged: if (root.browsing || root.slideshowOn) root.list()
    onSlideshowOnChanged: {
        root.started = false
        if (!root.slideshowOn)
            return
        if (root.listed && root.images.length > 0)
            root.start()
        else
            root.list()
    }
    onTurnedOnChanged: if (root.turnedOn) root.lookForOthers()

    readonly property var lister: Command {
        stdout: StdioCollector { id: listOutput }
        stderr: StdioCollector { id: listErrors }

        onExited: (exitCode, exitStatus) => {
            root.images = Wallpaper.parseList(String(listOutput.text || ""), root.listingFolder)
            root.listed = true
            root.listProblem = exitCode !== 0 && root.images.length === 0
                ? "The folder could not be read" + (String(listErrors.text || "").trim() !== "" ? ": " + String(listErrors.text).trim().split("\n")[0] : ".")
                : root.images.length === 0 ? "No pictures (JPEG, PNG, WebP, BMP, GIF) in this folder or the folders inside it." : ""
            if (root.slideshowOn && root.images.length > 0
                    && (!root.started || root.slideshowPath !== "" && root.images.indexOf(root.slideshowPath) < 0))
                root.start()
            if (root.listAgain) {
                root.listAgain = false
                Qt.callLater(root.list)
            }
        }
    }

    // ~/.config/user-dirs.dirs names the Pictures folder in the user's language.
    readonly property var userDirs: Command {
        command: ["cat", "--", (root.home || "/nonexistent") + "/.config/user-dirs.dirs"]
        stdout: StdioCollector { id: userDirsOutput }
        onExited: (exitCode, exitStatus) => {
            const pictures = exitCode === 0 ? Wallpaper.picturesDir(String(userDirsOutput.text || ""), root.home) : ""
            root.guesses = Wallpaper.folderGuesses(root.home, pictures)
            const command = Wallpaper.guessCommand(root.guesses)
            if (command.length === 0) {
                root.guessed = true
                return
            }
            guesser.command = command
            guesser.running = true
        }
    }

    property var guesses: []

    // Missing guesses make find print an error and exit 1; what it printed
    // is still right.
    readonly property var guesser: Command {
        stdout: StdioCollector { id: guesserOutput }
        onExited: (exitCode, exitStatus) => {
            root.guessedFolder = Wallpaper.chooseFolder(String(guesserOutput.text || ""), root.guesses)
            root.guessed = true
        }
    }

    readonly property var finder: Command {
        command: Wallpaper.RUNNING_COMMAND
        stdout: StdioCollector { id: finderOutput }
        onExited: (exitCode, exitStatus) => root.others = Wallpaper.parseRunning(String(finderOutput.text || ""))
    }

    readonly property var stopper: Command {
        onExited: (exitCode, exitStatus) => root.lookForOthers()
    }

    // Runs only while the slideshow is on (and, if asked, not on battery). The
    // time asleep does not count for a timer, so for long turns it looks at the
    // clock every five minutes.
    readonly property var slideshow: Timer {
        interval: Math.min(root.turnMs, 300000)
        repeat: true
        running: Wallpaper.slideshowRuns(root.slideshowOn, root.images.length, root.pauseOnBattery, root.runningOnBattery)
        onTriggered: root.tick()
    }

    function tick() {
        if (root.turnMs <= 300000)
            root.nextPicture()
        else if (root.clock() - root.changedAt >= root.turnMs)
            root.start()
    }
}
