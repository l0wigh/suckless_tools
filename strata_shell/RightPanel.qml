import QtQuick
import QtQuick.Shapes
import Quickshell

// Right drawer opened by RightPanelTrigger. It slides out of the right bar over the
// desktop, full height between the frame bars. Where it meets the top and bottom bars
// it takes the popouts' junctions, mirrored (its free side is the left one): inverted
// concave fillets, accent arcs that join the frame ring, and the accent outline on the
// free side. A click outside or Escape closes it. Without a compositor (Sys.composited)
// the window is card-only: rounded, no junctions.
PopupWindow {
    id: root

    property Item anchorItem

    readonly property bool catcher: Sys.composited
    readonly property real panelWidth: Config.rightPanelWidth
    readonly property var currentScreen: root.screen ?? anchorItem?.Window?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)
    readonly property real screenWidth: currentScreen ? currentScreen.width : 1920
    readonly property real screenHeight: currentScreen ? currentScreen.height : 1080

    // the modules are spread around the whole height (space-around): the same room between
    // them, and half of it above the first and below the last. When they do not fit, the gap
    // stays at minGap and the list scrolls.
    readonly property real minGap: 12
    readonly property real maxSlot: 60
    readonly property real stackHeight: weather.implicitHeight + sun.implicitHeight +
        system.implicitHeight + thermal.implicitHeight + network.implicitHeight + bluetooth.implicitHeight
    readonly property real freeSpace: flick.height - stackHeight
    readonly property real moduleSlot: Math.min(maxSlot, freeSpace / modules.children.length)
    readonly property real moduleGap: freeSpace >= 0 ? moduleSlot : minGap
    readonly property real moduleEdge: freeSpace >= 0 ? moduleSlot / 2 : 0

    // frame outline width (0 = off); the card overlaps the frame ring like the popouts do
    readonly property int ring: Config.frameBorderWidth

    // desk area between the bars
    readonly property real deskLeft: Config.enableLeftBar ? Config.leftBarWidth : 0
    readonly property real deskRight: screenWidth - (Config.enableFrameBars ? Config.rightBarWidth : 0)
    readonly property real deskTop: Config.enableFrameBars ? Config.topBarHeight : 0
    readonly property real deskHeight: screenHeight - deskTop - (Config.enableFrameBars ? Config.bottomBarHeight : 0)

    // window: catcher covers the desk plus the ring on the right, card-only is the card alone
    readonly property real windowX: catcher ? deskLeft : deskRight - panelWidth
    readonly property real windowY: catcher ? 0 : deskTop
    readonly property real windowWidth: catcher ? deskRight + ring - deskLeft : panelWidth
    readonly property real windowHeight: catcher ? screenHeight : deskHeight

    // catcher: the card overlaps the ring at the top and bottom
    readonly property real cardY: catcher ? deskTop - ring : 0
    readonly property real cardHeight: catcher ? deskHeight + 2 * ring : deskHeight

    // card x inside the window: resting on the right edge, hidden past it (behind the bar)
    readonly property real restX: windowWidth - panelWidth
    readonly property real hiddenX: windowWidth

    // trigger position, captured in open() so the window follows the current layout
    property real ax: 0
    property real ay: 0

    // offsets are relative to the trigger; the right bar's window starts at screenWidth - rightBarImplicitWidth
    anchor.item: anchorItem
    anchor.rect.x: windowX - (screenWidth - Config.rightBarImplicitWidth) - ax
    anchor.rect.y: windowY - ay

    implicitWidth: windowWidth
    implicitHeight: windowHeight

    visible: false
    color: "transparent"

    function open() {
        if (exitAnim.running)
            exitAnim.stop()
        if (!visible) {
            const p = anchorItem.mapToItem(null, 0, 0)
            ax = p.x
            ay = p.y
            card.x = hiddenX
            visible = true
            Popouts.register(root)
            card.forceActiveFocus()
        }
        enterAnim.restart()
    }

    function close() {
        if (!visible || exitAnim.running)
            return
        enterAnim.stop()
        exitAnim.restart()
    }

    function toggle() {
        if (visible && !exitAnim.running)
            close()
        else
            open()
    }

    onVisibleChanged: {
        if (!visible)
            Popouts.unregister(root)
    }

    NumberAnimation {
        id: enterAnim
        target: card
        property: "x"
        to: root.restX
        duration: Config.animDuration
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: exitAnim
        target: card
        property: "x"
        to: root.hiddenX
        duration: Config.animDuration
        easing.type: Easing.OutCubic
        onFinished: root.visible = false
    }

    // click outside the card closes it (only reachable with the catcher)
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        id: card
        x: root.hiddenX
        y: root.cardY
        width: root.panelWidth
        height: root.cardHeight
        // the accent only shows as the free-side outline (and the whole outline when card-only)
        color: root.ring > 0 ? Theme.accent : "transparent"
        topLeftRadius: root.catcher ? 0 : Config.popoutCornerRadius
        bottomLeftRadius: root.catcher ? 0 : Config.popoutCornerRadius
        topRightRadius: root.catcher ? 0 : Config.popoutCornerRadius
        bottomRightRadius: root.catcher ? 0 : Config.popoutCornerRadius
        focus: true
        Keys.onEscapePressed: root.close()

        // bg fill, inset by the ring on the free side (and on every side when card-only)
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: root.ring
            anchors.topMargin: root.catcher ? 0 : root.ring
            anchors.bottomMargin: root.catcher ? 0 : root.ring
            anchors.rightMargin: root.catcher ? 0 : root.ring
            color: Theme.bg
            topLeftRadius: Math.max(0, card.topLeftRadius - root.ring)
            bottomLeftRadius: Math.max(0, card.bottomLeftRadius - root.ring)
            topRightRadius: Math.max(0, card.topRightRadius - root.ring)
            bottomRightRadius: Math.max(0, card.bottomRightRadius - root.ring)
        }

        // inverted concave fillets joining the top and bottom bars, on the free side
        Shape {
            visible: root.catcher
            anchors.right: parent.left
            anchors.top: parent.top
            width: Config.popoutCornerRadius
            height: Config.popoutCornerRadius
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Theme.bg
                strokeColor: "transparent"
                startX: 0
                startY: 0
                PathLine { x: Config.popoutCornerRadius; y: 0 }
                PathLine { x: Config.popoutCornerRadius; y: Config.popoutCornerRadius }
                PathArc {
                    x: 0
                    y: 0
                    radiusX: Config.popoutCornerRadius
                    radiusY: Config.popoutCornerRadius
                    direction: PathArc.Counterclockwise
                }
            }
        }
        Shape {
            visible: root.catcher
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

        // the free-side outline stops where the junction arcs start
        Rectangle {
            visible: root.catcher
            x: 0
            y: 0
            width: root.ring
            height: Config.cornerRadius + root.ring
            color: Theme.bg
        }
        Rectangle {
            visible: root.catcher
            x: 0
            y: card.height - Config.cornerRadius - root.ring
            width: root.ring
            height: Config.cornerRadius + root.ring
            color: Theme.bg
        }

        // accent arcs joining the free-side outline to the frame ring at the top and bottom
        Item {
            visible: root.catcher
            x: -(Config.cornerRadius + root.ring + 2)
            y: 0
            width: Config.cornerRadius + 2 * root.ring + 3
            height: 2 * Config.cornerRadius + 2 * root.ring + 2
            clip: true
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 1
                y: 0
                width: Config.cornerRadius + root.ring + 40
                height: 2 * Config.cornerRadius + 2 * root.ring + 40
                color: "transparent"
                border.width: root.ring
                border.color: Theme.accent
                topRightRadius: Config.cornerRadius + root.ring
            }
        }
        Item {
            visible: root.catcher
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

        // swallow clicks on the card so they don't reach the catcher
        MouseArea {
            anchors.fill: parent
        }

        // the modules, inset past the ring and the padding
        Item {
            anchors.fill: parent
            anchors.leftMargin: root.ring + Config.popoutPadding
            anchors.topMargin: root.ring + Config.popoutPadding
            anchors.bottomMargin: root.ring + Config.popoutPadding
            anchors.rightMargin: (root.catcher ? 0 : root.ring) + Config.popoutPadding
            // the modules fade in as the panel slides out, and are gone when it is hidden
            opacity: Math.max(0, Math.min(1, 1 - (card.x - root.restX) / root.panelWidth))

            Flickable {
                id: flick
                anchors.fill: parent
                clip: true
                contentWidth: width
                contentHeight: modules.y + modules.height + root.moduleEdge
                // only scrolls when the modules do not fit, so a short screen never cuts them
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: modules
                    width: flick.width
                    y: root.moduleEdge
                    spacing: root.moduleGap

                    PanelWeather { id: weather; width: parent.width }
                    PanelSun { id: sun; width: parent.width; sunrise: weather.sunrise; sunset: weather.sunset }
                    PanelSystem { id: system; width: parent.width }
                    PanelThermal { id: thermal; width: parent.width }
                    PanelNetwork { id: network; width: parent.width }
                    PanelBluetooth { id: bluetooth; width: parent.width }
                }
            }
        }
    }
}
