import QtQuick
import Quickshell
import Quickshell.Io

// Weather for one city. The city is picked from a dmenu prompt (this panel gets no
// keyboard focus from the WM) and kept in a file until it is changed or cleared;
// without a saved city, the location comes from the IP (ipapi.co). City search and
// forecast use Open-Meteo. None of them needs an API key.
Rectangle {
    id: root

    readonly property int pad: 12

    // location state
    property bool loadedSaved: false   // the saved city has been read, or there is none
    property bool manual: false        // a city was picked and saved
    property bool locationOk: false
    property real lat: 0
    property real lon: 0
    property string city: ""

    // forecast state
    property bool weatherOk: false
    property bool weatherFailed: false
    property int temp: 0
    property int code: -1
    property int hi: 0
    property int lo: 0
    property string updated: ""
    property var sunrise: null
    property var sunset: null

    // city search state
    property string geoQuery: ""
    property string searchMsg: ""

    readonly property string geoUrl: "https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name=" +
        encodeURIComponent(geoQuery)
    readonly property string forecastUrl: "https://api.open-meteo.com/v1/forecast?latitude=" +
        lat.toFixed(4) + "&longitude=" + lon.toFixed(4) +
        "&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto"

    implicitHeight: col.implicitHeight + 2 * pad
    radius: 8
    color: Qt.alpha(Theme.fg, 0.07)

    // WMO weather code -> English label and Nerd Font glyph
    function condition(c) {
        if (c < 0)
            return { label: "", icon: "" }
        if (c === 0)
            return { label: "Clear", icon: "󰖙" }
        if (c <= 2)
            return { label: "Partly cloudy", icon: "󰖕" }
        if (c === 3)
            return { label: "Overcast", icon: "󰖐" }
        if (c === 45 || c === 48)
            return { label: "Fog", icon: "󰖑" }
        if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82))
            return { label: "Rain", icon: "󰖗" }
        if ((c >= 71 && c <= 77) || (c >= 85 && c <= 86))
            return { label: "Snow", icon: "󰖘" }
        if (c >= 95)
            return { label: "Thunderstorm", icon: "󰖓" }
        return { label: "Unknown", icon: "󰖐" }
    }

    function statusText() {
        if (root.searchMsg !== "")
            return root.searchMsg
        if (!root.locationOk)
            return "Locating..."
        if (!root.weatherOk)
            return "Loading..."
        const where = root.manual ? "Fixed" : "Auto (" + root.city + ")"
        return where + " - " + (root.weatherFailed ? "offline, last update " : "updated ") + root.updated
    }

    // a click on the city field opens the dmenu prompt
    function askCity() {
        cityProc.running = true
    }

    // the city picked by hand: used from now on and saved for the next sessions
    function applyCity(name, country, latitude, longitude) {
        root.lat = latitude
        root.lon = longitude
        root.city = country !== "" ? name + ", " + country : name
        root.manual = true
        root.locationOk = true
        root.searchMsg = ""
        const json = JSON.stringify({ name: name, country: country, latitude: latitude, longitude: longitude })
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$HOME/.config/strata-shell" && printf "%s" "$1" > "$HOME/.config/strata-shell/weather-city.json"',
            "sh", json])
        wxProc.running = true
    }

    // back to the IP lookup: forget the saved city
    function useAuto() {
        root.manual = false
        root.locationOk = false
        root.city = ""
        root.searchMsg = ""
        Quickshell.execDetached(["sh", "-c", 'rm -f "$HOME/.config/strata-shell/weather-city.json"'])
    }

    function search(q) {
        const name = q.trim()
        if (name === "")
            return
        root.geoQuery = name
        root.searchMsg = "Searching..."
        geoProc.running = true
    }

    function parseSaved(t) {
        try {
            const c = JSON.parse(t)
            if (typeof c.latitude === "number" && typeof c.longitude === "number") {
                root.lat = c.latitude
                root.lon = c.longitude
                root.city = c.country ? c.name + ", " + c.country : c.name
                root.manual = true
                root.locationOk = true
            }
        } catch (e) {
            // no saved city: the IP lookup takes over
        }
        // set last, so the IP timer does not start before we know whether a city is saved
        root.loadedSaved = true
    }

    function parseGeo(t) {
        try {
            const d = JSON.parse(t)
            const r = d.results ? d.results[0] : undefined
            if (r === undefined) {
                root.searchMsg = "City not found"
                return
            }
            root.applyCity(r.name, r.country ?? "", r.latitude, r.longitude)
        } catch (e) {
            root.searchMsg = "Search failed"
        }
    }

    function parseLocation(t) {
        try {
            const d = JSON.parse(t)
            // rate limited or error payloads have no coordinates
            if (typeof d.latitude !== "number" || typeof d.longitude !== "number")
                throw new Error("no coordinates")
            if (!root.manual) {
                root.lat = d.latitude
                root.lon = d.longitude
                root.city = d.city ?? ""
                root.locationOk = true
                wxProc.running = true
            }
        } catch (e) {
            if (!root.manual)
                locRetry.restart()
        }
    }

    function parseWeather(t) {
        try {
            const d = JSON.parse(t)
            root.temp = Math.round(d.current.temperature_2m)
            root.code = d.current.weather_code
            root.hi = Math.round(d.daily.temperature_2m_max[0])
            root.lo = Math.round(d.daily.temperature_2m_min[0])
            root.updated = Qt.formatTime(new Date(), "HH:mm")
            root.weatherOk = true
            root.weatherFailed = false
            try {
                root.sunrise = new Date(d.daily.sunrise[0])
                root.sunset = new Date(d.daily.sunset[0])
            } catch (e) {
                root.sunrise = null
                root.sunset = null
            }
        } catch (e) {
            // keep the last values on screen and try again shortly
            root.weatherFailed = true
            wxRetry.restart()
        }
    }

    Component.onCompleted: savedProc.running = true

    // dmenu takes the keyboard itself; -c centres it like the other dmenu scripts
    Process {
        id: cityProc
        command: ["sh", "-c", "dmenu -c -p 'City:' </dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.search(text)
        }
    }

    Process {
        id: savedProc
        command: ["sh", "-c", 'cat "$HOME/.config/strata-shell/weather-city.json" 2>/dev/null']
        stdout: StdioCollector {
            onStreamFinished: root.parseSaved(text)
        }
    }

    Process {
        id: geoProc
        command: ["curl", "-s", "-m", "8", root.geoUrl]
        stdout: StdioCollector {
            onStreamFinished: root.parseGeo(text)
        }
    }

    Process {
        id: locProc
        command: ["curl", "-s", "-m", "8", "https://ipapi.co/json/"]
        stdout: StdioCollector {
            onStreamFinished: root.parseLocation(text)
        }
    }

    Process {
        id: wxProc
        command: ["curl", "-s", "-m", "8", root.forecastUrl]
        stdout: StdioCollector {
            onStreamFinished: root.parseWeather(text)
        }
    }

    // the IP lookup only runs when no city is saved
    Timer {
        id: locTimer
        interval: 6 * 60 * 60 * 1000
        running: root.loadedSaved && !root.manual
        repeat: true
        triggeredOnStart: true
        onTriggered: locProc.running = true
    }

    Timer {
        id: locRetry
        interval: 60 * 1000
        onTriggered: {
            if (!root.manual)
                locProc.running = true
        }
    }

    // the forecast starts as soon as a location is known
    Timer {
        id: wxTimer
        interval: 30 * 60 * 1000
        running: root.locationOk
        repeat: true
        triggeredOnStart: true
        onTriggered: wxProc.running = true
    }

    Timer {
        id: wxRetry
        interval: 60 * 1000
        onTriggered: wxProc.running = true
    }

    Column {
        id: col
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        spacing: 8

        // title on the left, city field on the right: a click asks for a city
        Item {
            width: parent.width
            height: 20

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "WEATHER"
                color: Qt.alpha(Theme.fg, 0.5)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
                font.letterSpacing: 1
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 170
                height: 20
                radius: 4
                color: cityMouse.containsMouse ? Qt.alpha(Theme.fg, 0.14) : Qt.alpha(Theme.fg, 0.08)

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: root.manual ? root.city : "Click to pick a city"
                    color: root.manual ? Theme.fg : Qt.alpha(Theme.fg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.cardSmallSize
                }

                MouseArea {
                    id: cityMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.askCity()
                }
            }
        }

        // temperature on the left, condition glyph on the right
        Item {
            width: parent.width
            height: 46

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.weatherOk ? root.temp + " °C" : "--"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 32
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.condition(root.code).icon
                color: Theme.accent
                font.family: Theme.iconFontFamily
                font.pixelSize: 40
            }
        }

        // condition label and today's range
        Item {
            width: parent.width
            height: 16

            Text {
                text: root.condition(root.code).label
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardTextSize
            }
            Text {
                anchors.right: parent.right
                visible: root.weatherOk
                text: "High " + root.hi + "°  Low " + root.lo + "°"
                color: Qt.alpha(Theme.fg, 0.6)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
        }

        // status line, with a way back to the automatic location
        Item {
            width: parent.width
            height: 14

            Text {
                anchors.left: parent.left
                text: root.statusText()
                color: Qt.alpha(Theme.fg, 0.4)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
            }
            Text {
                anchors.right: parent.right
                visible: root.manual
                text: "Auto"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.cardSmallSize
                font.bold: true
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    onClicked: root.useAuto()
                }
            }
        }
    }
}
