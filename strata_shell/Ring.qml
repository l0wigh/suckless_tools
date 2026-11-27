import QtQuick

// A thin progress ring: the value (0-100) is drawn as an arc, clockwise from the top.
Canvas {
    id: root

    property real value: 0
    property color ringColor: Theme.accent
    property real thickness: 5

    Behavior on value {
        NumberAnimation {
            duration: 500
            easing.type: Easing.OutCubic
        }
    }

    onValueChanged: requestPaint()
    onRingColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const r = Math.min(width, height) / 2 - root.thickness / 2
        const cx = width / 2
        const cy = height / 2
        ctx.lineWidth = root.thickness
        ctx.lineCap = "round"

        // the track
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, 2 * Math.PI)
        ctx.strokeStyle = Qt.alpha(Theme.fg, 0.12)
        ctx.stroke()

        // the value
        const v = Math.max(0, Math.min(100, root.value)) / 100
        if (v <= 0)
            return
        ctx.beginPath()
        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * v)
        ctx.strokeStyle = root.ringColor
        ctx.stroke()
    }
}
