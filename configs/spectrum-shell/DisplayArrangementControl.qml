import QtQuick
import "ShellPalette.js" as ShellPalette

Flow {
    id: arrangement
    required property var theme
    readonly property color featureAccent: ShellPalette.accent(arrangement.theme.colors, "displays")
    readonly property var monitors: (theme.displays.monitors || []).filter(monitor => !monitor.disabled)
    readonly property string primaryName: monitors.find(monitor => monitor.primary)?.name || ""
    spacing: 5
    Repeater {
        model: ["left", "right", "up", "down"]
        ShellButton {
            required property string modelData
            readonly property bool selected: arrangement.theme.displays.arrangement === modelData
            objectName: "display-arrange-" + modelData
            enabled: !arrangement.theme.actionBusy && arrangement.monitors.length > 1
            label: {
                if (!arrangement.primaryName)
                    return qsTranslate("Spectrum", "Arrange ") + modelData;
                switch (modelData) {
                case "left": return qsTranslate("Spectrum", "Left of %1").arg(arrangement.primaryName);
                case "right": return qsTranslate("Spectrum", "Right of %1").arg(arrangement.primaryName);
                case "up": return qsTranslate("Spectrum", "Above %1").arg(arrangement.primaryName);
                case "down": return qsTranslate("Spectrum", "Below %1").arg(arrangement.primaryName);
                }
            }
            fontFamily: arrangement.theme.fontFamily
            fontSize: arrangement.theme.fontSize - 1
            backgroundColor: selected ? arrangement.featureAccent : arrangement.theme.colors.surface_alt
            foregroundColor: selected ? arrangement.theme.colors.background : arrangement.theme.colors.foreground
            onClicked: arrangement.theme.runAction([arrangement.theme.backend("control-adapter"), "display", modelData])
        }
    }
}
