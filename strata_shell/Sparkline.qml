import QtQuick

// Rolling chart for a history array, newest value on the right: a smooth line over an area
// that fades out. The scale is maxValue when set, otherwise it follows the data.
Canvas {
    id: root

    property var values: []
    property real maxValue: 0
    property real minScale: 1
    property color color: Theme.accent

    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const n = values.length
        if (n < 2)
            return

        const top = maxValue > 0 ? maxValue : values.reduce((a, b) => Math.max(a, b), minScale)
        const inset = 2
        const pts = values.map((v, i) => [
            i * width / (n - 1),
            height - inset - Math.max(0, Math.min(1, v / top)) * (height - 2 * inset)
        ])

        // the curve, through the midpoints of the samples
        const trace = () => {
            ctx.beginPath()
            ctx.moveTo(pts[0][0], pts[0][1])
            for (let i = 1; i < n - 1; i++) {
                const mx = (pts[i][0] + pts[i + 1][0]) / 2
                const my = (pts[i][1] + pts[i + 1][1]) / 2
                ctx.quadraticCurveTo(pts[i][0], pts[i][1], mx, my)
            }
            ctx.lineTo(pts[n - 1][0], pts[n - 1][1])
        }

        // the area under it, fading out towards the bottom
        trace()
        ctx.lineTo(width, height)
        ctx.lineTo(0, height)
        ctx.closePath()
        const area = ctx.createLinearGradient(0, 0, 0, height)
        area.addColorStop(0, Qt.alpha(root.color, 0.35))
        area.addColorStop(1, Qt.alpha(root.color, 0))
        ctx.fillStyle = area
        ctx.fill()

        // the line itself
        trace()
        ctx.lineWidth = 1.5
        ctx.lineJoin = "round"
        ctx.strokeStyle = root.color
        ctx.stroke()
    }
}
