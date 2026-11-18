import QtQuick
import Quickshell.Io

// Download and upload rates of the wired and Wi-Fi interfaces. The byte counters come
// from /proc/net/dev every second; a rate is the difference between two samples.
Rectangle {
    id: root

    readonly property int pad: 12
    readonly property int historyLength: 60

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    function fmtRate(b) {
        if (b >= 1e6)
            return (b / 1e6).toFixed(1) + " MB/s"
        if (b >= 1e3)
            return Math.round(b / 1e3) + " KB/s"
        return Math.round(b) + " B/s"
    }

    // one kind of interface: current rates, and the download history for the curve
    component NetRow: Item {
        id: row
        property string label: ""
        property real down: 0
        property real up: 0
        property var hist: []
        property var last: null

        height: 46

        Text {
            text: row.label
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardTextSize
        }
        Text {
            anchors.right: parent.right
            text: "↓ " + root.fmtRate(row.down) + "   ↑ " + root.fmtRate(row.up)
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
            font.bold: true
        }
        Sparkline {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 26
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
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 10

        Text {
            text: "NETWORK"
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
            font.letterSpacing: 1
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
