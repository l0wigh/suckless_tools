import QtQuick

// Trigger of the theme picker on the bottom bar: the straight-bar pill of the right bar's panel
// trigger, turned to lie along this bar (30x14, since the bar is 20px high). Hidden while the bar
// is idle, shown while the bar is hovered and kept while the popout is open. A click opens or
// closes ThemePopout; hovering does not open it.
Item {
    id: root

    // set by BottomBar.qml: true while the pointer is over the bar
    property bool revealed: false
    readonly property bool shown: revealed || hit.containsMouse || popout.visible

    implicitWidth: 30
    implicitHeight: 14

    // fade and pop live on this child: the root itself is never transformed, so the popout stays anchored to it
    Item {
        id: visuals
        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.6
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: popout.visible ? Theme.accent : (hit.containsMouse ? Qt.alpha(Theme.fg, 0.14) : "transparent")
            scale: hit.pressed ? 0.92 : 1

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

            // straight bar: the popout rises from this side
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 3
                radius: 1.5
                color: popout.visible ? Theme.bg : Theme.accent
            }
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            onClicked: popout.toggle()
        }
    }

    ThemePopout {
        id: popout
        anchorItem: root
    }
}
