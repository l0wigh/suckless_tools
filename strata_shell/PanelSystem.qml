import QtQuick

// System load: CPU, RAM and disk as rings, and the CPU history as a smooth curve.
// Sys takes the readings every 3 s; this module keeps the history on the same tick.
PanelCard {
    id: root

    readonly property int historyLength: 60
    property var cpuHist: []

    implicitHeight: col.implicitHeight + 24

    // green below 70 %, yellow up to 90 %, red above
    function levelColor(v) {
        if (v >= 90)
            return Theme.red
        if (v >= 70)
            return Theme.yellow
        return Theme.green
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.cpuHist = root.cpuHist.slice(1 - root.historyLength).concat([Sys.cpu])
    }

    // one reading: a ring with the value in its middle, the name underneath
    component Gauge: Item {
        id: gauge
        property string name: ""
        property real value: 0
        height: 76

        Item {
            id: dial
            width: 56
            height: 56
            anchors.horizontalCenter: parent.horizontalCenter

            Ring {
                anchors.fill: parent
                value: gauge.value
                ringColor: root.levelColor(gauge.value)
            }
            Text {
                anchors.centerIn: parent
                text: Math.round(gauge.value) + "%"
                color: Theme.fg
                font.family: Config.rightPanelFontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            text: gauge.name
            color: Qt.alpha(Theme.fg, 0.6)
            font.family: Config.rightPanelFontFamily
            font.pixelSize: 11
        }
    }

    Column {
        id: col
        x: 12
        y: 12
        width: root.width - 24
        spacing: 10

        PanelTitle {
            icon: "󰘚"
            title: "System"
        }

        Row {
            width: parent.width

            Gauge {
                width: col.width / 3
                name: "CPU"
                value: Sys.cpu
            }
            Gauge {
                width: col.width / 3
                name: "RAM"
                value: Sys.mem
            }
            Gauge {
                width: col.width / 3
                name: "Disk"
                value: Sys.disk
            }
        }

        Sparkline {
            width: parent.width
            height: 30
            values: root.cpuHist
            maxValue: 100
            color: Theme.accent
        }
    }
}
