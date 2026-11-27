import QtQuick

// The look shared by every module of the right panel: a softly filled card with a hairline border.
Rectangle {
    radius: Config.rightPanelRadius
    color: Qt.alpha(Theme.fg, 0.05)
    border.width: 1
    border.color: Qt.alpha(Theme.fg, 0.08)
}
