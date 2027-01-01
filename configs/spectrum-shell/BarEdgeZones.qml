import QtQuick

Item {
    id: zones
    property bool vertical: true
    property int centerGap: 0
    property var marks: []
    ShellGeometry { id: geometry }
    readonly property int thickness: geometry.frameThickness
    readonly property real extent: vertical ? height : width
    readonly property real zoneLength: Math.max(0, (extent - centerGap) / 2)
    readonly property string hoveredHalf: startHover.hovered ? "start" : endHover.hovered ? "end" : ""
    property alias startZone: startArea
    property alias endZone: endArea

    Item {
        id: startArea
        objectName: "bar-edge-start"
        width: zones.vertical ? zones.width : zones.zoneLength
        height: zones.vertical ? zones.zoneLength : zones.height
        HoverHandler { id: startHover }
    }
    Item {
        id: endArea
        objectName: "bar-edge-end"
        x: zones.vertical ? 0 : zones.width - width
        y: zones.vertical ? zones.height - height : 0
        width: startArea.width
        height: startArea.height
        HoverHandler { id: endHover }
    }
    Grid {
        x: zones.vertical ? (zones.width - width) / 2 : zones.width * 0.75 - width / 2
        y: zones.vertical ? zones.height * 0.75 - height / 2 : (zones.height - height) / 2
        columns: zones.vertical ? 1 : zones.marks.length || 1
        spacing: 6
        Repeater {
            model: zones.marks
            Rectangle {
                required property var modelData
                objectName: "bar-edge-mark-" + modelData.key
                width: zones.vertical ? 4 : 24
                height: zones.vertical ? 24 : 4
                radius: 2
                color: modelData.color
            }
        }
    }
}
