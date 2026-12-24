import QtQuick

// The background of the popouts: a card which melts into the bars it gets close to, see shaders/blob.frag.
// Everything is in the coordinates of the parent.
Item {
    id: root

    // The card
    property real cardLeft: 0
    property real cardTop: 0
    property real cardRight: 0
    property real cardBottom: 0

    // The area between the bars. Sides without one are far away
    property real deskLeft: -far
    property real deskTop: -far
    property real deskRight: far
    property real deskBottom: far
    readonly property real far: 20000

    // a side touching a bar goes on below it, for its round corners not to be seen
    function reach(gap) {
        return gap < Config.popoutCornerRadius ? 2 * (Config.popoutCornerRadius - gap) + Config.popoutSmoothing : 0
    }

    // Without a compositor there is nothing to see through: the window is the card
    readonly property bool plain: !Sys.composited || shader.status === ShaderEffect.Error

    ShaderEffect {
        id: shader
        anchors.fill: parent
        visible: !root.plain

        // the uniforms
        readonly property real radius: Config.popoutCornerRadius
        readonly property real smoothing: Config.popoutSmoothing
        readonly property real ring: Config.frameBorderWidth
        readonly property real deskRadius: Config.enableFrameBars ? Config.cornerRadius : 0
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector2d origin: Qt.vector2d(root.x, root.y)
        readonly property vector4d box: Qt.vector4d(root.cardLeft - root.reach(root.cardLeft - root.deskLeft),
                                                    root.cardTop - root.reach(root.cardTop - root.deskTop),
                                                    root.cardRight + root.reach(root.deskRight - root.cardRight),
                                                    root.cardBottom + root.reach(root.deskBottom - root.cardBottom))
        readonly property vector4d desk: Qt.vector4d(root.deskLeft, root.deskTop, root.deskRight, root.deskBottom)
        readonly property color fill: Theme.bg
        readonly property color line: Theme.accent

        fragmentShader: Qt.resolvedUrl("shaders/blob.frag.qsb")
    }

    // Also if the shader can't be loaded, which is said in the log: shaders/blob.frag tells how to compile it
    Rectangle {
        visible: root.plain
        x: root.cardLeft - root.x
        y: root.cardTop - root.y
        width: Math.max(0, root.cardRight - root.cardLeft)
        height: Math.max(0, root.cardBottom - root.cardTop)
        color: Theme.bg
        border.width: Config.frameBorderWidth
        border.color: Theme.accent
    }
}
