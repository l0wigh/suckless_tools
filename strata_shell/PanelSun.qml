import QtQuick

// Sunrise and sunset of the weather city, and how far the day has gone: the sun rides a
// dome from the sunrise end to the sunset end, and the part already walked is in accent.
// The times come from PanelWeather's forecast, so no extra request.
Rectangle {
    id: root

    readonly property int pad: 12
    property var sunrise: null   // Date, set by RightPanel from the weather forecast
    property var sunset: null    // Date
    property date now: new Date()

    // the dome: its height above the horizon, and the angle where it meets the horizon
    // (30 degrees, so the ends do not stand straight up)
    readonly property real domeTop: 9   // room above the dome for the sun and its halo
    readonly property real domeH: 36
    readonly property real domeAlpha: Math.PI / 6
    readonly property real domeR: domeH / (1 - Math.sin(domeAlpha))
    readonly property real domeHalfWidth: domeR * Math.cos(domeAlpha)

    readonly property bool known: sunrise !== null && sunset !== null
    // 0 at sunrise, 1 at sunset, clamped outside the daylight
    readonly property real progress: known
        ? Math.max(0, Math.min(1, (now.getTime() - sunrise.getTime()) / (sunset.getTime() - sunrise.getTime())))
        : 0
    readonly property bool daylight: known && now.getTime() >= sunrise.getTime() && now.getTime() <= sunset.getTime()

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    onProgressChanged: arc.requestPaint()
    onDaylightChanged: arc.requestPaint()

    // minutes as "8 h 43 min"
    function fmtMinutes(m) {
        const r = Math.round(m)
        return Math.floor(r / 60) + " h " + (r % 60) + " min"
    }

    function statusText() {
        if (!root.known)
            return "Waiting for weather..."
        const t = root.now.getTime()
        if (t < root.sunrise.getTime())
            return "Sunrise in " + root.fmtMinutes((root.sunrise.getTime() - t) / 60000)
        if (t > root.sunset.getTime())
            return "Sun is down"
        return root.fmtMinutes((root.sunset.getTime() - t) / 60000) + " of light left"
    }

    // the clock only needs a minute resolution
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 6

        // title on the left, what is left of the light on the right
        Item {
            width: parent.width
            height: 14

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "SUN"
                color: Qt.alpha(Theme.fg, 0.5)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
                font.letterSpacing: 1
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.statusText()
                color: Qt.alpha(Theme.fg, 0.6)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
        }

        // the dome, with the sunrise and sunset times at its feet and the day length below
        Item {
            width: parent.width
            height: 64

            Canvas {
                id: arc
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const R = root.domeR
                    const a = root.domeAlpha
                    const yh = root.domeTop + root.domeH                 // horizon
                    const cx = width / 2
                    const cy = yh + R * Math.sin(a)           // centre of the circle the dome belongs to
                    const a1 = Math.PI + a                    // sunrise end
                    const a2 = 2 * Math.PI - a                // sunset end
                    const at = t => [cx + R * Math.cos(t), cy + R * Math.sin(t)]
                    const n = 64

                    // horizon, just under the dome
                    ctx.beginPath()
                    ctx.moveTo(cx - root.domeHalfWidth - 20, yh)
                    ctx.lineTo(cx + root.domeHalfWidth + 20, yh)
                    ctx.lineWidth = 1
                    ctx.strokeStyle = Qt.alpha(Theme.fg, 0.2)
                    ctx.stroke()

                    // the whole dome
                    ctx.beginPath()
                    for (let i = 0; i <= n; i++) {
                        const q = at(a1 + (a2 - a1) * i / n)
                        if (i === 0)
                            ctx.moveTo(q[0], q[1])
                        else
                            ctx.lineTo(q[0], q[1])
                    }
                    ctx.lineWidth = 1
                    ctx.strokeStyle = Qt.alpha(Theme.fg, 0.25)
                    ctx.stroke()

                    // at night the dome stays faint
                    if (!root.daylight)
                        return

                    // the part of the day already walked
                    const m = Math.max(2, Math.round(n * root.progress))
                    ctx.beginPath()
                    for (let i = 0; i <= m; i++) {
                        const q = at(a1 + (a2 - a1) * root.progress * i / m)
                        if (i === 0)
                            ctx.moveTo(q[0], q[1])
                        else
                            ctx.lineTo(q[0], q[1])
                    }
                    ctx.lineWidth = 2
                    ctx.lineCap = "round"
                    ctx.strokeStyle = Theme.accent
                    ctx.stroke()

                    // the sun, with a soft halo
                    const s = at(a1 + (a2 - a1) * root.progress)
                    ctx.beginPath()
                    ctx.arc(s[0], s[1], 7, 0, 2 * Math.PI)
                    ctx.fillStyle = Qt.alpha(Theme.yellow, 0.25)
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(s[0], s[1], 4, 0, 2 * Math.PI)
                    ctx.fillStyle = Theme.yellow
                    ctx.fill()
                }
            }

            // sunrise and sunset, under the feet of the dome
            Text {
                x: parent.width / 2 - root.domeHalfWidth - 30
                y: root.domeTop + root.domeH + 5
                width: 60
                horizontalAlignment: Text.AlignHCenter
                text: root.known ? Qt.formatTime(root.sunrise, "HH:mm") : "--:--"
                color: Qt.alpha(Theme.fg, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
            Text {
                x: parent.width / 2 + root.domeHalfWidth - 30
                y: root.domeTop + root.domeH + 5
                width: 60
                horizontalAlignment: Text.AlignHCenter
                text: root.known ? Qt.formatTime(root.sunset, "HH:mm") : "--:--"
                color: Qt.alpha(Theme.fg, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }

            // length of the whole day, centred under the dome
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.domeTop + root.domeH + 5
                visible: root.known
                text: root.known ? root.fmtMinutes((root.sunset.getTime() - root.sunrise.getTime()) / 60000) : ""
                color: Qt.alpha(Theme.fg, 0.5)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
        }
    }
}
