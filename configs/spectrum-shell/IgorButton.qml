import QtQuick

Rectangle {
    id: button
    required property var theme
    property bool visitsEnabled: theme.igorEnabled
    property bool wardrobeAvailable: true
    property var toggleVisits: () => theme.toggleIgor()
    readonly property bool hovered: mouse.containsMouse
    implicitWidth: 30
    implicitHeight: 28
    radius: 8
    color: visitsEnabled ? theme.colors.accent : (mouse.containsMouse ? theme.colors.surface_alt : "transparent")
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Igor"
    Accessible.description: wardrobeAvailable
        ? qsTranslate("Spectrum", "Toggle Igor visits. Right-click to open his wardrobe.")
        : qsTranslate("Spectrum", "Toggle Igor visits in Game Mode.")
    Accessible.checked: visitsEnabled
    Accessible.onPressAction: if (enabled) toggleVisits()

    Image {
        anchors.centerIn: parent
        width: 26
        height: 20
        source: "file:///usr/lib/qt6/qml/Spectrum/Igor/igor/face.svg"
        sourceSize.width: 52
        fillMode: Image.PreserveAspectFit
        opacity: button.visitsEnabled ? 1 : 0.6
    }
    KeyboardAction {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: button.wardrobeAvailable ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        onActivated: mouseButton => {
            if (mouseButton === Qt.RightButton) button.theme.openIgorWardrobe();
            else button.toggleVisits();
        }
    }
}
