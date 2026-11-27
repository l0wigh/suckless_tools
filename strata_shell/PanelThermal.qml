import QtQuick
import Quickshell.Io

// Temperatures, fan speed and GPU load, read straight from sysfs. hwmon devices are matched
// by driver name, because the hwmonN numbers can change between boots. Read every 3 s.
PanelCard {
    id: root

    property real cpuTemp: 0
    property real gpuTemp: 0
    property real ssdTemp: 0
    property real fanRpm: 0
    property real gpuBusy: 0

    implicitHeight: col.implicitHeight + 24

    function tempColor(t) {
        if (t >= 80)
            return Theme.red
        if (t >= 65)
            return Theme.yellow
        return Theme.green
    }

    // one pass of the shell: "key value" lines, then the GPU load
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

    // a tile: icon and label on top, the value big, an optional line at the bottom right
    component Tile: Rectangle {
        id: tile
        property string icon: ""
        property string label: ""
        property string value: ""
        property string sub: ""
        property color valueColor: Theme.fg

        width: (grid.width - grid.spacing) / 2
        height: 58
        radius: Config.rightPanelRadius - 4
        color: Qt.alpha(Theme.fg, 0.04)
        border.width: 1
        border.color: Qt.alpha(Theme.fg, 0.06)

        Text {
            x: 12
            y: 9
            text: tile.icon
            color: tile.valueColor
            font.family: Theme.iconFontFamily
            font.pixelSize: 12
        }
        Text {
            x: 30
            y: 9
            text: tile.label
            color: Qt.alpha(Theme.fg, 0.6)
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 11
        }
        Text {
            x: 12
            y: 25
            text: tile.value
            color: tile.valueColor
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            visible: tile.sub !== ""
            text: tile.sub
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 10
        }
    }

    Column {
        id: col
        x: 12
        y: 12
        width: root.width - 24
        spacing: 10

        PanelTitle {
            icon: "󰔏"
            title: "Temperatures"
        }

        Grid {
            id: grid
            width: parent.width
            columns: 2
            spacing: 8

            Tile {
                icon: "󰔏"
                label: "CPU"
                value: Math.round(root.cpuTemp) + " °C"
                valueColor: root.tempColor(root.cpuTemp)
            }
            Tile {
                icon: "󰔏"
                label: "GPU"
                value: Math.round(root.gpuTemp) + " °C"
                sub: "load " + Math.round(root.gpuBusy) + " %"
                valueColor: root.tempColor(root.gpuTemp)
            }
            Tile {
                icon: "󰔏"
                label: "SSD"
                value: Math.round(root.ssdTemp) + " °C"
                valueColor: root.tempColor(root.ssdTemp)
            }
            Tile {
                icon: "󰈐"
                label: "Fan"
                value: Math.round(root.fanRpm) + " rpm"
            }
        }
    }
}
