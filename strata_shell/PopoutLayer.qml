import QtQuick
import Quickshell

// The one card all popouts of the left bar share, there is one of these per bar. It grows out of the
// bar, and when another module is hovered it moves over there and takes the size of its popout, instead of
// closing and opening again. Each Popout only brings its content.
//
// The window spans the screen from the edge of the bar, and is transparent around the card. Without a
// compositor (Sys.composited) that would be black, so then it is just as large as the card and nothing moves.
PopupWindow {
    id: root

    property var bar

    property Popout current: null
    property bool open: false
    // 0: behind the bar, 1: all the way out
    property real reveal: 0
    // Only once the size of the content is known, the card should not start with that of the one before
    property bool settled: false

    readonly property bool composited: Sys.composited
    readonly property int ring: Config.frameBorderWidth
    readonly property real screenWidth: bar?.screen?.width ?? 1920
    readonly property real screenHeight: bar?.screen?.height ?? 1080

    // The area between the bars, in here. It starts at the left bar, whose outline is covered as well
    readonly property real deskLeft: composited ? ring : 0
    readonly property real deskTop: Config.enableFrameBars ? Config.topBarHeight : 0
    readonly property real deskRight: screenWidth - Config.leftBarWidth + ring - (Config.enableFrameBars ? Config.rightBarWidth : 0)
    readonly property real deskBottom: screenHeight - (Config.enableFrameBars ? Config.bottomBarHeight : 0)

    visible: false
    color: "transparent"
    anchor.window: bar
    anchor.rect.x: Config.leftBarWidth - (composited ? ring : 0)
    anchor.rect.y: composited ? 0 : wantedY
    implicitWidth: composited ? screenWidth - Config.leftBarWidth + ring : Math.max(1, wantedWidth)
    implicitHeight: composited ? screenHeight : Math.max(1, wantedHeight)

    // ------------------------------------------------------------ clicks next to the card
    // Once pinned a click anywhere else closes it. Before that the windows next to it can be used as usual,
    // which takes cutting the window: on X11 this also cuts what is seen of it, so there has to be room for the
    // fillets, and for the whole way while the card is moving.
    readonly property bool cut: composited && Config.popoutClickThrough && !(open && current?.pinned)
    mask: cut ? cardRegion : null
    Region {
        id: cardRegion
        x: 0
        y: Math.floor(root.cutTop)
        width: Math.ceil(root.cutRight)
        height: Math.max(1, Math.ceil(root.cutBottom) - Math.floor(root.cutTop))
    }
    property real cutTop: 0
    property real cutBottom: 1
    property real cutRight: 1

    function recut(moving, fresh) {
        if (!current)
            return
        const size = Math.max(wantedWidth, wantedHeight)
        const pad = Config.popoutSmoothing + 4 + (moving ? .25 * size : 0)
        const top = Math.max(0, wantedY - pad), bottom = Math.min(screenHeight, wantedY + wantedHeight + pad)
        const right = Math.min(implicitWidth, deskLeft + wantedWidth + pad)
        const both = moving && !fresh   // where it comes from, too
        cutTop = both ? Math.min(cutTop, top) : top
        cutBottom = both ? Math.max(cutBottom, bottom) : bottom
        cutRight = both ? Math.max(cutRight, right) : right
        if (moving)
            arrived.restart()
    }
    Timer {
        id: arrived
        interval: Config.popoutDuration + 250
        onTriggered: if (root.open) root.recut(false, false)
    }
    onWantedWidthChanged: recut(true, false)
    onWantedHeightChanged: recut(true, false)
    onWantedYChanged: recut(true, false)

    Component.onCompleted: Popouts.addLayer(root)
    Component.onDestruction: Popouts.removeLayer(root)

    function show(popout) {
        // before it gets its new place: it opens right there, instead of moving over from the last one
        if (!visible)
            settled = false
        if (current !== popout) {
            current?.leave()
            current = popout
            popout.host.parent = holder
        }
        open = true
        exitAnim.stop()
        if (!visible) {
            reveal = composited ? 0 : 1
            recut(true, true)
            visible = true
            jelly.reset()
            settle.restart()
        }
        if (composited)
            enterAnim.restart()
    }

    function hide(popout) {
        if (current !== popout || !open)
            return
        open = false
        enterAnim.stop()
        if (!composited) {
            clear()
            return
        }
        // the way back behind the bar needs the room it had
        recut(true, false)
        exitAnim.restart()
    }

    function clear() {
        open = false
        visible = false
        const popout = current
        current = null
        popout?.leave()
    }

    // its bar is gone
    onCurrentChanged: if (!current && visible) Qt.callLater(() => { if (!current && visible) clear() })

    Timer {
        id: settle
        interval: 60
        onTriggered: {
            jelly.reset()
            root.settled = root.composited
        }
    }

    // ------------------------------------------------------------ where the card is
    readonly property real wantedWidth: current ? current.cardWidth : 0
    readonly property real wantedHeight: current ? Math.min(current.cardHeight, deskBottom - deskTop) : 0
    readonly property real wantedY: {
        const top = deskTop, bottom = deskBottom - wantedHeight
        const y = Math.max(top, Math.min(bottom, (current?.anchorCenter ?? 0) - wantedHeight / 2))
        // a gap which is too small to be one gets closed
        const near = Config.popoutSmoothing + Config.popoutCornerRadius
        return y - top < near ? top : bottom - y < near ? bottom : y
    }
    // They stay where they are while it closes
    property real cardWidth: 0
    property real cardHeight: 0
    property real cardY: 0
    Binding { target: root; property: "cardWidth"; value: root.wantedWidth; when: root.current !== null; restoreMode: Binding.RestoreNone }
    Binding { target: root; property: "cardHeight"; value: root.wantedHeight; when: root.current !== null; restoreMode: Binding.RestoreNone }
    Binding { target: root; property: "cardY"; value: root.wantedY; when: root.current !== null; restoreMode: Binding.RestoreNone }

    component Move: NumberAnimation {
        duration: Config.popoutDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Config.popoutCurve
    }
    Behavior on cardWidth { enabled: root.settled; Move {} }
    Behavior on cardHeight { enabled: root.settled; Move {} }
    Behavior on cardY { enabled: root.settled; Move {} }

    Move { id: enterAnim; target: root; property: "reveal"; to: 1 }
    NumberAnimation {
        id: exitAnim
        target: root
        property: "reveal"
        to: 0
        duration: Config.animDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.3, 0, 0.1, 1, 1, 1]
        onFinished: root.clear()
    }

    Jelly {
        id: jelly
        size: Math.max(root.cardWidth, root.cardHeight)
        followX: card.edge
        followY: root.cardY + root.cardHeight / 2
    }

    // ------------------------------------------------------------ the card
    MouseArea {
        anchors.fill: parent
        onClicked: root.current?.close()
    }

    Blob {
        // no larger than what the card and its fillets need
        width: Math.min(parent.width, Math.max(card.x + card.width, root.cardWidth) + 2 * Config.popoutSmoothing + 4)
        height: parent.height
        cardLeft: root.deskLeft
        cardTop: card.y
        cardRight: card.x + card.width
        cardBottom: card.y + card.height
        deskLeft: root.deskLeft
        deskTop: Config.enableFrameBars ? root.deskTop : -far
        deskRight: Config.enableFrameBars ? root.deskRight : far
        deskBottom: Config.enableFrameBars ? root.deskBottom : far
    }

    Item {
        id: card

        // It starts as far behind the bar as it would begin to bulge
        readonly property real edge: root.reveal * (root.cardWidth + Config.popoutSmoothing) - Config.popoutSmoothing
        readonly property real sx: 1 / (1 + jelly.stretch)
        readonly property real sy: 1 + jelly.stretch

        x: root.deskLeft
        y: root.composited ? root.cardY + root.cardHeight * (1 - sy) / 2 : 0
        width: edge * sx
        height: root.cardHeight * sy

        // clicks on the card do not close it
        MouseArea { anchors.fill: parent }
    }

    // not over the bars, which the card moves behind
    Item {
        x: root.deskLeft
        y: root.composited ? root.deskTop : 0
        width: root.deskRight - x
        height: root.composited ? root.deskBottom - y : root.height
        clip: true

        Item {
            y: card.y - parent.y
            width: Math.max(0, card.width)
            height: card.height
            clip: true

            // Around the contents: whatever reacts to the pointer in there keeps it from everything which is just below
            HoverHandler {
                onHoveredChanged: if (root.current) root.current.cardHovered = hovered
            }

            // The contents are as large as they will be, and move along
            Item {
                id: holder
                width: root.cardWidth
                height: root.cardHeight
                transform: Scale { xScale: card.sx; yScale: card.sy }
                x: Math.min(0, card.edge - root.cardWidth) * .35
            }
        }
    }
}
