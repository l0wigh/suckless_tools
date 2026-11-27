import QtQuick
import Quickshell
import Quickshell.Io

// Theme picker, opened from the trigger on the bottom bar. One tile per theme file in
// scripts/themes: the wallpaper that theme sets (the feh line of its script), its name under it,
// and an accent outline on the active theme. A click closes the popout, then runs
// scripts/fluorite_theme.sh with the name, the same call as its dmenu.
BottomPopout {
    id: root

    readonly property int columns: 6
    readonly property int tileWidth: 112
    readonly property int imageHeight: 70
    readonly property int labelHeight: 18
    readonly property int tileGap: 8

    property var themes: []      // { name, key, bg, wallpaper, active }
    property bool showImages: false
    property string pending: ""  // theme chosen, applied once the popout has left the screen

    readonly property int rows: Math.max(1, Math.ceil(themes.length / columns))

    cardWidth: columns * tileWidth + (columns - 1) * tileGap + 2 * cardPadding
    cardHeight: rows * (imageHeight + labelHeight) + (rows - 1) * tileGap + 2 * cardPadding

    // the list is read again on each opening (the active theme may have changed outside the shell);
    // the wallpapers are decoded from the first opening on, not at shell start
    onVisibleChanged: {
        if (visible) {
            showImages = true
            refresh()
        } else if (pending !== "") {
            themeTimer.restart()
        }
    }

    function apply(name) {
        pending = name
        close()
    }

    function refresh() {
        if (!listProc.running)
            listProc.running = true
    }

    // one line per theme file, "name key wallpaper", then "current key" from ~/.Xresources.
    // The key is the nine colours a theme script writes (c0-c7 and pr), so no two themes match by accident.
    function parseThemes(t) {
        let currentKey = ""
        const list = []
        t.split("\n").forEach(line => {
            const p = line.trim().split(/\s+/)
            if (p[0] === "current" && p.length === 2)
                currentKey = p[1].toLowerCase()
            else if (p.length === 3 && p[1].indexOf("#") === 0)
                list.push({
                    name: p[0],
                    key: p[1].toLowerCase(),
                    bg: p[1].substring(0, 7),
                    wallpaper: "file://" + p[2]
                })
        })
        list.sort((a, b) => a.name.localeCompare(b.name))
        list.forEach(e => {
            e.active = e.key === currentKey
        })
        // only swap the model when the content changed
        if (JSON.stringify(list) !== JSON.stringify(root.themes))
            root.themes = list
    }

    // every theme file in scripts/themes, with the colours and wallpaper its script sets
    Process {
        id: listProc
        command: ["sh", "-c", "cd $HOME/tools/suckless_tools/scripts/themes && for f in *.sh; do echo $(basename $f .sh) $(grep -oE '#define (c[0-7]|pr) #[0-9a-fA-F]{6}' $f | awk '{print $3}' | paste -sd '') $(grep -m1 -oE 'feh --bg-fill [^ ]+' $f | awk '{print $3}' | sed s:^~:$HOME:); done; echo current $(grep -oE '#define (c[0-7]|pr) #[0-9a-fA-F]{6}' $HOME/.Xresources | awk '{print $3}' | paste -sd '')"]
        stdout: StdioCollector {
            onStreamFinished: root.parseThemes(text)
        }
    }

    // the screenshot taken by fluorite_theme.sh must not catch the popout, so the script waits for it to leave
    Timer {
        id: themeTimer
        interval: 150
        onTriggered: {
            Quickshell.execDetached([Quickshell.env("HOME") + "/tools/suckless_tools/scripts/fluorite_theme.sh", root.pending])
            root.pending = ""
        }
    }

    Component.onCompleted: refresh()

    Grid {
        columns: root.columns
        spacing: root.tileGap

        Repeater {
            model: root.themes

            delegate: Item {
                id: tile
                required property var modelData
                width: root.tileWidth
                height: root.imageHeight + root.labelHeight

                // the theme's background colour shows until its wallpaper is decoded, or if the file is missing
                Rectangle {
                    width: parent.width
                    height: root.imageHeight
                    radius: 6
                    color: tile.modelData.bg

                    Image {
                        anchors.fill: parent
                        source: root.showImages ? tile.modelData.wallpaper : ""
                        sourceSize: Qt.size(2 * root.tileWidth, 2 * root.imageHeight)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                // accent outline on the active theme and under the pointer
                Rectangle {
                    width: parent.width
                    height: root.imageHeight
                    radius: 6
                    color: "transparent"
                    border.width: (tile.modelData.active || mouse.containsMouse) ? 2 : 0
                    border.color: tile.modelData.active ? Theme.accent : Qt.alpha(Theme.accent, 0.6)
                }

                Text {
                    y: root.imageHeight + 3
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: tile.modelData.name
                    color: tile.modelData.active ? Theme.accent : Qt.alpha(Theme.fg, 0.7)
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: tile.modelData.active
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.apply(tile.modelData.name)
                }
            }
        }
    }
}
