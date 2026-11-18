import QtQuick

// Small module-style pill on the right bar. The bar is only 20px wide, so the pill
// is narrower than the left modules. It stays hidden while the bar is idle, pops in
// while the bar is hovered and stays while the panel is open. Click toggles RightPanel.
Item {
    id: root

    // set by RightBar.qml: true while the pointer is over the bar
    property bool revealed: false
    readonly property bool shown: revealed || hit.containsMouse || drawer.visible

    implicitWidth: 14
    implicitHeight: 30

    // fade and pop live on this child: the root itself is never transformed,
    // so RightPanel can be anchored to it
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
            color: drawer.visible ? Theme.accent : (hit.containsMouse ? Qt.alpha(Theme.fg, 0.14) : "transparent")
            scale: hit.pressed ? 0.92 : 1

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

            // straight bar: the panel slides out from this side
            Rectangle {
                anchors.centerIn: parent
                width: 3
                height: 14
                radius: 1.5
                color: drawer.visible ? Theme.bg : Theme.accent
            }
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            onClicked: drawer.toggle()
        }
    }

    RightPanel {
        id: drawer
        anchorItem: root
    }
}
