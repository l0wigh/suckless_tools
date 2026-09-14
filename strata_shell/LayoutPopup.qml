import QtQuick
import Quickshell

Popout {
    id: root

    cardWidth: 240
    cardHeight: col.implicitHeight + 2 * cardPadding

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 16

        // En-tête du Popout
        Item {
            width: parent.width
            height: 24

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    text: ""
                    color: Theme.accent
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.cardIconSize + 2
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "Layouts"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardTitleSize
                    font.bold: true
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: (Wm.layouts[Wm.layoutIndex] ? Wm.layouts[Wm.layoutIndex].name : "")
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
        }

        // Grille des layouts (0 à 5)
        Grid {
            width: parent.width
            columns: 2
            spacing: 12

            Repeater {
                model: Wm.layouts.length

                Rectangle {
                    required property int index

                    width: (parent.width - parent.spacing) / 2
                    height: 44
                    radius: 10
                    color: index === Wm.layoutIndex ? Theme.accent : (mouseArea.containsMouse ? Theme.fg : Theme.surface)

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            text: Wm.layouts[index].glyph
                            color: index === Wm.layoutIndex ? Theme.bg : (mouseArea.containsMouse ? Theme.bg : Theme.fg)
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.cardIconSize
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: Wm.layouts[index].name
                            color: index === Wm.layoutIndex ? Theme.bg : (mouseArea.containsMouse ? Theme.bg : Theme.fg)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.cardTextSize
                            font.bold: index === Wm.layoutIndex
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Wm.changeFluoriteLayout(index)
                            root.close()
                        }
                    }
                }
            }
        }
    }
}
