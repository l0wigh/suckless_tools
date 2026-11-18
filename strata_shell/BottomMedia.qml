import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris

// Now playing in the bottom bar: icon, "title - artist" and a progress
// underline. Owns the MPRIS state (player choice, pinned player, position)
// and the now-playing popup, which opens above the bar.
// Left click: play/pause · right click: popup · wheel: previous/next ·
// middle click: hide until the track changes.
Item {
    id: root

    // player pinned from the popup; null means the automatic choice
    property var manual: null

    // the pinned player, else the one playing, else the first one
    readonly property var player: {
        const ps = Mpris.players.values
        if (manual && ps.indexOf(manual) >= 0)
            return manual
        for (let i = 0; i < ps.length; i++)
            if (ps[i].playbackState === MprisPlaybackState.Playing)
                return ps[i]
        return ps.length > 0 ? ps[0] : null
    }
    readonly property bool playing: player !== null
        && player.playbackState === MprisPlaybackState.Playing

    // middle click; cleared when the track or the player changes
    property bool dismissed: false
    onPlayerChanged: dismissed = false

    visible: player !== null && !dismissed
        && player.playbackState !== MprisPlaybackState.Stopped

    readonly property bool hovered: mouse.containsMouse

    readonly property string artistText: {
        const a = player?.trackArtists
        if (!a) return ""
        return Array.isArray(a) ? a.join(", ") : String(a)
    }
    readonly property string trackText: {
        const t = (player?.trackTitle ?? "").trim()
        return artistText !== "" ? t + " - " + artistText : t
    }

    // MPRIS doesn't push position updates: tick while playing
    property real pos: 0
    readonly property real len: player?.length ?? 0
    readonly property bool timed: len > 0 && isFinite(len)

    function fmt(s) {
        s = Math.max(0, Math.round(s))
        const m = Math.floor(s / 60), r = s % 60
        return (m >= 60 ? Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0")
                        : m) + ":" + String(r).padStart(2, "0")
    }

    Timer {
        running: root.visible && root.playing
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pos = root.player?.position ?? 0
    }

    Connections {
        target: root.player
        function onTrackTitleChanged() {
            root.pos = root.player?.position ?? 0
            root.dismissed = false
        }
        function onPositionChanged() { root.pos = root.player?.position ?? 0 }
    }

    // scriptable like the commands menu: qs ipc call media toggle
    IpcHandler {
        target: "media"
        function toggle(): void { popup.toggle() }
    }

    width: content.width + 12
    height: Config.bottomBarHeight

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: mouse.containsMouse ? Qt.alpha(Theme.fg, 0.14) : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            // pause while playing, play while paused (as MediaPopup)
            text: root.playing ? String.fromCodePoint(0xF03E4) : String.fromCodePoint(0xF040A)
            color: Theme.magenta
            font.family: Theme.iconFontFamily
            font.pixelSize: Math.round(14 * Theme.barScale)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 360)
            text: root.trackText
            color: Qt.alpha(Theme.fg, 0.9)
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(12 * Theme.barScale)
            elide: Text.ElideRight
        }
    }

    // progress underline, as in BarModule
    Rectangle {
        visible: root.timed
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 6
        height: 2
        radius: 1
        width: (root.width - 12) * (root.timed ? Math.min(root.pos / root.len, 1) : 0)
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: 300 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) {
                popup.toggle()
            } else if (m.button === Qt.MiddleButton) {
                root.dismissed = true
                popup.close()
            } else if (root.player && root.player.canTogglePlaying) {
                root.player.togglePlaying()
            }
        }
        onWheel: w => {
            const p = root.player
            if (!p)
                return
            if (w.angleDelta.y > 0 && p.canGoPrevious)
                p.previous()
            else if (w.angleDelta.y < 0 && p.canGoNext)
                p.next()
        }
    }

    // opens above the bar; this item is its anchor
    MediaPopup {
        id: popup
        anchorItem: root
        media: root
        edge: "bottom"
    }
}
