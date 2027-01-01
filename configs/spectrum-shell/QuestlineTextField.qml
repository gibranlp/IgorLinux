import QtQuick
import QtQuick.Controls as Controls

Controls.TextField {
    id: field
    required property var theme
    padding: 10
    selectByMouse: true
    color: theme.colors.foreground
    placeholderTextColor: theme.colors.muted
    selectionColor: theme.colors.accent
    selectedTextColor: theme.colors.background
    font { family: theme.fontFamily; pixelSize: theme.fontSize }
    background: Rectangle {
        radius: 8
        color: field.theme.colors.surface_alt
        border.width: field.activeFocus ? 1 : 0
        border.color: field.theme.colors.accent
    }
}
