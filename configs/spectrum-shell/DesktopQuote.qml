import QtQuick
import Quickshell
import Quickshell.Wayland
import "ShellPalette.js" as ShellPalette

PanelWindow {
    id: quoteWindow
    required property var theme
    required property string quote
    property int bottomInset: 0

    anchors.bottom: true
    margins.bottom: 16 + bottomInset
    implicitWidth: Math.min(Math.ceil(caption.implicitWidth) + 34, Math.max(1, (screen ? screen.width : 0) - 48))
    implicitHeight: caption.implicitHeight + 20
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "spectrum-desktop-quote"
    color: "transparent"
    focusable: false
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: quoteWindow.theme.colors.background
        opacity: 0.85
    }

    Text {
        id: caption
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: quoteWindow.quote
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: ShellPalette.accent(quoteWindow.theme.colors, "accent")
        font.family: quoteWindow.theme.fontFamily
        font.pixelSize: Math.max(17, quoteWindow.theme.fontSize)
    }
}
