import QtQuick
import Quickshell

// Right drawer opened by RightPanelTrigger. It slides out of the right bar over the desktop, full height
// between the frame bars, which it melts into (Blob.qml). A click outside or Escape closes it.
// Without a compositor (Sys.composited) the window is the card alone.
PopupWindow {
    id: root

    property Item anchorItem

    readonly property bool catcher: Sys.composited
    readonly property real panelWidth: Config.rightPanelWidth
    readonly property var currentScreen: anchorItem?.QsWindow?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)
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

    // desk area between the bars
    readonly property real deskLeft: Config.enableLeftBar ? Config.leftBarWidth : 0
    readonly property real deskRight: screenWidth - (Config.enableFrameBars ? Config.rightBarWidth : 0)
    readonly property real deskTop: Config.enableFrameBars ? Config.topBarHeight : 0
    readonly property real deskHeight: screenHeight - deskTop - (Config.enableFrameBars ? Config.bottomBarHeight : 0)

    readonly property real deskWidth: deskRight - deskLeft
    // the window covers the desk, the top and bottom bars and the outline of the right one
    readonly property real windowX: catcher ? deskLeft : deskRight - panelWidth
    readonly property real windowY: catcher ? 0 : deskTop
    readonly property real windowWidth: catcher ? deskWidth + Config.frameBorderWidth : panelWidth
    readonly property real windowHeight: catcher ? screenHeight : deskHeight

    // card x inside the window: resting on the right edge, hidden as far behind the bar as it would begin to bulge
    readonly property real restX: catcher ? deskWidth - panelWidth : 0
    readonly property real hiddenX: catcher ? deskWidth + Config.popoutSmoothing : panelWidth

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
        duration: Config.popoutDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Config.popoutCurve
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

    // click outside the card closes it
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Blob {
        anchors.fill: parent
        cardLeft: card.x
        cardTop: card.y
        cardRight: root.catcher ? root.deskWidth : root.windowWidth
        cardBottom: card.y + card.height
        deskLeft: Config.enableLeftBar ? 0 : -far
        deskTop: Config.enableFrameBars ? root.deskTop : -far
        deskRight: root.deskWidth
        deskBottom: Config.enableFrameBars ? root.deskTop + root.deskHeight : far
    }

    Item {
        id: card
        x: root.hiddenX
        y: root.catcher ? root.deskTop : 0
        width: root.panelWidth
        height: root.deskHeight
        focus: true
        Keys.onEscapePressed: root.close()

        // swallow clicks on the card so they don't reach the catcher
        MouseArea {
            anchors.fill: parent
        }

        // the modules, inset past the ring and the padding
        Item {
            anchors.fill: parent
            anchors.margins: Config.frameBorderWidth + Config.popoutPadding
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
