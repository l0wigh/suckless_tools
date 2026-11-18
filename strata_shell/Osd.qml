import QtQuick
import Quickshell
import Quickshell.X11
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Mpris

XPanelWindow {
    id: root
    property var modelData
    screen: modelData

    anchors {
        bottom: true
    }
    margins {
        bottom: Wm.activeWindowFullscreen ? 32 : ((Config.enableFrameBars ? Config.bottomBarHeight : 0) + 24)
    }

    implicitWidth: 300
    implicitHeight: root.targetHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    visible: false

    property bool closing: false
    property var currentNotif: null
    property bool osdMuted: false
    property string osdLabel: "Volume"
    property string osdSubText: ""
    property bool hasProgressBar: true
    property color osdIconColor: Theme.accent
    property string osdImage: ""
    property string osdIcon: "󰕾"
    property int osdValue: 0
    readonly property bool hasArt: root.osdImage !== ""
    readonly property int targetHeight: (root.hasProgressBar || root.osdSubText !== "" || root.hasArt) ? 60 : 48

    // ==========================================
    // Animations
    // ==========================================

    Timer {
        id: hideTimer
        interval: 2800
        onTriggered: root.hideOsd()
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: pill; property: "opacity"
            from: 0; to: 1
            duration: Config.animDuration
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pill; property: "scale"
            from: 0.88; to: 1.0
            duration: Config.animDuration + 80
            easing { type: Easing.OutBack; overshoot: 1.2 }
        }
    }

    ParallelAnimation {
        id: exitAnim
        NumberAnimation {
            target: pill; property: "opacity"
            to: 0
            duration: Config.animDuration - 50
            easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: pill; property: "scale"
            to: 0.92
            duration: Config.animDuration - 50
            easing.type: Easing.InCubic
        }
        onFinished: {
            if (!root.closing) return   // race-condition guard
            root.visible = false
            root.closing = false
        }
    }

    // ==========================================
    // Show / Hide logic
    // ==========================================

    function showOsd(icon, val, label, isMuted, subText, showBar, iconColor, durationMs, imageUrl, notifItem) {
        root.currentNotif = notifItem ?? null
        root.osdIcon = icon
        root.osdValue = val ?? 0
        root.osdLabel = label
        root.osdMuted = isMuted ?? false
        root.osdSubText = subText ?? ""
        root.hasProgressBar = showBar !== undefined ? showBar : true
        root.osdIconColor = iconColor ? iconColor : (root.osdMuted ? Theme.red : Theme.accent)
        root.osdImage = imageUrl ?? ""

        hideTimer.interval = durationMs ?? 2800
        hideTimer.restart()

        if (!root.visible || root.closing) {
            root.closing = false
            exitAnim.stop()
            pill.opacity = 0
            pill.scale = 0.88
            root.visible = true
            enterAnim.restart()
        }
    }

    function hideOsd() {
        if (!root.visible || root.closing) return
        root.closing = true
        enterAnim.stop()
        exitAnim.restart()
    }

    // ==========================================
    // PulseAudio Volume watcher
    // ==========================================
    property int _lastVol: -1
    property bool _lastMuted: false
    property bool _initDone: false

    Process {
        id: volProc
        command: ["sh", "-c", "LC_ALL=C pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null; LC_ALL=C pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines.length >= 2) {
                    const isMuted = lines[0].toLowerCase().indexOf("yes") !== -1
                    const m = lines[1].match(/(\d+)%/)
                    if (m) {
                        const v = parseInt(m[1])
                        if (root._initDone && (v !== root._lastVol || isMuted !== root._lastMuted)) {
                            if (Date.now() > Sys.suppressVolumeUntil) {
                                const icon = isMuted ? "󰝟" : v < 25 ? "󰕿" : v < 65 ? "󰖀" : "󰕾"
                                root.showOsd(icon, v, isMuted ? "Muted" : "Volume", isMuted)
                            }
                        }
                        root._lastVol = v
                        root._lastMuted = isMuted
                        root._initDone = true
                    }
                }
            }
        }
    }

    Timer {
        id: pollVolTimer
        interval: 60
        onTriggered: {
            volProc.running = false
            volProc.running = true
        }
    }

    Process {
        id: subProc
        command: ["sh", "-c", "LC_ALL=C pactl subscribe"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("sink") !== -1 || line.indexOf("destination") !== -1)
                    pollVolTimer.restart()
            }
        }
    }

    // ==========================================
    // Backlight watcher
    // ==========================================
    property int _lastBri: -1
    property bool _briInitDone: false

    Process {
        id: briProc
        command: ["sh", "-c", "brightnessctl -m -c backlight 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",")
                if (parts.length >= 4) {
                    const m = parts[3].match(/(\d+)%/)
                    if (m) {
                        const v = parseInt(m[1])
                        if (root._briInitDone && v !== root._lastBri && Date.now() > Sys.suppressBrightnessUntil) {
                            const icon = v < 30 ? "󰃞" : v < 70 ? "󰃟" : "󰃠"
                            root.showOsd(icon, v, "Brightness", false)
                        }
                        root._lastBri = v
                        root._briInitDone = true
                    }
                }
            }
        }
    }

    Timer {
        id: pollBriTimer
        interval: 50
        onTriggered: {
            briProc.running = false
            briProc.running = true
        }
    }

    Process {
        id: briSubProc
        command: ["sh", "-c", "udevadm monitor -s backlight -u"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("backlight") !== -1)
                    pollBriTimer.restart()
            }
        }
    }

    // ==========================================
    // Wi-Fi watcher
    // ==========================================
    property bool _wifiBlocked: false
    property string _wifiState: ""
    property string _wifiSsid: ""
    property bool _wifiInitDone: false

    Process {
        id: wifiProc
        command: ["sh", "-c",
            "blocked=$(rfkill list wifi 2>/dev/null | grep -q 'blocked: yes' && echo 1 || echo 0); " +
            "st=$(wpa_cli status 2>/dev/null); " +
            "state=$(echo \"$st\" | awk -F= '/^wpa_state=/{print $2}'); " +
            "ssid=$(echo \"$st\" | awk -F= '/^ssid=/{print $2}'); " +
            "echo \"$blocked|$state|$ssid\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|")
                if (parts.length >= 3) {
                    const blocked = parts[0] === "1"
                    const state = parts[1]
                    const ssid = parts.slice(2).join("|")

                    if (root._wifiInitDone) {
                        if (blocked !== root._wifiBlocked) {
                            if (blocked) {
                                root.showOsd("󰤮", 0, "Wi-Fi Disabled", true, "", false, Theme.red)
                            } else if (state === "COMPLETED" && ssid !== "") {
                                root.showOsd("󰤨", 0, ssid, false, "Wi-Fi Connected", false, Theme.accent)
                            } else {
                                root.showOsd("󰤭", 0, "Wi-Fi Enabled", false, "", false, Theme.disabled)
                            }
                        } else if (state !== root._wifiState || ssid !== root._wifiSsid) {
                            if (state === "COMPLETED" && ssid !== "") {
                                root.showOsd("󰤨", 0, ssid, false, "Wi-Fi Connected", false, Theme.accent)
                            } else if (root._wifiState === "COMPLETED" && state !== "COMPLETED") {
                                root.showOsd("󰤭", 0, "Wi-Fi Disconnected", false, "", false, Theme.disabled)
                            }
                        }
                    }

                    root._wifiBlocked = blocked
                    root._wifiState = state
                    root._wifiSsid = ssid
                    root._wifiInitDone = true
                }
            }
        }
    }

    Timer {
        id: pollWifiTimer
        interval: 100
        onTriggered: {
            wifiProc.running = false
            wifiProc.running = true
        }
    }

    Process {
        id: wifiSubProc
        command: ["sh", "-c", "trap 'kill 0' EXIT; rfkill event 2>/dev/null & tail -f /dev/null | wpa_cli 2>/dev/null"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                pollWifiTimer.restart()
            }
        }
    }

    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: pollWifiTimer.restart()
    }

    // ==========================================
    // Battery watcher
    // ==========================================
    property bool _batInitDone: false
    property bool _batLowWarned: false
    property bool _batHighWarned: false
    property bool _lastCharging: false

    Connections {
        target: Sys
        function onBatteryChanged() {
            root.checkBattery()
        }
        function onBatteryChargingChanged() {
            root.checkBattery()
        }
    }

    function checkBattery() {
        if (!Sys.hasBattery || Sys.battery <= 0) return

        if (!root._batInitDone) {
            root._batLowWarned = Sys.battery <= 30
            root._batHighWarned = Sys.battery >= 80
            root._lastCharging = Sys.batteryCharging
            root._batInitDone = true
            return
        }

        const pct = Math.round(Sys.battery)

        if (Sys.batteryCharging !== root._lastCharging) {
            root._lastCharging = Sys.batteryCharging
            const icon = Sys.batteryIcon
            const label = Sys.batteryCharging ? "Charging" : "Discharging"
            const color = Sys.batteryCharging ? Theme.green : Theme.accent
            root.showOsd(icon, pct, label, false, "", true, color)
        }

        if (!Sys.batteryCharging && pct <= 30) {
            if (!root._batLowWarned) {
                root._batLowWarned = true
                root.showOsd("󰂃", pct, "Battery Low", false, "", true, Theme.red)
            }
        } else if (pct > 35 || Sys.batteryCharging) {
            root._batLowWarned = false
        }

        if (Sys.batteryCharging && pct >= 80) {
            if (!root._batHighWarned) {
                root._batHighWarned = true
                root.showOsd("󰂅", pct, "Battery Charged", false, "", true, Theme.green)
            }
        } else if (pct < 75 || !Sys.batteryCharging) {
            root._batHighWarned = false
        }
    }

    // ==========================================
    // Notifications watcher
    // ==========================================
    Connections {
        target: Notifs
        function onNotificationArrived(item) {
            if (!item || Sys.dndOn) return

            const isCrit = item.urgency === NotificationUrgency.Critical
            const icon = isCrit ? "󰵚" : "󰂚"
            const color = isCrit ? Theme.red : Theme.accent

            let bodyText = (item.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
            if (bodyText.length > 45)
                bodyText = bodyText.slice(0, 42) + "…"

            let titleText = (item.summary || item.appName || "Notification").trim()
            if (titleText.length > 30)
                titleText = titleText.slice(0, 27) + "…"

            root.showOsd(icon, 0, titleText, isCrit, bodyText, false, color, 3500, "", item)
        }
    }

    // ==========================================
    // Media track change watcher
    // ==========================================
    readonly property var activePlayer: {
        const ps = Mpris.players.values
        for (let i = 0; i < ps.length; i++)
            if (ps[i].playbackState === MprisPlaybackState.Playing)
                return ps[i]
        return null
    }

    property string _lastTrackKey: ""
    property bool _mediaInitDone: false

    Connections {
        target: root.activePlayer
        function onTrackTitleChanged() {
            root.checkTrackChange()
        }
        function onPlaybackStateChanged() {
            root.checkTrackChange()
        }
        function onTrackArtUrlChanged() {
            if (root.activePlayer && root.activePlayer.trackArtUrl) {
                root.osdImage = root.activePlayer.trackArtUrl
            }
            root.checkTrackChange()
        }
    }

    onActivePlayerChanged: checkTrackChange()

    function checkTrackChange() {
        const p = root.activePlayer
        if (!p || p.playbackState !== MprisPlaybackState.Playing) return
        const title = (p.trackTitle || "").trim()
        if (!title) return

        let artist = ""
        if (p.trackArtists && p.trackArtists.length > 0)
            artist = Array.isArray(p.trackArtists) ? p.trackArtists.join(", ") : String(p.trackArtists)
        else if (p.trackAlbum)
            artist = p.trackAlbum

        const key = title + " - " + artist

        if (!root._mediaInitDone) {
            root._lastTrackKey = key
            root._mediaInitDone = true
            return
        }

        if (key !== root._lastTrackKey || (p.trackArtUrl && root.osdImage !== p.trackArtUrl)) {
            root._lastTrackKey = key
            const art = p.trackArtUrl || ""
            root.showOsd("󰝚", 0, title, false, artist, false, Theme.magenta, 3500, art)
        }
    }

    Component.onCompleted: {
        volProc.running = true
        briProc.running = true
        wifiProc.running = true
    }

    // ==========================================
    // Visual: Floating pill
    // ==========================================

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: Config.popoutCornerRadius
        color: Theme.bg
        border.width: 1.5
        border.color: root.osdIconColor
        opacity: 0
        scale: 0.88

        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on border.color { ColorAnimation { duration: 250 } }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.currentNotif ? Qt.PointingHandCursor : Qt.ArrowCursor
            onEntered: {
                if (root.currentNotif) hideTimer.stop()
            }
            onExited: {
                if (root.currentNotif) hideTimer.restart()
            }
            onClicked: {
                if (root.currentNotif) {
                    Notifs.invokeDefault(root.currentNotif)
                    root.currentNotif = null
                }
                root.hideOsd()
            }
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            // Icon or album art
            Item {
                id: iconBox
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: root.hasArt ? 36 : 24
                height: root.hasArt ? 36 : 24

                Text {
                    anchors.centerIn: parent
                    visible: !root.hasArt || artImage.status !== Image.Ready
                    text: root.osdIcon
                    color: root.osdIconColor
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.cardIconSize + 1
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    clip: true
                    color: Qt.alpha(Theme.fg, 0.08)
                    visible: root.hasArt && artImage.status === Image.Ready

                    Image {
                        id: artImage
                        anchors.fill: parent
                        source: root.osdImage
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }

            // Percentage (right side)
            Text {
                id: pctText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasProgressBar
                text: root.osdMuted ? "0%" : root.osdValue + "%"
                color: root.osdIconColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize + 1
                font.bold: true
            }

            // Label, subtitle, progress bar
            Column {
                anchors.left: iconBox.right
                anchors.leftMargin: 10
                anchors.right: pctText.visible ? pctText.left : parent.right
                anchors.rightMargin: pctText.visible ? 8 : 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: root.osdLabel
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardTitleSize
                    font.bold: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    width: parent.width
                    visible: root.osdSubText !== ""
                    text: root.osdSubText
                    color: Qt.alpha(Theme.fg, 0.65)
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Rectangle {
                    visible: root.hasProgressBar
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Qt.alpha(Theme.fg, 0.12)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * Math.min(1, Math.max(0, root.osdMuted ? 0 : root.osdValue / 100))
                        radius: 3
                        color: root.osdIconColor
                        Behavior on width { NumberAnimation { duration: Config.animDuration } }
                    }
                }
            }
        }
    }
}
