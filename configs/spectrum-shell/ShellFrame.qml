import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "spectrum-frame"
    id: frame
    required property var targetScreen
    required property var theme
    required property string barPosition
    ShellGeometry { id: geometry }
    readonly property int thickness: geometry.frameThickness
    readonly property int curveRadius: geometry.curveRadius
    readonly property int cornerExtent: thickness + curveRadius
    readonly property int contentInset: 14
    readonly property int barClearance: 5
    property int barHeight: 34
    // En el estilo completo el marco se ensancha junto con la barra híbrida.
    property real drawerExtent: 0
    readonly property int drawerInset: Math.max(thickness, islands ? 0 : Math.round(drawerExtent))
    property bool covered: false
    property string barProfile: theme.barProfile
    readonly property bool barVisible: !["minimal", "hybrid", "gaming"].includes(barProfile)
    visible: barProfile !== "gaming"
    readonly property bool islands: theme.barStyle === "islands"
    readonly property int topBarHeight: barVisible && !islands && barPosition === "top" ? barHeight : barPosition === "top" ? drawerInset : thickness
    readonly property int bottomBarHeight: barVisible && !islands && barPosition === "bottom" ? barHeight : barPosition === "bottom" ? drawerInset : thickness
    readonly property int leftBarWidth: barVisible && !islands && barPosition === "left" ? 52 : barPosition === "left" ? drawerInset : thickness
    readonly property int rightBarWidth: barVisible && !islands && barPosition === "right" ? 52 : barPosition === "right" ? drawerInset : thickness

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    implicitWidth: targetScreen ? targetScreen.width : 0
    implicitHeight: targetScreen ? targetScreen.height : 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    focusable: false
    mask: Region {}
    IdleInhibitor {
        window: frame
        enabled: frame.theme.screensaverMediaBlocked === true
    }

    PanelWindow {
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-frame-reservation"
        visible: frame.visible
        screen: frame.targetScreen
        anchors { top: true; left: true; right: true }
        implicitHeight: frame.contentInset
        exclusiveZone: frame.barVisible && frame.barPosition === "top" ? frame.barHeight + frame.barClearance : frame.contentInset
        color: "transparent"
        focusable: false
        mask: Region {}
    }

    PanelWindow {
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-frame-reservation"
        visible: frame.visible
        screen: frame.targetScreen
        anchors { top: true; bottom: true; left: true }
        implicitWidth: frame.contentInset
        exclusiveZone: frame.barVisible && frame.barPosition === "left" ? 52 + frame.barClearance : frame.contentInset
        color: "transparent"
        focusable: false
        mask: Region {}
    }

    PanelWindow {
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-frame-reservation"
        visible: frame.visible
        screen: frame.targetScreen
        anchors { top: true; bottom: true; right: true }
        implicitWidth: frame.contentInset
        exclusiveZone: frame.barVisible && frame.barPosition === "right" ? 52 + frame.barClearance : frame.contentInset
        color: "transparent"
        focusable: false
        mask: Region {}
    }

    PanelWindow {
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-frame-reservation"
        visible: frame.visible
        screen: frame.targetScreen
        anchors { bottom: true; left: true; right: true }
        implicitHeight: frame.contentInset
        exclusiveZone: frame.barVisible && frame.barPosition === "bottom" ? frame.barHeight + frame.barClearance : frame.contentInset
        color: "transparent"
        focusable: false
        mask: Region {}
    }

    // La ventana sigue viva para no soltar el IdleInhibitor ni el espacio reservado.
    ShellFrameSurface {
        visible: !frame.covered
        anchors.fill: parent
        thickness: frame.thickness
        curveRadius: frame.curveRadius
        leftInset: frame.leftBarWidth
        rightInset: frame.rightBarWidth
        topInset: frame.topBarHeight
        bottomInset: frame.bottomBarHeight
        surfaceColor: frame.theme.colors.surface
    }
}
