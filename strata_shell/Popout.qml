import QtQuick
import QtQuick.Shapes
import Quickshell

// Shared shell for every bar popup: a fullscreen transparent catcher
// window with the styled card anchored under its bar item. Clicking
// anywhere outside the card closes it; Escape too (when X grants the
// popup key focus). All popups use this, so chrome and behavior stay
// identical.
// Without a compositor the "transparent" catcher would render opaque
// black — blacking out the whole screen — so when picom isn't running
// (Sys.composited) the window degrades to card-only: same card, same
// spot, no catcher. Click-outside close is lost in that mode; Escape
// and the module's own toggle still close.
// Note: spans the primary screen — revisit offsets if a second monitor
// ever joins.
PopupWindow {
    id: root

    property Item anchorItem
    property real cardWidth: 300
    property real cardHeight: 300
    readonly property real cardPadding: 14
    // right-edge panel mode (control center) instead of centered-under-anchor
    property bool alignRight: false

    readonly property bool catcher: Sys.composited
    // The card overlaps the frame's accent border on the sides touching the bars
    readonly property int ring: Config.frameBorderWidth

    default property alias content: inner.data

    visible: false
    color: "transparent"

    property bool openOnHover: true
    property bool pinned: false

    property bool cardHovered: false
    readonly property bool anchorHovered: anchorItem?.hovered ?? false
    readonly property bool isHovered: cardHovered || anchorHovered
    readonly property bool isAtTop: card.isAtTop
    readonly property bool isAtBottom: card.isAtBottom

    readonly property var currentScreen: root.screen ?? anchorItem?.Window?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)

    anchor.item: anchorItem
    // catcher mode: stretch the window over the screen from the bar edge (Config.leftBarWidth)
    anchor.rect.x: catcher ? (anchorItem ? (Config.leftBarWidth - ring) - anchorItem.mapToItem(null, 0, 0).x : Config.leftBarWidth - ring)
                           : (anchorItem?.width ?? 0) + 12
    anchor.rect.y: catcher ? (anchorItem ? -anchorItem.mapToItem(null, 0, 0).y : 0)
                           : 0
    implicitWidth: catcher
        ? (currentScreen ? currentScreen.width - Config.leftBarWidth + ring : 1920 - Config.leftBarWidth + ring)
        : cardWidth
    implicitHeight: catcher
        ? (currentScreen ? currentScreen.height : 1080)
        : cardHeight

    // anchor's global position, captured at open time
    property real ax: 0
    property real ay: 0
    property bool closing: false

    Timer {
        id: openTimer
        interval: Popouts.hasActive ? 0 : 90
        onTriggered: {
            if (openOnHover && anchorHovered && !visible) {
                root.open()
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: {
            if (!pinned && !root.isHovered && visible) {
                root.close()
            }
        }
    }

    Connections {
        target: anchorItem ? anchorItem : null
        function onHoveredChanged() {
            if (!openOnHover) return
            if (anchorItem && anchorItem.hovered) {
                closeTimer.stop()
                if (Popouts.hasActive) {
                    root.open()
                } else {
                    openTimer.restart()
                }
            } else {
                openTimer.stop()
                if (visible && !pinned) {
                    closeTimer.restart()
                }
            }
        }
    }

    function open() {
        if (visible && !closing) return
        if (closing) {
            exitAnim.stop()
            closing = false
        }
        visible = true
        Popouts.register(root)
    }

    function close() {
        if (!visible || closing) return
        pinned = false
        closing = true
        openTimer.stop()
        closeTimer.stop()
        enterAnim.stop()
        exitAnim.restart()
    }

    function toggle() {
        if (visible && !closing) {
            if (!pinned) {
                pinned = true
            } else {
                close()
            }
        } else {
            pinned = true
            open()
        }
    }

    onVisibleChanged: {
        if (visible) {
            closing = false
            if (anchorItem) {
                const p = anchorItem.mapToItem(null, 0, 0)
                ax = p.x
                ay = p.y
            }
            inner.forceActiveFocus()
            exitAnim.stop()
            enterAnim.restart()
        } else {
            Popouts.unregister(root)
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Item {
        id: clipContainer
        x: 0
        y: 0
        width: root.width
        height: root.height
        clip: true

        Rectangle {
            id: card

            readonly property real screenH: root.currentScreen ? root.currentScreen.height : 1080
            readonly property real minY: Config.enableFrameBars ? Config.topBarHeight - root.ring : 0
            readonly property real maxY: screenH - (Config.enableFrameBars ? Config.bottomBarHeight - root.ring : 0) - height
            readonly property bool isAtBottom: y >= maxY - 1
            readonly property bool isAtTop: y <= minY + 1

            x: 0
            y: !root.catcher ? 0
             : Math.max(minY, Math.min(maxY, root.ay + (root.anchorItem?.height ?? 0) / 2 - height / 2))

            transform: Translate {
                id: slide
                x: 0
            }

            readonly property alias enterAnim: enterAnim
            readonly property alias exitAnim: exitAnim

            ParallelAnimation {
                id: enterAnim
                NumberAnimation {
                    target: card
                    property: "width"
                    from: 0
                    to: root.cardWidth
                    duration: Config.animDuration
                    easing.type: Easing.OutCubic
                }
            }

            // OutCubic on close: the card stays visible while it is still attached to the bar
            // (InCubic made it vanish at the end of the retraction)
            ParallelAnimation {
                id: exitAnim
                NumberAnimation {
                    target: card
                    property: "width"
                    to: 0
                    duration: Config.animDuration
                    easing.type: Easing.OutCubic
                }
                onFinished: {
                    root.visible = false
                    root.closing = false
                    card.width = root.cardWidth
                    slide.x = 0
                    card.opacity = 1.0
                }
            }
            width: root.cardWidth
            height: root.cardHeight
            topLeftRadius: !root.catcher ? Config.popoutCornerRadius : 0
            bottomLeftRadius: !root.catcher ? Config.popoutCornerRadius : 0
            topRightRadius: (Config.enableFrameBars && root.catcher && card.isAtTop) ? 0 : Config.popoutCornerRadius
            bottomRightRadius: (Config.enableFrameBars && root.catcher && card.isAtBottom) ? 0 : Config.popoutCornerRadius
            // Transparent without outline: the bg fill below draws alone, so no accent
            // fringe shows through its anti-aliased rounded corners
            color: Config.frameBorderWidth > 0 ? Theme.accent : "transparent"
            // Accent outline on the free sides only: the bg fill is inset by the
            // border width, except on the sides where the card touches a bar
            Rectangle {
                readonly property real bw: Config.frameBorderWidth
                anchors.fill: parent
                anchors.leftMargin: root.catcher ? 0 : bw
                anchors.topMargin: (root.catcher && card.isAtTop) ? 0 : bw
                anchors.bottomMargin: (root.catcher && card.isAtBottom) ? 0 : bw
                anchors.rightMargin: bw
                color: Theme.bg
                topLeftRadius: Math.max(0, card.topLeftRadius - bw)
                bottomLeftRadius: Math.max(0, card.bottomLeftRadius - bw)
                topRightRadius: Math.max(0, card.topRightRadius - bw)
                bottomRightRadius: Math.max(0, card.bottomRightRadius - bw)
            }

            // No fill outline on the small concave joins with the bars (one corner radius wide)
            Rectangle {
                visible: root.catcher && !card.isAtTop && card.width > 10 * Config.frameBorderWidth
                x: 0
                y: 0
                width: Config.popoutCornerRadius
                height: Config.frameBorderWidth
                color: Theme.bg
            }
            Rectangle {
                visible: root.catcher && !card.isAtBottom && card.width > 10 * Config.frameBorderWidth
                x: 0
                y: card.height - Config.frameBorderWidth
                width: Config.popoutCornerRadius
                height: Config.frameBorderWidth
                color: Theme.bg
            }

            // Top concave connector to sidebar (with 1px overlap to eliminate seam)

            Shape {
                visible: root.catcher && !card.isAtTop && card.width > 10 * Config.frameBorderWidth
                anchors.bottom: parent.top
                anchors.bottomMargin: -1
                anchors.left: parent.left
                width: Math.min(Config.popoutCornerRadius, card.width)
                clip: true
                height: Config.popoutCornerRadius + 1
                layer.enabled: true
                layer.samples: 4
                ShapePath {
                    fillColor: Theme.bg
                    strokeColor: "transparent"
                    startX: 0; startY: Config.popoutCornerRadius + 1
                    PathLine { x: Config.popoutCornerRadius; y: Config.popoutCornerRadius + 1 }
                    PathLine { x: Config.popoutCornerRadius; y: Config.popoutCornerRadius }
                    PathArc {
                        x: 0; y: 0
                        radiusX: Config.popoutCornerRadius; radiusY: Config.popoutCornerRadius
                        direction: PathArc.Clockwise
                    }
                    PathLine { x: 0; y: Config.popoutCornerRadius + 1 }
                }
            }

            // Bottom concave connector to sidebar (with 1px overlap to eliminate seam)
            Shape {
                visible: root.catcher && !card.isAtBottom && card.width > 10 * Config.frameBorderWidth
                anchors.top: parent.bottom
                anchors.topMargin: -1
                anchors.left: parent.left
                width: Math.min(Config.popoutCornerRadius, card.width)
                clip: true
                height: Config.popoutCornerRadius + 1
                layer.enabled: true
                layer.samples: 4
                ShapePath {
                    fillColor: Theme.bg
                    strokeColor: "transparent"
                    startX: 0; startY: 0
                    PathLine { x: Config.popoutCornerRadius; y: 0 }
                    PathLine { x: Config.popoutCornerRadius; y: 1 }
                    PathArc {
                        x: 0; y: Config.popoutCornerRadius + 1
                        radiusX: Config.popoutCornerRadius; radiusY: Config.popoutCornerRadius
                        direction: PathArc.Counterclockwise
                    }
                    PathLine { x: 0; y: 0 }
                }
            }

            // Junction arcs with the bars, drawn above the fillet joins so they stay
            // full width: bordered Rectangles whose corner is centred on the fillet centre,
            // clipped to that quarter arc (same width as the straight outlines)
            Item {
                visible: root.catcher && !card.isAtTop && card.width > 10 * Config.frameBorderWidth
                x: 0
                y: -(Config.cornerRadius + Config.frameBorderWidth)
                width: Math.min(Config.cornerRadius + Config.frameBorderWidth + 1, card.width)
                height: Config.cornerRadius + 2 * Config.frameBorderWidth + 1
                clip: true
                Rectangle {
                    x: 0
                    y: -40
                    width: Config.cornerRadius + Config.frameBorderWidth + 40
                    height: Config.cornerRadius + 2 * Config.frameBorderWidth + 40
                    color: "transparent"
                    border.width: Config.frameBorderWidth
                    border.color: Theme.accent
                    bottomLeftRadius: Config.cornerRadius + Config.frameBorderWidth
                }
            }
            Item {
                visible: root.catcher && !card.isAtBottom && card.width > 10 * Config.frameBorderWidth
                x: 0
                y: card.height - Config.frameBorderWidth
                width: Math.min(Config.cornerRadius + Config.frameBorderWidth + 1, card.width)
                height: Config.cornerRadius + 2 * Config.frameBorderWidth + 1
                clip: true
                Rectangle {
                    x: 0
                    y: 0
                    width: Config.cornerRadius + Config.frameBorderWidth + 40
                    height: Config.cornerRadius + 2 * Config.frameBorderWidth + 40
                    color: "transparent"
                    border.width: Config.frameBorderWidth
                    border.color: Theme.accent
                    topLeftRadius: Config.cornerRadius + Config.frameBorderWidth
                }
            }

            // Top-right inverted concave fillet (smoothly joins TopBar when at top)
            Shape {
                visible: Config.enableFrameBars && root.catcher && card.isAtTop && card.width > 20 * Config.frameBorderWidth
                anchors.left: parent.right
                anchors.top: parent.top
                width: Config.popoutCornerRadius
                height: Config.popoutCornerRadius
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.bg
                    strokeColor: "transparent"
                    startX: Config.popoutCornerRadius
                    startY: 0
                    PathLine { x: 0; y: 0 }
                    PathLine { x: 0; y: Config.popoutCornerRadius }
                    PathArc {
                        x: Config.popoutCornerRadius
                        y: 0
                        radiusX: Config.popoutCornerRadius
                        radiusY: Config.popoutCornerRadius
                        direction: PathArc.Clockwise
                    }
                }
            }

            // Bottom-right inverted concave fillet (smoothly joins BottomBar when at bottom)
            Shape {
                visible: Config.enableFrameBars && root.catcher && card.isAtBottom && card.width > 20 * Config.frameBorderWidth
                anchors.left: parent.right
                anchors.bottom: parent.bottom
                width: Config.popoutCornerRadius
                height: Config.popoutCornerRadius
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.bg
                    strokeColor: "transparent"
                    startX: 0
                    startY: 0
                    PathLine { x: 0; y: Config.popoutCornerRadius }
                    PathLine { x: Config.popoutCornerRadius; y: Config.popoutCornerRadius }
                    PathArc {
                        x: 0
                        y: 0
                        radiusX: Config.popoutCornerRadius
                        radiusY: Config.popoutCornerRadius
                        direction: PathArc.Clockwise
                    }
                }
            }


            HoverHandler {
                id: cardHover
                onHoveredChanged: {
                    root.cardHovered = hovered
                    if (hovered) {
                        closeTimer.stop()
                    } else if (visible && !pinned && !anchorHovered) {
                        closeTimer.restart()
                    }
                }
            }

            // swallow card clicks so they don't fall through to the catcher
            MouseArea {
                anchors.fill: parent
            }

            // The right border stops where the junction arc starts (one corner radius from the bar)
            Rectangle {
                visible: Config.enableFrameBars && root.catcher && card.isAtTop && card.width > 20 * Config.frameBorderWidth
                x: card.width - Config.frameBorderWidth
                y: 0
                width: Config.frameBorderWidth
                height: Config.cornerRadius + Config.frameBorderWidth
                color: Theme.bg
            }
            Rectangle {
                visible: Config.enableFrameBars && root.catcher && card.isAtBottom && card.width > 20 * Config.frameBorderWidth
                x: card.width - Config.frameBorderWidth
                y: card.height - Config.frameBorderWidth - Config.cornerRadius
                width: Config.frameBorderWidth
                height: Config.cornerRadius + Config.frameBorderWidth
                color: Theme.bg
            }

            // Right-side junctions with the bars (concave fillets outside the card, at the
            // top or bottom bar): same bordered-Rectangle arc as the left junctions
            Item {
                visible: Config.enableFrameBars && root.catcher && card.isAtTop && card.width > 20 * Config.frameBorderWidth
                x: card.width - Config.frameBorderWidth - 1
                y: 0
                width: Config.cornerRadius + 2 * Config.frameBorderWidth + 3
                height: 2 * Config.cornerRadius + 2 * Config.frameBorderWidth + 2
                clip: true
                Rectangle {
                    x: 1
                    y: 0
                    width: Config.cornerRadius + Config.frameBorderWidth + 40
                    height: 2 * Config.cornerRadius + 2 * Config.frameBorderWidth + 40
                    color: "transparent"
                    border.width: Config.frameBorderWidth
                    border.color: Theme.accent
                    topLeftRadius: Config.cornerRadius + Config.frameBorderWidth
                }
            }
            Item {
                visible: Config.enableFrameBars && root.catcher && card.isAtBottom && card.width > 20 * Config.frameBorderWidth
                x: card.width - Config.frameBorderWidth - 1
                y: card.height - 2 * Config.cornerRadius - 2 * Config.frameBorderWidth - 1
                width: Config.cornerRadius + 2 * Config.frameBorderWidth + 3
                height: 2 * Config.cornerRadius + 2 * Config.frameBorderWidth + 2
                clip: true
                Rectangle {
                    x: 1
                    y: -40
                    width: Config.cornerRadius + Config.frameBorderWidth + 40
                    height: 2 * Config.cornerRadius + 2 * Config.frameBorderWidth + 41
                    color: "transparent"
                    border.width: Config.frameBorderWidth
                    border.color: Theme.accent
                    bottomLeftRadius: Config.cornerRadius + Config.frameBorderWidth
                }
            }

            // Content is laid out at its final size and clipped by the shrinking card,
            // so it never reflows while the card opens or closes
            Item {
                anchors.fill: parent
                clip: true
                Item {
                    id: inner
                    x: root.cardPadding
                    y: root.cardPadding
                    width: root.cardWidth - 2 * root.cardPadding
                    height: root.cardHeight - 2 * root.cardPadding
                    // fades in as the card opens and only out at the very end of the retraction
                    opacity: Math.max(0, Math.min(1, (card.width / root.cardWidth - 0.15) / 0.25))
                    focus: true
                    Keys.onEscapePressed: root.close()
                }
            }
        }
    }
}
