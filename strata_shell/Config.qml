pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // ==========================================
    // Bar Geometry & Dimensions
    // ==========================================
	property int frameBarSize: 20
    property int leftBarWidth: 54
    property int topBarHeight: frameBarSize
    property int bottomBarHeight: frameBarSize
    property int rightBarWidth: frameBarSize
    property int cornerRadius: 6
    property int frameBorderThickness: 2 // accent outline thickness when enabled
    readonly property int frameBorderWidth: enableFrameBorder ? frameBorderThickness : 0 // effective width used by the shell (0 = off)
    readonly property int leftBarImplicitWidth: leftBarWidth + cornerRadius
    readonly property int rightBarImplicitWidth: rightBarWidth + cornerRadius

    // ==========================================
    // Bar Visibility & Frame Mode
    // ==========================================
    property bool enableLeftBar: true
    property bool enableFrameBars: true // Master toggle for Top, Bottom, Right framing bars & corner fillets
    property bool enableFrameBorder: false // accent outline around the shell (popout outlines included)

    readonly property bool enableTopBar: enableFrameBars
    readonly property bool enableBottomBar: enableFrameBars
    readonly property bool enableRightBar: enableFrameBars

    property int topBarDelay: 200
    property int bottomBarDelay: 400
    property int rightBarDelay: 600

    // ==========================================
    // Popout Settings
    // ==========================================
    property int popoutDefaultWidth: 300
    property int popoutDefaultHeight: 300
    property int popoutPadding: 14
    property int popoutCornerRadius: cornerRadius > 0 ? cornerRadius + 10 : 0
    property int popoutSmoothing: cornerRadius > 0 ? cornerRadius + 14 : 0 // radius of the fillets where they melt into the bars
    property int popoutDuration: 450 // ms, of opening and of moving from one module to the next
    property real popoutJelly: 0 // how much they get stretched while moving, 0 = not at all
    property bool popoutClickThrough: true // windows next to a popout which is only hovered can be clicked. false: it takes the whole screen
    readonly property var popoutCurve: popoutJelly > 0 ? [0.38, 1.21, 0.22, 1, 1, 1] : [0.2, 0, 0, 1, 1, 1] // goes a bit too far and comes back

    // ==========================================
    // Right Panel (slides out of the right bar)
    // ==========================================
    property int rightPanelWidth: 400
    property string rightPanelFontFamily: "IBM Plex Sans"   // text font of the right panel modules
    property int rightPanelRadius: 12                       // corner radius of the right panel cards

    // ==========================================
    // Animations & Timing (ms)
    // ==========================================
    property int animDuration: 300

    // ==========================================
    // Theme Transition Animation
    // ==========================================
    // Options: "fade", "slide", "wipe", "zoom", "split", "drop", "flip", "spin", "ripple"
    property string themeTransitionStyle: "ripple"
}
