pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: edge
    required property var targetScreen
    required property string barPosition
    property bool active: false
    property bool marksVisible: false
    property var marks: []
    readonly property string hoveredHalf: zones.hoveredHalf

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "spectrum-bar-edge"
    screen: targetScreen
    visible: active
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    surfaceFormat.opaque: false
    focusable: false
    anchors {
        top: edge.barPosition !== "bottom"
        bottom: edge.barPosition !== "top"
        left: edge.barPosition !== "right"
        right: edge.barPosition !== "left"
    }
    implicitWidth: zones.thickness
    implicitHeight: zones.thickness
    mask: Region {
        Region { item: zones.startZone }
        Region { item: zones.endZone }
    }

    BarEdgeZones {
        id: zones
        anchors.fill: parent
        vertical: ["left", "right"].includes(edge.barPosition)
        // El centro del borde superior sigue siendo del tablero.
        centerGap: edge.barPosition === "top" ? 260 : 0
        marks: edge.marksVisible ? edge.marks : []
    }
}
