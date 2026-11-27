import QtQuick
import QtQuick.Shapes
import Quickshell

// Shared shell for the popups of the bottom bar: the counterpart of Popout.qml on the bottom edge.
// The card rises from the bar, slides out of its top edge and is centred on its anchor, kept clear
// of the left and right bars. It opens and closes on click only: a click on the anchor toggles it,
// a click outside closes it, and hovering does nothing. Without a compositor (Sys.composited) the
// window is card-only, as in Popout.
PopupWindow {
    id: root

    property Item anchorItem
    property real cardWidth: 300
    property real cardHeight: 300
    readonly property real cardPadding: Config.popoutPadding
    // gap kept between the card and the left or right bar
    readonly property real deskMargin: 12

    readonly property bool catcher: Sys.composited
    // the card overlaps the frame ring on the bar side, as the popouts of the left bar do
    readonly property int ring: Config.frameBorderWidth

    default property alias content: inner.data

    visible: false
    color: "transparent"

    // 0 = hidden, 1 = fully out; the card's height is cardHeight * reveal, so it keeps its binding to cardHeight
    property real reveal: 0
    property bool closing: false

    readonly property var currentScreen: root.screen ?? anchorItem?.Window?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)
    readonly property real screenWidth: currentScreen ? currentScreen.width : 1920
    readonly property real screenHeight: currentScreen ? currentScreen.height : 1080

    // the desk: between the left bar and the right bar, and between the top and bottom bars
    readonly property real deskLeft: Config.enableLeftBar ? Config.leftBarWidth : 0
    readonly property real deskRight: screenWidth - (Config.enableFrameBars ? Config.rightBarWidth : 0)
    readonly property real deskTop: Config.enableFrameBars ? Config.topBarHeight : 0
    readonly property real deskBottom: screenHeight - (Config.enableFrameBars ? Config.bottomBarHeight : 0)

    // catcher: the window covers the desk and the strip of the bottom bar, so a click there closes the
    // popout, but not the side bars; card-only: the card alone
    readonly property real windowWidth: catcher ? deskRight - deskLeft : cardWidth
    readonly property real windowHeight: catcher ? screenHeight - deskTop : cardHeight
    // the card's bottom edge in the window's coordinates: the top edge of the bottom bar, overlapping its ring
    readonly property real cardBottom: catcher ? deskBottom + (Config.enableFrameBars ? ring : 0) - deskTop : cardHeight

    // the bottom bar's window spans the screen width, from y = barWindowY
    readonly property real barWindowY: screenHeight - Config.bottomBarHeight
    // anchor position inside the bar's window, captured in captureAnchor()
    property real ax: 0
    property real ay: 0
    // anchor centre in the window's coordinates (the window starts at deskLeft)
    readonly property real anchorCentreX: ax - deskLeft + (anchorItem?.width ?? 0) / 2

    anchor.item: anchorItem
    anchor.rect.x: catcher ? deskLeft - ax : (anchorItem?.width ?? 0) / 2 - cardWidth / 2
    anchor.rect.y: catcher ? deskTop - barWindowY - ay : -(cardHeight + 12)

    implicitWidth: windowWidth
    implicitHeight: windowHeight

    function captureAnchor() {
        if (anchorItem) {
            const p = anchorItem.mapToItem(null, 0, 0)
            ax = p.x
            ay = p.y
        }
    }

    function open() {
        if (visible && !closing)
            return
        if (!visible) {
            captureAnchor()
            reveal = 0
            visible = true
            Popouts.register(root)
        }
        closing = false
        exitAnim.stop()
        enterAnim.restart()
    }

    function close() {
        if (!visible || closing)
            return
        closing = true
        enterAnim.stop()
        exitAnim.restart()
    }

    function toggle() {
        if (visible && !closing)
            close()
        else
            open()
    }

    onVisibleChanged: {
        if (visible)
            inner.forceActiveFocus()
        else
            Popouts.unregister(root)
    }

    NumberAnimation {
        id: enterAnim
        target: root
        property: "reveal"
        to: 1
        duration: Config.animDuration
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: exitAnim
        target: root
        property: "reveal"
        to: 0
        duration: Config.animDuration
        easing.type: Easing.OutCubic
        onFinished: {
            root.visible = false
            root.closing = false
        }
    }

    // catcher: a click outside the card closes it
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        id: card

        // rises from the bottom bar; in catcher mode its x is clamped inside the desk, clear of the side bars
        x: root.catcher ? Math.max(root.deskMargin, Math.min(root.windowWidth - width - root.deskMargin, root.anchorCentreX - width / 2)) : 0
        y: root.cardBottom - height
        width: root.cardWidth
        height: root.cardHeight * root.reveal
        // the bar side is square (the card meets the bar); the free sides are rounded
        topLeftRadius: Config.popoutCornerRadius
        topRightRadius: Config.popoutCornerRadius
        bottomLeftRadius: root.catcher ? 0 : Config.popoutCornerRadius
        bottomRightRadius: root.catcher ? 0 : Config.popoutCornerRadius
        // transparent without outline, so no accent fringe shows through the rounded corners
        color: root.ring > 0 ? Theme.accent : "transparent"

        // accent outline on the free sides only: the bg fill is inset by the ring, except on the bar side
        Rectangle {
            readonly property real bw: root.ring
            anchors.fill: parent
            anchors.leftMargin: bw
            anchors.topMargin: bw
            anchors.rightMargin: bw
            anchors.bottomMargin: root.catcher ? 0 : bw
            color: Theme.bg
            topLeftRadius: Math.max(0, card.topLeftRadius - bw)
            topRightRadius: Math.max(0, card.topRightRadius - bw)
            bottomLeftRadius: Math.max(0, card.bottomLeftRadius - bw)
            bottomRightRadius: Math.max(0, card.bottomRightRadius - bw)
        }

        // junctions with the bottom bar, on both free sides (the RightPanel and Popout junctions, turned to
        // this edge): concave fillets outside the card, accent arcs from the side outline to the ring, and the
        // side outline stopped where the arcs start
        Shape {
            visible: root.catcher && Config.enableFrameBars
            anchors.right: parent.left
            anchors.bottom: parent.bottom
            width: Config.popoutCornerRadius
            height: Config.popoutCornerRadius
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Theme.bg
                strokeColor: "transparent"
                startX: 0
                startY: Config.popoutCornerRadius
                PathLine { x: Config.popoutCornerRadius; y: Config.popoutCornerRadius }
                PathLine { x: Config.popoutCornerRadius; y: 0 }
                PathArc {
                    x: 0
                    y: Config.popoutCornerRadius
                    radiusX: Config.popoutCornerRadius
                    radiusY: Config.popoutCornerRadius
                    direction: PathArc.Clockwise
                }
            }
        }
        Shape {
            visible: root.catcher && Config.enableFrameBars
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

        // the free-side outlines stop where the junction arcs start
        Rectangle {
            visible: root.catcher && Config.enableFrameBars
            x: 0
            y: card.height - Config.cornerRadius - root.ring
            width: root.ring
            height: Config.cornerRadius + root.ring
            color: Theme.bg
        }
        Rectangle {
            visible: root.catcher && Config.enableFrameBars
            x: card.width - root.ring
            y: card.height - Config.cornerRadius - root.ring
            width: root.ring
            height: Config.cornerRadius + root.ring
            color: Theme.bg
        }

        // accent arcs joining the free-side outlines to the frame ring; hidden while the card is still shorter
        // than the arc, so they never stick out above it during the rise
        Item {
            visible: root.catcher && Config.enableFrameBars && card.height > 2 * Config.cornerRadius + 2 * root.ring + 2
            x: -(Config.cornerRadius + root.ring + 2)
            y: card.height - 2 * Config.cornerRadius - 2 * root.ring - 1
            width: Config.cornerRadius + 2 * root.ring + 3
            height: 2 * Config.cornerRadius + 2 * root.ring + 2
            clip: true
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 1
                y: -40
                width: Config.cornerRadius + root.ring + 40
                height: 2 * Config.cornerRadius + 2 * root.ring + 41
                color: "transparent"
                border.width: root.ring
                border.color: Theme.accent
                bottomRightRadius: Config.cornerRadius + root.ring
            }
        }
        Item {
            visible: root.catcher && Config.enableFrameBars && card.height > 2 * Config.cornerRadius + 2 * root.ring + 2
            x: card.width - root.ring - 1
            y: card.height - 2 * Config.cornerRadius - 2 * root.ring - 1
            width: Config.cornerRadius + 2 * root.ring + 3
            height: 2 * Config.cornerRadius + 2 * root.ring + 2
            clip: true
            Rectangle {
                x: 1
                y: -40
                width: Config.cornerRadius + root.ring + 40
                height: 2 * Config.cornerRadius + 2 * root.ring + 41
                color: "transparent"
                border.width: root.ring
                border.color: Theme.accent
                bottomLeftRadius: Config.cornerRadius + root.ring
            }
        }

        // swallow card clicks so they don't fall through to the catcher
        MouseArea {
            anchors.fill: parent
        }

        // the content keeps its final size and sits on the card's bottom edge, so it stays put while the
        // card rises; the card's top edge clips it
        Item {
            anchors.fill: parent
            clip: true

            Item {
                id: inner
                x: root.cardPadding
                y: card.height - root.cardHeight + root.cardPadding
                width: root.cardWidth - 2 * root.cardPadding
                height: root.cardHeight - 2 * root.cardPadding
                // fades in as the card rises
                opacity: Math.max(0, Math.min(1, (root.reveal - 0.15) / 0.25))
                focus: true
                Keys.onEscapePressed: root.close()
            }
        }
    }
}
