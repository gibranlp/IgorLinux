import QtQuick
import QtQuick.Shapes

Item {
    id: status
    property color accent: palette.highlight
    property color foreground: palette.windowText
    SystemPalette { id: palette }
    property bool busy: false
    readonly property bool hovered: action.containsMouse
    signal drinkRequested()
    implicitWidth: 34
    implicitHeight: 34
    enabled: !busy
    Accessible.role: Accessible.Button
    Accessible.name: qsTranslate("Spectrum", "Drink")
    Accessible.onPressAction: if (enabled) drinkRequested()

    Shape {
        anchors.centerIn: parent
        width: 22
        height: 22
        opacity: status.busy ? 0.45 : 1
        ShapePath {
            fillColor: status.accent
            strokeColor: "transparent"
            PathSvg { path: "M5 10 Q8 8.5 11 10 T17 10 L15.7 18 H6.3 Z" }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: status.foreground
            strokeWidth: 1.7
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M4 3 H18 L16 18 Q15.8 20 14 20 H8 Q6.2 20 6 18 Z" }
        }
    }

    KeyboardAction {
        id: action
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onActivated: status.drinkRequested()
    }
}
