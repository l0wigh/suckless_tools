import QtQuick
import Quickshell

// Shared shell for the popups of the bottom bar: the counterpart of Popout.qml on the bottom edge.
// The card rises from the bar, slides out of its top edge and is centred on its anchor, kept clear
// of the left and right bars. It opens and closes on click only: a click on the anchor toggles it,
// a click outside closes it, and hovering does nothing. Without a compositor (Sys.composited) the window is
// the card alone.
PopupWindow {
    id: root

    property Item anchorItem
    property real cardWidth: 300
    property real cardHeight: 300
    readonly property real cardPadding: Config.popoutPadding
    // gap kept between the card and the left or right bar
    readonly property real deskMargin: Math.max(12, Config.popoutSmoothing + 4)

    readonly property bool catcher: Sys.composited

    default property alias content: inner.data

    visible: false
    color: "transparent"

    // 0 = hidden, 1 = fully out; the card's height is cardHeight * reveal, so it keeps its binding to cardHeight
    property real reveal: 0
    property bool closing: false

    readonly property var currentScreen: anchorItem?.QsWindow?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)
    readonly property real screenWidth: currentScreen ? currentScreen.width : 1920
    readonly property real screenHeight: currentScreen ? currentScreen.height : 1080

    // the desk: between the left bar and the right bar, and between the top and bottom bars
    readonly property real deskLeft: Config.enableLeftBar ? Config.leftBarWidth : 0
    readonly property real deskRight: screenWidth - (Config.enableFrameBars ? Config.rightBarWidth : 0)
    readonly property real deskTop: Config.enableFrameBars ? Config.topBarHeight : 0
    readonly property real deskBottom: screenHeight - (Config.enableFrameBars ? Config.bottomBarHeight : 0)

    // the window covers the desk and the strip of the bottom bar, so a click there closes the popout, but not the side bars
    readonly property real windowWidth: catcher ? deskRight - deskLeft : cardWidth
    readonly property real windowHeight: catcher ? screenHeight - deskTop : cardHeight
    // the card's bottom edge in the window's coordinates: the top edge of the bottom bar
    readonly property real cardBottom: catcher ? deskBottom - deskTop : cardHeight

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
            reveal = catcher ? 0 : 1
            jelly.reset()
            visible = true
            Popouts.register(root)
        }
        closing = false
        exitAnim.stop()
        if (catcher)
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
        duration: Config.popoutDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Config.popoutCurve
    }

    Jelly {
        id: jelly
        size: Math.max(root.cardWidth, root.cardHeight)
        followY: root.reveal * root.cardHeight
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

    // a click outside the card closes it
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Blob {
        anchors.fill: parent
        cardLeft: card.x
        cardTop: card.y
        cardRight: card.x + card.width
        cardBottom: root.cardBottom
        deskLeft: Config.enableLeftBar ? 0 : -far
        deskTop: Config.enableFrameBars ? 0 : -far
        deskRight: Config.enableFrameBars ? root.windowWidth : far
        deskBottom: root.deskBottom - root.deskTop
    }

    Item {
        id: card

        // rises from the bottom bar, starting as far behind it as it would begin to bulge.
        // Its x is clamped inside the desk, clear of the side bars
        readonly property real smooth: Config.popoutSmoothing
        readonly property real sx: 1 / (1 + jelly.stretch)
        x: !root.catcher ? 0 : Math.max(root.deskMargin, Math.min(root.windowWidth - root.cardWidth - root.deskMargin, root.anchorCentreX - root.cardWidth / 2)) + root.cardWidth * (1 - sx) / 2
        width: root.cardWidth * sx
        height: (root.reveal * (root.cardHeight + smooth) - smooth) * (1 + jelly.stretch)
        y: root.cardBottom - height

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
                x: (card.width - width) / 2
                y: card.height - root.cardHeight + root.cardPadding
                width: root.cardWidth - 2 * root.cardPadding
                height: root.cardHeight - 2 * root.cardPadding
                // goes along with the card being stretched
                transform: Scale { origin.x: inner.width / 2; origin.y: inner.height; xScale: card.sx; yScale: 1 / card.sx }
                // fades in as the card rises
                opacity: Math.max(0, Math.min(1, (root.reveal - 0.15) / 0.25))
                focus: true
                Keys.onEscapePressed: root.close()
            }
        }
    }
}
