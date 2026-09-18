//@ pragma UseQApplication
import QtQuick
import Quickshell

ShellRoot {
    id: root

    property bool ready: true

    function reloadBars() {
        ready = false
        reloadTimer.restart()
    }

    Timer {
        id: reloadTimer
        interval: 150
        repeat: false
        onTriggered: root.ready = true
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            root.reloadBars()
        }
    }

    Variants {
        model: (root.ready && Config.enableLeftBar) ? Quickshell.screens : []
        Bar {}
    }
    Variants {
        model: (root.ready && Config.enableTopBar) ? Quickshell.screens : []
        TopBar {}
    }
    Variants {
        model: (root.ready && Config.enableBottomBar) ? Quickshell.screens : []
        BottomBar {}
    }
    Variants {
        model: (root.ready && Config.enableRightBar) ? Quickshell.screens : []
        RightBar {}
    }
    Variants {
        model: root.ready ? Quickshell.screens : []
        Osd {}
    }
    Variants {
        model: Quickshell.screens
        ThemeTransition {}
    }
}
