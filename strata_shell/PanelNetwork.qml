import QtQuick
import Quickshell.Io

// Download and upload rates of the wired and Wi-Fi interfaces. The byte counters come from
// /proc/net/dev every second; a rate is the difference between two samples.
PanelCard {
    id: root

    readonly property int historyLength: 60

    implicitHeight: col.implicitHeight + 24

    function fmtRate(b) {
        if (b >= 1e6)
            return (b / 1e6).toFixed(1) + " MB/s"
        if (b >= 1e3)
            return Math.round(b / 1e3) + " KB/s"
        return Math.round(b) + " B/s"
    }

    // one kind of interface: its label, the rates now, and the download history for the curve
    component NetRow: Item {
        id: row
        property string label: ""
        property real down: 0
        property real up: 0
        property var hist: []
        property var last: null

        height: 42

        Text {
            text: row.label
            color: Theme.fg
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Text {
            anchors.right: parent.right
            text: "↓ " + root.fmtRate(row.down) + "   ↑ " + root.fmtRate(row.up)
            color: Qt.alpha(Theme.fg, 0.7)
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 11
        }
        Sparkline {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 22
            values: row.hist
            minScale: 1024
            color: Theme.green
        }
    }

    Process {
        id: netProc
        command: ["sh", "-c", "grep -E '^ *(en|eth|wl)' /proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: root.parseSample(text)
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: netProc.running = true
    }

    function parseSample(t) {
        const now = Date.now()
        const sums = { wired: { rx: 0, tx: 0 }, wifi: { rx: 0, tx: 0 } }
        t.split("\n").forEach(line => {
            // "iface: rx_bytes rx_packets ... tx_bytes ..." with the colon turned into a space
            const p = line.replace(":", " ").trim().split(/\s+/)
            if (p.length < 10)
                return
            const s = p[0].indexOf("wl") === 0 ? sums.wifi : sums.wired
            s.rx += Number(p[1])
            s.tx += Number(p[9])
        })
        root.updateRow(wired, sums.wired, now)
        root.updateRow(wifi, sums.wifi, now)
    }

    function updateRow(row, s, now) {
        if (row.last !== null) {
            const dt = (now - row.last.t) / 1000
            if (dt > 0) {
                row.down = Math.max(0, (s.rx - row.last.rx) / dt)
                row.up = Math.max(0, (s.tx - row.last.tx) / dt)
                row.hist = row.hist.slice(1 - root.historyLength).concat([row.down])
            }
        }
        row.last = { rx: s.rx, tx: s.tx, t: now }
    }

    Column {
        id: col
        x: 12
        y: 12
        width: root.width - 24
        spacing: 8

        PanelTitle {
            icon: "󰖩"
            title: "Network"
        }

        NetRow {
            id: wired
            width: parent.width
            label: "Wired"
        }
        NetRow {
            id: wifi
            width: parent.width
            label: "Wi-Fi"
        }
    }
}
