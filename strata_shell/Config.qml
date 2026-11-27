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
    property int popoutCornerRadius: cornerRadius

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
