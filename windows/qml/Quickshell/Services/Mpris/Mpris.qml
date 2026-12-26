pragma Singleton
import QtQuick
QtObject {
    id: root
    readonly property QtObject players: QtObject { property var values: root.media.title !== undefined ? [root.player] : [] }
    readonly property var media: Native.media

    readonly property QtObject player: QtObject {
        id: player
        readonly property string identity: root.media.app || ""
        readonly property string desktopEntry: root.media.app || ""
        readonly property string trackTitle: root.media.title || ""
        readonly property string trackArtist: root.media.artist || ""
        readonly property string trackAlbum: root.media.album || ""
        readonly property string trackArtUrl: root.media.art || ""
        readonly property bool isPlaying: root.media.playing === true
        readonly property bool canControl: true
        readonly property bool canGoNext: root.media.canNext === true
        readonly property bool canGoPrevious: root.media.canPrevious === true
        readonly property bool canTogglePlaying: root.media.canToggle === true
        readonly property bool positionSupported: (root.media.length || 0) > 0
        readonly property bool lengthSupported: positionSupported
        readonly property real length: root.media.length || 0
        property real position: 0
        // MediaManager calls positionChanged() once a second to have it read again.
        function where() { return Math.min(length || 1e9, (root.media.position || 0) + (isPlaying ? (Date.now() - (root.media.at || Date.now())) / 1000 : 0)) }
        readonly property Timer tick: Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: player.isPlaying && player.positionSupported; onTriggered: player.position = player.where() }
        readonly property Connections follow: Connections { target: Native; function onMediaChanged() { player.position = player.where() } }
        function next() { Native.mediaKey("next") }
        function previous() { Native.mediaKey("previous") }
        function togglePlaying() { Native.mediaKey("toggle") }
    }
}
