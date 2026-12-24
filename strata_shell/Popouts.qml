pragma Singleton
import QtQuick
import Quickshell

// Only one popout is open at a time, whatever bar it belongs to
Singleton {
    id: root

    property var activePopout: null
    readonly property bool hasActive: !!activePopout

    // PopoutLayer of each bar
    property var layers: []

    function addLayer(layer) {
        layers = layers.concat([layer])
    }

    function removeLayer(layer) {
        layers = layers.filter(l => l !== layer)
    }

    function layerOf(screen) {
        return layers.find(l => l.bar?.screen?.name === screen?.name) ?? null
    }

    function register(popout) {
        const last = activePopout
        activePopout = popout
        // those on the same card have already handed it over
        if (last && last !== popout && !(last.layer && last.layer === popout.layer))
            last.close()
    }

    function unregister(popout) {
        if (activePopout === popout)
            activePopout = null
    }
}
