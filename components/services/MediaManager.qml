
import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root

    width: 0
    height: 0
    visible: false

    // Only update playback position while
    // Control Centre is open.
    property bool monitoring: false

    readonly property var players: Mpris.players.values

    readonly property var playing: (root.players || []).filter(player => player.isPlaying && player.canControl)

    // The player that plays; with several of them the one that was first. It
    // stays after Pause, so that another player does not take the card (R75).
    property var lastPlaying: null

    onPlayingChanged: {
        if (root.playing.length > 0 && root.playing.indexOf(root.lastPlaying) < 0)
            root.lastPlaying = root.playing[0]
    }

    readonly property var activePlayer: {
        const list = root.players

        if (!list || list.length === 0)
            return null

        return list.find(player => player === root.lastPlaying)
            ?? list.find(player => player.canControl)
            ?? list[0]
    }

    // =================================
    // TRACK INFORMATION
    // =================================

    readonly property bool available: activePlayer !== null

    readonly property string trackTitle: activePlayer ? (activePlayer.trackTitle || "") : ""

    readonly property string trackArtist: activePlayer ? (activePlayer.trackArtist || "") : ""

    readonly property string trackAlbum: activePlayer ? (activePlayer.trackAlbum || "") : ""

    readonly property string trackArtUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""

    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false

    // =================================
    // CAPABILITIES
    // =================================

    readonly property bool canGoPrevious: activePlayer ? activePlayer.canGoPrevious : false

    readonly property bool canGoNext: activePlayer ? activePlayer.canGoNext : false

    readonly property bool canTogglePlaying: activePlayer ? activePlayer.canTogglePlaying : false

    // =================================
    // PLAYBACK POSITION
    // =================================

    readonly property real position: activePlayer ? activePlayer.position : 0

    readonly property real length: activePlayer ? activePlayer.length : 0

    // =================================
    // PLAYBACK ACTIONS
    // =================================

    function previous() {
        if (!activePlayer || !activePlayer.canGoPrevious)
            return false

        activePlayer.previous()
        return true
    }

    function togglePlayback() {
        if (!activePlayer || !activePlayer.canTogglePlaying)
            return false

        activePlayer.togglePlaying()
        return true
    }

    function next() {
        if (!activePlayer || !activePlayer.canGoNext)
            return false

        activePlayer.next()
        return true
    }

    // =================================
    // POSITION UPDATES
    // =================================

    Timer {
        interval: 1000
        repeat: true

        running:
            root.monitoring
            && root.activePlayer !== null
            && root.activePlayer.isPlaying
            && root.activePlayer.positionSupported

        onTriggered: {
            if (root.activePlayer)
                root.activePlayer.positionChanged()
        }
    }
}
