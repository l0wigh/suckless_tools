import QtQuick
import Quickshell.Io

// Temperatures, fan speed and GPU load, read straight from sysfs. hwmon devices are
// matched by driver name because the hwmonN numbers can change between boots.
Rectangle {
    id: root

    readonly property int pad: 12
    property real cpuTemp: 0
    property real gpuTemp: 0
    property real ssdTemp: 0
    property real fanRpm: 0
    property real gpuBusy: 0

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    function tempColor(t) {
        if (t >= 80)
            return Theme.red
        if (t >= 65)
            return Theme.accent
        return Theme.green
    }

    // a value tile: small label, big value, optional line underneath
    component Tile: Rectangle {
        id: tile
        property string label: ""
        property string value: ""
        property string sub: ""
        property color valueColor: Theme.fg

        width: (grid.width - grid.spacing) / 2
        height: 62
        radius: 6
        color: Qt.alpha(Theme.fg, 0.05)

        Text {
            x: 10
            y: 8
            text: tile.label
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
        }
        Text {
            x: 10
            y: 24
            text: tile.value
            color: tile.valueColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardTitleSize
            font.bold: true
        }
        Text {
            x: 10
            y: 44
            visible: tile.sub !== ""
            text: tile.sub
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
        }
    }

    // one shell pass: "key value" lines for the sensors found by driver name, then the GPU load
    Process {
        id: sensorProc
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name 2>/dev/null) in k10temp|coretemp) echo cpu $(cat $h/temp1_input 2>/dev/null);; amdgpu) echo gpu $(cat $h/temp1_input 2>/dev/null);; nvme) echo ssd $(cat $h/temp1_input 2>/dev/null);; thinkpad) echo fan $(cat $h/fan1_input 2>/dev/null);; esac; done; echo busy $(cat /sys/class/drm/card0/device/gpu_busy_percent 2>/dev/null)"]
        stdout: StdioCollector {
            onStreamFinished: root.parseSample(text)
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sensorProc.running = true
    }

    function parseSample(t) {
        t.split("\n").forEach(line => {
            const p = line.split(" ")
            const v = parseFloat(p[1])
            if (isNaN(v))
                return
            if (p[0] === "cpu")
                root.cpuTemp = v / 1000
            else if (p[0] === "gpu")
                root.gpuTemp = v / 1000
            else if (p[0] === "ssd")
                root.ssdTemp = v / 1000
            else if (p[0] === "fan")
                root.fanRpm = v
            else if (p[0] === "busy")
                root.gpuBusy = v
        })
    }

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 10

        Text {
            text: "TEMPERATURES"
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
            font.letterSpacing: 1
        }

        Grid {
            id: grid
            width: parent.width
            columns: 2
            spacing: 8

            Tile {
                label: "CPU"
                value: Math.round(root.cpuTemp) + " °C"
                valueColor: root.tempColor(root.cpuTemp)
            }
            Tile {
                label: "GPU"
                value: Math.round(root.gpuTemp) + " °C"
                sub: "load " + Math.round(root.gpuBusy) + " %"
                valueColor: root.tempColor(root.gpuTemp)
            }
            Tile {
                label: "SSD"
                value: Math.round(root.ssdTemp) + " °C"
                valueColor: root.tempColor(root.ssdTemp)
            }
            Tile {
                label: "Fan"
                value: Math.round(root.fanRpm) + " rpm"
            }
        }
    }
}
