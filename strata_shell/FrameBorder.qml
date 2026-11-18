import QtQuick

// Accent outline on the desktop side of the frame (Config.frameBorderWidth).
//
// Every bar window hosts one of these. Each instance draws the same screen-sized
// rounded ring, shifted into its own window's coordinates; the window clips what
// falls outside it, so the bar windows together draw one continuous outline on
// the inner edge of the shell. The host position comes from the window itself,
// because quickshell places the bar windows relative to each other's struts.
Rectangle {
    id: root

    property var screen: null

    readonly property real bw: Config.frameBorderWidth
    // Outer radius of the ring: the desktop corner radius plus the border width
    readonly property real ringRadius: Config.cornerRadius + bw

    readonly property bool hasLeft: Config.enableLeftBar
    readonly property bool hasFrame: Config.enableFrameBars

    readonly property real screenWidth: screen?.width ?? 0
    readonly property real screenHeight: screen?.height ?? 0

    // Desktop area enclosed by the bars, in screen-relative coordinates
    readonly property real deskLeft: hasLeft ? Config.leftBarWidth : 0
    readonly property real deskTop: hasFrame ? Config.topBarHeight : 0
    readonly property real deskRight: hasFrame ? screenWidth - Config.rightBarWidth : screenWidth
    readonly property real deskBottom: hasFrame ? screenHeight - Config.bottomBarHeight : screenHeight

    // Host window position, screen-relative
    readonly property real hostX: (Window.window?.x ?? 0) - (screen?.x ?? 0)
    readonly property real hostY: (Window.window?.y ?? 0) - (screen?.y ?? 0)

    x: deskLeft - bw - hostX
    y: deskTop - bw - hostY
    width: deskRight - deskLeft + 2 * bw
    height: deskBottom - deskTop + 2 * bw

    color: "transparent"
    border.width: bw
    border.color: Theme.accent
    visible: bw > 0

    // A corner is rounded only where both of its bars exist, like the fillets
    topLeftRadius: (hasLeft && hasFrame) ? ringRadius : 0
    topRightRadius: hasFrame ? ringRadius : 0
    bottomRightRadius: hasFrame ? ringRadius : 0
    bottomLeftRadius: (hasLeft && hasFrame) ? ringRadius : 0
}
