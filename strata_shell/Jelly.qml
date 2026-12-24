import QtQuick

// How much something moving gets stretched: a spring pulled by its speed.
// "stretch" is above 0 along y, and below along x. It only runs while there is something to do.
FrameAnimation {
    id: root

    property real followX: 0
    property real followY: 0
    // of what is moving: large ones get stretched less
    property real size: 0
    property real stretch: 0

    property real _speed: 0
    property real _x: 0
    property real _y: 0

    onFollowXChanged: if (Config.popoutJelly > 0) running = true
    onFollowYChanged: if (Config.popoutJelly > 0) running = true

    // it is somewhere else, without having moved there
    function reset() {
        _x = followX
        _y = followY
        _speed = stretch = 0
        running = false
    }

    running: false
    onTriggered: {
        const dt = Math.max(.001, Math.min(.033, frameTime))
        const vx = Math.abs(followX - _x) / dt, vy = Math.abs(followY - _y) / dt
        _x = followX
        _y = followY
        const target = Math.max(-.1, Math.min(.2, (vy - vx) * .0001 * Config.popoutJelly)) * Math.min(1, 320 / Math.max(1, size))
        _speed = (_speed + 300 * (target - stretch) * dt) / (1 + 17 * dt)
        stretch += _speed * dt
        if (vx + vy < 1 && Math.abs(stretch) < .002 && Math.abs(_speed) < .02)
            reset()
    }
}
