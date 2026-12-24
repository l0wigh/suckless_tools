import QtQuick
import Quickshell

// Content of a popout of the left bar, next to the module it belongs to. The card, which all of them
// share, is in PopoutLayer.qml. Hovering the module opens it and leaving both closes it, a click on the
// module keeps it open until there is a click anywhere else, or Escape (when X grants it the keyboard).
Scope {
    id: root

    property Item anchorItem
    property real cardWidth: 300
    property real cardHeight: 300
    readonly property real cardPadding: Config.popoutPadding
    property bool openOnHover: true

    default property alias content: inner.data
    readonly property Item host: inner

    // From when it opens until nothing is to be seen of it any more
    property bool visible: false
    // It is what the card shows, or is about to
    property bool shown: false
    property bool pinned: false

    property bool cardHovered: false
    readonly property bool anchorHovered: anchorItem?.hovered ?? false
    readonly property bool isHovered: cardHovered || anchorHovered

    readonly property var currentScreen: anchorItem?.QsWindow?.window?.screen ?? (Quickshell.screens.length ? Quickshell.screens[0] : null)
    property var layer: null
    // on the screen, as of when it has been opened
    property real anchorCenter: 0

    property Item _host: Item {
        id: inner
        // in the middle of the card, whatever size that has on its way
        anchors.centerIn: parent
        width: root.cardWidth - 2 * root.cardPadding
        height: root.cardHeight - 2 * root.cardPadding
        focus: true
        opacity: 0
        scale: .94 + .06 * opacity
        visible: opacity > 0
        enabled: root.shown
        Keys.onEscapePressed: root.close()
    }

    SequentialAnimation {
        id: fadeIn
        PauseAnimation { duration: 70 }
        NumberAnimation { target: inner; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
    }
    NumberAnimation {
        id: fadeOut
        target: inner
        property: "opacity"
        to: 0
        duration: 110
        onFinished: root.visible = false
    }

    Timer {
        id: openTimer
        interval: Popouts.hasActive ? 0 : 90
        onTriggered: if (root.openOnHover && root.anchorHovered) root.open()
    }
    Timer {
        id: closeTimer
        interval: 220
        onTriggered: if (!root.pinned && !root.isHovered) root.close()
    }

    onIsHoveredChanged: {
        if (isHovered)
            closeTimer.stop()
        else if (shown && !pinned)
            closeTimer.restart()
    }
    onAnchorHoveredChanged: {
        if (!openOnHover)
            return
        if (!anchorHovered)
            openTimer.stop()
        else if (Popouts.hasActive)
            open()
        else
            openTimer.restart()
    }

    function open() {
        const on = Popouts.layerOf(currentScreen)
        if (shown || !on || !anchorItem)
            return
        layer = on
        anchorCenter = anchorItem.mapToItem(null, 0, anchorItem.height / 2).y
        shown = true
        on.show(root)
        inner.forceActiveFocus()
        fadeOut.stop()
        fadeIn.restart()
        visible = true
        Popouts.register(root)
    }

    function close() {
        if (!shown)
            return
        shown = pinned = false
        openTimer.stop()
        closeTimer.stop()
        layer?.hide(root)
    }

    function toggle() {
        if (!shown) {
            pinned = true
            open()
        } else if (!pinned) {
            pinned = true
        } else {
            close()
        }
    }

    // The layer: another one has taken its place, or the card is gone
    function leave() {
        shown = pinned = cardHovered = false
        openTimer.stop()
        closeTimer.stop()
        fadeIn.stop()
        if (layer?.visible) {
            fadeOut.restart()
        } else {
            fadeOut.stop()
            inner.opacity = 0
            visible = false
        }
    }

    onVisibleChanged: if (!visible) Popouts.unregister(root)
}
