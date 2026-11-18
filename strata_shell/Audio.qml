pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// PulseAudio state for the whole shell, read as JSON from pactl (the
// Quickshell Pipewire service needs a PipeWire server; this machine runs
// PulseAudio). One `pactl subscribe` says when something changed and a
// debounced re-read follows, so nothing polls. Writes go to pactl and come
// back through the same events.
Singleton {
    id: root

    // output devices: [{ index, name, description, volume (0-100), muted }]
    property var sinks: []
    // applications, their streams grouped: [{ app, icon, indexes, volume, muted }]
    property var apps: []
    property string defaultSinkName: ""

    readonly property var defaultSink: {
        for (let i = 0; i < sinks.length; i++)
            if (sinks[i].name === defaultSinkName)
                return sinks[i]
        return sinks.length > 0 ? sinks[0] : null
    }
    readonly property int volume: defaultSink ? defaultSink.volume : 0
    readonly property bool muted: defaultSink ? defaultSink.muted : false

    // average of the channel percentages ("59%" per channel)
    function percentOf(channels) {
        let sum = 0, n = 0
        for (const ch in channels) {
            const m = String(channels[ch].value_percent ?? "").match(/(\d+)%/)
            if (m) {
                sum += parseInt(m[1])
                n++
            }
        }
        return n > 0 ? Math.round(sum / n) : 0
    }

    // one entry per application: its streams share a slider and a mute
    function groupApps(inputs) {
        const groups = {}
        const order = []
        for (const s of inputs) {
            const p = s.properties ?? {}
            const media = p["media.name"] ?? ""
            const name = p["application.name"]
                ?? (media !== "" && media !== "(null)" ? media : "Application")
            if (!groups[name]) {
                groups[name] = { app: name, icon: p["application.icon_name"] ?? "",
                                 indexes: [], volumes: [], mutes: [] }
                order.push(name)
            }
            const g = groups[name]
            g.indexes.push(s.index)
            g.volumes.push(percentOf(s.volume))
            g.mutes.push(s.mute === true)
        }
        return order.map(name => {
            const g = groups[name]
            return {
                app: g.app,
                icon: g.icon,
                indexes: g.indexes,
                volume: Math.round(g.volumes.reduce((a, b) => a + b, 0) / g.volumes.length),
                muted: g.mutes.every(m => m)
            }
        })
    }

    function parseState(text) {
        const parts = text.split("@@")
        if (parts.length < 3)
            return
        try {
            const info = JSON.parse(parts[0])
            const outputs = JSON.parse(parts[1])
            const inputs = JSON.parse(parts[2])
            root.defaultSinkName = info.default_sink_name ?? ""
            root.sinks = outputs.map(s => ({
                index: s.index,
                name: s.name,
                description: s.description ?? s.name,
                volume: root.percentOf(s.volume),
                muted: s.mute === true
            }))
            root.apps = root.groupApps(inputs)
        } catch (e) {
            console.warn("Audio: unreadable pactl output: " + e)
        }
    }

    // one read gives the default output, the outputs and the streams
    Process {
        id: readProc
        command: ["sh", "-c",
            "LC_ALL=C pactl -f json info; echo @@; " +
            "LC_ALL=C pactl -f json list sinks; echo @@; " +
            "LC_ALL=C pactl -f json list sink-inputs"]
        stdout: StdioCollector {
            onStreamFinished: root.parseState(text)
        }
    }

    Timer {
        id: refreshTimer
        interval: 80
        onTriggered: {
            readProc.running = false
            readProc.running = true
        }
    }

    // one subscription for the whole shell, respawned if PulseAudio restarts
    Process {
        id: subProc
        command: ["sh", "-c", "LC_ALL=C pactl subscribe"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("sink") !== -1 || line.indexOf("server") !== -1)
                    refreshTimer.restart()
            }
        }
    }

    Timer {
        interval: 2000
        running: !subProc.running
        repeat: true
        onTriggered: subProc.running = true
    }

    Component.onCompleted: refreshTimer.restart()

    function refresh() {
        refreshTimer.restart()
    }

    // ---- writes: pactl, the new state comes back through subscribe ----

    function setVolume(pct) {
        Sys.suppressVolumeOSD(1500)
        const name = defaultSink ? defaultSink.name : "@DEFAULT_SINK@"
        Quickshell.execDetached(["pactl", "set-sink-volume", name, Math.round(pct) + "%"])
    }

    function stepVolume(delta) {
        Sys.suppressVolumeOSD(1500)
        Quickshell.execDetached(["pactl", "set-sink-volume", "@DEFAULT_SINK@",
                                 (delta > 0 ? "+" : "") + delta + "%"])
    }

    function toggleMute() {
        Sys.suppressVolumeOSD(1500)
        Quickshell.execDetached(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])
    }

    function setDefaultSink(name) {
        Quickshell.execDetached(["pactl", "set-default-sink", name])
    }

    function setAppVolume(indexes, pct) {
        for (const i of indexes)
            Quickshell.execDetached(["pactl", "set-sink-input-volume", String(i), Math.round(pct) + "%"])
    }

    function setAppMute(indexes, muted) {
        for (const i of indexes)
            Quickshell.execDetached(["pactl", "set-sink-input-mute", String(i), muted ? "1" : "0"])
    }
}
