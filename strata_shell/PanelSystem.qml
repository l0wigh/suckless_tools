import QtQuick

// System load on the right panel: CPU and RAM as rolling curves, disk as a bar.
// Sys takes the readings every 3 s; this module samples them on the same tick to
// build the curves.
Rectangle {
    id: root

    readonly property int pad: 12
    readonly property int historyLength: 60
    property var cpuHist: []
    property var memHist: []

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.cpuHist = root.cpuHist.slice(1 - root.historyLength).concat([Sys.cpu])
            root.memHist = root.memHist.slice(1 - root.historyLength).concat([Sys.mem])
        }
    }

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 10

        Text {
            text: "SYSTEM"
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
            font.letterSpacing: 1
        }

        Item {
            width: parent.width
            height: 46

            Text {
                text: "CPU"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
            }
            Text {
                anchors.right: parent.right
                text: Math.round(Sys.cpu) + " %"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
                font.bold: true
            }
            Sparkline {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 26
                values: root.cpuHist
                maxValue: 100
                color: Theme.accent
            }
        }

        Item {
            width: parent.width
            height: 46

            Text {
                text: "RAM"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
            }
            Text {
                anchors.right: parent.right
                text: Math.round(Sys.mem) + " %"
                color: Theme.blue
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
                font.bold: true
            }
            Sparkline {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 26
                values: root.memHist
                maxValue: 100
                color: Theme.blue
            }
        }

        Item {
            width: parent.width
            height: 30

            Text {
                text: "Disk /"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
            }
            Text {
                anchors.right: parent.right
                text: Sys.disk + " %"
                color: Sys.disk >= 90 ? Theme.red : Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
                font.bold: true
            }
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 4
                radius: 2
                color: Qt.alpha(Theme.fg, 0.12)

                Rectangle {
                    width: parent.width * Math.min(1, Sys.disk / 100)
                    height: parent.height
                    radius: 2
                    color: Sys.disk >= 90 ? Theme.red : Theme.accent
                }
            }
        }
    }
}
