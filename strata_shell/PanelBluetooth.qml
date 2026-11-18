import QtQuick
import Quickshell
import Quickshell.Io

// Bluetooth on the right panel: the controller's power state, then the paired devices,
// connected ones first, with their battery level when the device reports one. A click on
// a device connects or disconnects it; the pill switches the controller on or off.
Rectangle {
    id: root

    readonly property int pad: 12
    readonly property int maxRows: 3

    property bool loaded: false
    property bool hasAdapter: false
    property bool powered: false
    property int pairedCount: 0
    property var rows: []   // { mac, name, connected, battery } for the shown rows only

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    // value of a "key: value" line in a bluetoothctl block, trimmed
    function field(block, key) {
        const line = block.split("\n").find(l => l.trim().indexOf(key + ":") === 0)
        return line ? line.trim().substring(key.length + 1).trim() : ""
    }

    function parseState(t) {
        // block 0: the controller ("Powered: yes"); then one block per device, after "@@ <mac>"
        const blocks = t.split("@@")
        root.loaded = true
        root.hasAdapter = blocks[0].indexOf("Powered:") !== -1
        root.powered = root.hasAdapter && root.field(blocks[0], "Powered") === "yes"

        const devices = []
        blocks.slice(1).forEach(b => {
            if (root.field(b, "Paired") !== "yes")
                return
            const mac = b.trim().split(/\s+/)[0]
            const pct = (root.field(b, "Battery Percentage").match(/\((\d+)\)/) || [])[1]
            devices.push({
                mac: mac,
                name: root.field(b, "Alias") || root.field(b, "Name") || mac,
                connected: root.field(b, "Connected") === "yes",
                battery: pct !== undefined ? parseInt(pct) : -1
            })
        })
        devices.sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))

        root.pairedCount = devices.length
        const shown = root.powered ? devices.slice(0, root.maxRows) : []
        // only swap the model when the content changed, so hover states survive a refresh
        if (JSON.stringify(shown) !== JSON.stringify(root.rows))
            root.rows = shown
    }

    function toggleDevice(d) {
        Quickshell.execDetached(["bluetoothctl", d.connected ? "disconnect" : "connect", d.mac])
        rereadTimer.restart()
    }

    function togglePower() {
        Quickshell.execDetached(["bluetoothctl", "power", root.powered ? "off" : "on"])
        rereadTimer.restart()
    }

    // every bluetoothctl call is capped with timeout so a stuck daemon cannot pile up processes
    Process {
        id: btProc
        command: ["sh", "-c", "timeout 5 bluetoothctl show | grep Powered; for m in $(timeout 5 bluetoothctl devices | grep '^Device ' | cut -d ' ' -f2); do echo @@ $m; timeout 5 bluetoothctl info $m; done"]
        stdout: StdioCollector {
            onStreamFinished: root.parseState(text)
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: btProc.running = true
    }

    // the state settles a moment after a command, so read it again shortly after
    Timer {
        id: rereadTimer
        interval: 2000
        onTriggered: btProc.running = true
    }

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 8

        // header: title and the power pill
        Item {
            width: parent.width
            height: 20

            Text {
                text: "BLUETOOTH"
                color: Qt.alpha(Theme.fg, 0.5)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
                font.letterSpacing: 1
            }

            Rectangle {
                anchors.right: parent.right
                width: 40
                height: 18
                radius: 9
                opacity: root.hasAdapter ? 1 : 0.4
                color: root.powered ? Theme.accent : Qt.alpha(Theme.fg, 0.15)

                Text {
                    anchors.centerIn: parent
                    text: root.powered ? "On" : "Off"
                    color: root.powered ? Theme.bg : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardSmallSize
                    font.bold: true
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.hasAdapter
                    onClicked: root.togglePower()
                }
            }
        }

        // status line when there is no device to list
        Text {
            visible: !root.loaded || !root.powered || root.rows.length === 0
            text: !root.loaded ? "Loading..."
                : !root.hasAdapter ? "No adapter"
                : !root.powered ? "Bluetooth is off"
                : "No paired devices"
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardTextSize
        }

        Repeater {
            model: root.rows

            delegate: Item {
                id: row
                required property var modelData
                width: parent.width
                height: 26

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: rowMouse.containsMouse ? Qt.alpha(Theme.fg, 0.14) : "transparent"
                }
                Rectangle {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: row.modelData.connected ? Theme.green : Qt.alpha(Theme.fg, 0.3)
                }
                Text {
                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 22 - 56
                    elide: Text.ElideRight
                    text: row.modelData.name
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardTextSize
                    font.bold: row.modelData.connected
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.battery >= 0 ? row.modelData.battery + " %" : ""
                    color: row.modelData.battery > 0 && row.modelData.battery <= 20 ? Theme.red : Qt.alpha(Theme.fg, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardSmallSize
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.toggleDevice(row.modelData)
                }
            }
        }

        // paired devices that do not fit in the rows above
        Text {
            visible: root.powered && root.pairedCount > root.rows.length
            text: "+" + (root.pairedCount - root.rows.length) + " more paired"
            color: Qt.alpha(Theme.fg, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.cardSmallSize
        }
    }
}
