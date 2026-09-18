import QtQuick
import Quickshell
import Quickshell.X11
import Quickshell.Io

XPanelWindow {
    id: root
    property var modelData
    screen: modelData

    anchors {
        top: true; bottom: true
        left: true; right: true
    }
    
    color: "transparent"
    implicitWidth: screen.width
    implicitHeight: screen.height
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    visible: false
    
    // --- MAIN IMAGE (For fade, zoom, slide, wipe, drop, flip, spin) ---
    Item {
        id: clipWrapper
        width: root.width
        height: root.height
        x: 0
        y: 0
        clip: true
        transformOrigin: Item.Center

        transform: Rotation {
            id: flipTransform
            origin.x: root.width / 2
            origin.y: root.height / 2
            axis { x: 0; y: 1; z: 0 }
            angle: 0
        }

        Image {
            id: snapshot
            width: root.width
            height: root.height
            x: 0
            y: 0
            cache: false
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    // --- SPLIT ANIMATION COMPONENTS ---
    Item {
        id: splitLeftWrapper
        width: root.width / 2
        height: root.height
        x: 0
        y: 0
        clip: true
        visible: false
        Image {
            id: snapshotLeft
            width: root.width
            height: root.height
            x: 0
            y: 0
            cache: false
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    Item {
        id: splitRightWrapper
        width: root.width / 2
        height: root.height
        x: root.width / 2
        y: 0
        clip: true
        visible: false
        Image {
            id: snapshotRight
            width: root.width
            height: root.height
            x: -root.width / 2
            y: 0
            cache: false
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    // --- RIPPLE ANIMATION COMPONENT (Canvas) ---
    Canvas {
        id: rippleCanvas
        width: root.width
        height: root.height
        x: 0
        y: 0
        visible: false
        property real holeRadius: 0
        
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            
            ctx.globalCompositeOperation = "source-over";
            // Use the main snapshot Image directly (which loads synchronously)
            ctx.drawImage(snapshot, 0, 0, width, height);
            
            ctx.globalCompositeOperation = "destination-out";
            // Gradient for a soft fade edge on the expanding circle
            var innerRadius = Math.max(0, holeRadius - 200);
            var grad = ctx.createRadialGradient(width/2, 0, innerRadius, width/2, 0, holeRadius + 1);
            grad.addColorStop(0, "rgba(0,0,0,1)");
            grad.addColorStop(1, "rgba(0,0,0,0)");
            
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.arc(width/2, 0, holeRadius, 0, 2 * Math.PI);
            ctx.fill();
        }
        
        onPainted: {
            if (rippleAnim.running) {
                clipWrapper.visible = false
            }
        }
        
        onHoleRadiusChanged: requestPaint()
    }

    // --- ANIMATIONS ---
    ParallelAnimation {
        id: rippleAnim
        NumberAnimation { target: rippleCanvas; property: "holeRadius"; from: 0; to: Math.max(root.width, root.height) * 1.2; duration: 900; easing.type: Easing.InOutQuad }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: fadeAnim
        NumberAnimation { target: clipWrapper; property: "opacity"; to: 0.0; duration: 600; easing.type: Easing.OutCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: zoomAnim
        NumberAnimation { target: clipWrapper; property: "scale"; to: 1.15; duration: 800; easing.type: Easing.OutQuint }
        NumberAnimation { target: clipWrapper; property: "opacity"; to: 0.0; duration: 800; easing.type: Easing.OutCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: slideAnim
        NumberAnimation { target: clipWrapper; property: "y"; to: -root.height; duration: 800; easing.type: Easing.InOutCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: wipeAnim
        NumberAnimation { target: clipWrapper; property: "width"; to: 0; duration: 700; easing.type: Easing.InOutCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: splitAnim
        NumberAnimation { target: splitLeftWrapper; property: "x"; to: -root.width / 2; duration: 800; easing.type: Easing.InOutCubic }
        NumberAnimation { target: splitRightWrapper; property: "x"; to: root.width; duration: 800; easing.type: Easing.InOutCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: dropAnim
        NumberAnimation { target: clipWrapper; property: "y"; to: root.height * 1.2; duration: 900; easing.type: Easing.InBack }
        NumberAnimation { target: clipWrapper; property: "rotation"; to: 15; duration: 900; easing.type: Easing.InBack }
        NumberAnimation { target: clipWrapper; property: "opacity"; to: 0.0; duration: 900; easing.type: Easing.InCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: flipAnim
        NumberAnimation { target: flipTransform; property: "angle"; to: 90; duration: 700; easing.type: Easing.InCubic }
        NumberAnimation { target: clipWrapper; property: "opacity"; to: 0.0; duration: 700; easing.type: Easing.InCubic }
        onFinished: root.visible = false
    }

    ParallelAnimation {
        id: spinAnim
        NumberAnimation { target: clipWrapper; property: "rotation"; to: 180; duration: 800; easing.type: Easing.OutCubic }
        NumberAnimation { target: clipWrapper; property: "scale"; to: 0.0; duration: 800; easing.type: Easing.OutCubic }
        NumberAnimation { target: clipWrapper; property: "opacity"; to: 0.0; duration: 800; easing.type: Easing.OutCubic }
        onFinished: root.visible = false
    }

    function startAnimation() {
        if (!root.visible) return;
        const style = Config.themeTransitionStyle || "fade"
        
        if (style === "zoom") zoomAnim.restart()
        else if (style === "slide") slideAnim.restart()
        else if (style === "wipe") wipeAnim.restart()
        else if (style === "split") splitAnim.restart()
        else if (style === "drop") dropAnim.restart()
        else if (style === "flip") flipAnim.restart()
        else if (style === "spin") spinAnim.restart()
        else if (style === "ripple") rippleAnim.restart()
        else fadeAnim.restart()
    }

    FileView {
        path: "/tmp/theme_transition_signal"
        watchChanges: true
        printErrors: false
        onLoaded: {
            const cmd = text().trim()
            if (cmd === "show") {
                const imgSrc = "file:///tmp/theme_snapshot.png?_=" + new Date().getTime()
                
                // Reset main image
                clipWrapper.visible = true
                clipWrapper.width = root.width
                clipWrapper.height = root.height
                clipWrapper.x = 0
                clipWrapper.y = 0
                clipWrapper.scale = 1.0
                clipWrapper.opacity = 1.0
                clipWrapper.rotation = 0
                flipTransform.angle = 0
                snapshot.source = ""
                snapshot.source = imgSrc

                // Reset split images
                splitLeftWrapper.visible = false
                splitLeftWrapper.x = 0
                splitRightWrapper.visible = false
                splitRightWrapper.x = root.width / 2
                snapshotLeft.source = ""
                snapshotRight.source = ""
                
                // Reset ripple
                rippleCanvas.visible = false
                rippleCanvas.holeRadius = 0
                
                if (Config.themeTransitionStyle === "split") {
                    clipWrapper.visible = false
                    splitLeftWrapper.visible = true
                    splitRightWrapper.visible = true
                    snapshotLeft.source = imgSrc
                    snapshotRight.source = imgSrc
                } else if (Config.themeTransitionStyle === "ripple") {
                    // Garder clipWrapper.visible = true pour couvrir le flash le temps que le Canvas se peigne !
                    rippleCanvas.visible = true
                    rippleCanvas.requestPaint()
                }

                root.visible = true
                autoHideTimer.restart()
            } else if (cmd === "hide") {
                startAnimation()
            }
        }
        onFileChanged: {
            reload()
        }
    }

    Timer {
        id: autoHideTimer
        interval: 1500
        running: false
        onTriggered: {
            startAnimation()
        }
    }
}
