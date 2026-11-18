import QtQuick

// Rolling area chart for a history array, newest value on the right. The scale is
// maxValue when set, otherwise it follows the data (never below minScale).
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
        const step = width / (n - 1)
        const yAt = v => height - Math.max(0, Math.min(1, v / top)) * height

        // filled area under the curve
        ctx.beginPath()
        ctx.moveTo(0, height)
        values.forEach((v, i) => ctx.lineTo(i * step, yAt(v)))
        ctx.lineTo((n - 1) * step, height)
        ctx.closePath()
        ctx.fillStyle = Qt.alpha(root.color, 0.18)
        ctx.fill()

        // the curve itself
        ctx.beginPath()
        values.forEach((v, i) => {
            if (i === 0)
                ctx.moveTo(0, yAt(v))
            else
                ctx.lineTo(i * step, yAt(v))
        })
        ctx.lineWidth = 1.5
        ctx.strokeStyle = root.color
        ctx.stroke()
    }
}
