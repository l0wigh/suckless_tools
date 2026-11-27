import QtQuick

// Module title: a Nerd Font icon, then a sentence-case label in the panel font.
Item {
    id: root

    property string icon: ""
    property string title: ""

    implicitWidth: ic.implicitWidth + 7 + lbl.implicitWidth
    implicitHeight: 16

    Text {
        id: ic
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: Theme.accent
        font.family: Theme.iconFontFamily
        font.pixelSize: 14
    }
    Text {
        id: lbl
        x: ic.implicitWidth + 7
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        color: Qt.alpha(Theme.fg, 0.85)
        font.family: Config.rightPanelFontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
}
