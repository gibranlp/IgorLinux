pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "ShellPalette.js" as ShellPalette

PanelWindow {
    id: panel
    required property var theme
    required property string backendDir
    property bool expanded: false
    // Áreas de los demás widgets abiertos en este monitor.
    property var companionAreas: []
    signal widgetRequested(string action)
    readonly property rect panelGeometry: Qt.rect(frame.x, frame.y, frame.width, frame.height)
    readonly property real centeredX: (screen.width + frame.leftInset - frame.rightInset - frame.width) / 2

    // La guía se queda abierta y se recorre al lado libre; si no cabe, conserva el centro.
    function placement(): real {
        const gap = 40, top = screen.height - frame.height - frame.bottomInset;
        const area = companionAreas.find(rect => rect.x < centeredX + frame.width + gap && rect.x + rect.width + gap > centeredX
            && rect.y + rect.height > top);
        if (!area) return centeredX;
        const options = [area.x + area.width + gap, area.x - gap - frame.width]
            .filter(x => x >= frame.leftInset + 8 && x + frame.width <= screen.width - frame.rightInset - 8)
            .sort((a, b) => Math.abs(a - centeredX) - Math.abs(b - centeredX));
        return options.length ? options[0] : centeredX;
    }

    visible: motion.active
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "spectrum-widget-welcome"
    // Se queda abierta mientras la persona usa otras ventanas, así que nunca les quita el teclado.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    // Una máscara no sigue las transformaciones: atada al marco se queda donde empezó la animación, fuera de la pantalla.
    mask: Region { item: panel.expanded ? inputArea : null }
    Item { id: inputArea; x: frame.x; y: frame.y; width: frame.width; height: frame.height }

    DockedSurface {
        id: frame
        objectName: "welcome-surface"
        dockTheme: panel.theme
        dockMonitor: panel.screen ? panel.screen.name : ""
        dockEnabled: false
        viewportWidth: panel.screen.width
        viewportHeight: panel.screen.height
        undockedWidth: Math.min(560, panel.screen.width - 40)
        undockedHeight: Math.min(610, panel.screen.height - 70)
        undockedX: panel.placement()
        undockedY: panel.screen.height - height - bottomInset
        undockedAttachBottom: true
        radius: 32
        color: panel.theme.colors.surface
        Behavior on undockedX {
            enabled: panel.expanded && panel.theme.animationsEnabled !== false
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }
        transform: ShellMotion {
            id: motion
            surface: frame
            expanded: panel.expanded
            edge: "bottom"
            viewportWidth: panel.screen.width
            viewportHeight: panel.screen.height
            animationsEnabled: panel.theme.animationsEnabled !== false
            bounceEnabled: panel.theme.widgetBounceEnabled !== false
        }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors { fill: parent; margins: 22 }
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: qsTranslate("Spectrum", "Igor's Guide")
                    color: ShellPalette.accent(panel.theme.colors, "welcome")
                    font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize + 5; bold: true }
                }
                ShellButton {
                    objectName: "welcome-close"
                    label: "✕"
                    fontFamily: panel.theme.fontFamily
                    fontSize: panel.theme.fontSize
                    backgroundColor: panel.theme.colors.surface_alt
                    foregroundColor: panel.theme.colors.foreground
                    onClicked: panel.expanded = false
                }
            }
            CachedContent {
                requested: panel.expanded
                Layout.fillWidth: true
                Layout.fillHeight: true
                sourceComponent: WelcomeGuide {
                    theme: panel.theme
                    active: panel.expanded
                    monitorName: panel.screen ? panel.screen.name : ""
                    screenHeight: panel.screen ? panel.screen.height : 0
                    backendDir: panel.backendDir
                    onCloseRequested: panel.expanded = false
                    onWidgetRequested: action => panel.widgetRequested(action)
                }
            }
        }
    }
}
