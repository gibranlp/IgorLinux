import QtQuick
import QtQuick.Layouts
import "ShellPalette.js" as ShellPalette

ColumnLayout {
    id: content
    required property var theme
    readonly property color featureAccent: ShellPalette.accent(content.theme.colors, "displays")
    readonly property int activeCount: (theme.displays.monitors || []).filter(monitor => !monitor.disabled).length
    spacing: 9

    Text {
        text: qsTranslate("Spectrum", "CONNECTED DISPLAYS")
        color: content.featureAccent
        font { family: content.theme.fontFamily; pixelSize: content.theme.fontSize; bold: true }
    }
    Repeater {
        model: {
            const monitors = content.theme.displays.monitors || [];
            return monitors.filter(monitor => monitor.primary)
                .concat(monitors.filter(monitor => !monitor.primary));
        }
        Rectangle {
            id: displayRow
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: displayFields.implicitHeight + 24
            radius: 11
            color: content.theme.colors.surface_alt

            ColumnLayout {
                id: displayFields
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: displayRow.modelData.name + (displayRow.modelData.disabled ? "  ·  " + qsTranslate("Spectrum", "Off")
                            : displayRow.modelData.primary ? qsTranslate("Spectrum", "  ·  Primary") : "")
                        color: content.featureAccent
                        font { family: content.theme.fontFamily; pixelSize: content.theme.fontSize + 4; bold: true }
                    }
                    ShellButton {
                        objectName: "display-power-" + displayRow.modelData.name
                        label: displayRow.modelData.disabled ? qsTranslate("Spectrum", "Turn on") : qsTranslate("Spectrum", "Turn off")
                        enabled: !content.theme.actionBusy && (displayRow.modelData.disabled || content.activeCount > 1)
                        fontFamily: content.theme.fontFamily
                        fontSize: content.theme.fontSize - 2
                        backgroundColor: content.theme.colors.surface
                        foregroundColor: content.theme.colors.foreground
                        onClicked: content.theme.runAction([content.theme.backend("control-adapter"), "display", "enabled",
                            displayRow.modelData.name, displayRow.modelData.disabled ? "yes" : "no"])
                    }
                }
                Text {
                    visible: !displayRow.modelData.disabled
                    text: displayRow.modelData.resolution + "  ·  " + displayRow.modelData.refresh + "  ·  " + displayRow.modelData.scale
                    color: content.theme.colors.muted
                    font { family: content.theme.fontFamily; pixelSize: content.theme.fontSize - 1 }
                }
                Flow {
                    visible: !displayRow.modelData.disabled
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: displayRow.modelData.mode_choices || []
                        ShellButton {
                            required property var modelData
                            objectName: "display-mode-" + displayRow.modelData.name + "-" + modelData.value
                            readonly property bool selected: modelData.selected === true
                            visible: modelData.value.length > 0
                            label: modelData.label
                            fontFamily: content.theme.fontFamily
                            fontSize: content.theme.fontSize - 2
                            backgroundColor: selected ? content.featureAccent : content.theme.colors.surface
                            foregroundColor: selected ? content.theme.colors.background : content.theme.colors.foreground
                            onClicked: {
                                if (!selected)
                                    content.theme.runAction([content.theme.backend("control-adapter"), "display", "mode", displayRow.modelData.name, modelData.value]);
                            }
                        }
                    }
                }
                DisplayScaleControl {
                    visible: !displayRow.modelData.disabled
                    Layout.fillWidth: true
                    theme: content.theme
                    monitorName: displayRow.modelData.name
                    currentScale: parseFloat(displayRow.modelData.scale)
                    scaleChoices: displayRow.modelData.scale_choices || [1]
                }
                RowLayout {
                    visible: !displayRow.modelData.disabled
                    Layout.fillWidth: true
                    ShellButton {
                        label: qsTranslate("Spectrum", "Make primary")
                        enabled: !displayRow.modelData.primary
                        fontFamily: content.theme.fontFamily
                        fontSize: content.theme.fontSize - 2
                        backgroundColor: content.theme.colors.surface
                        foregroundColor: content.theme.colors.foreground
                        onClicked: content.theme.runAction([content.theme.backend("control-adapter"), "display", "primary", displayRow.modelData.name])
                    }
                    ShellButton {
                        label: qsTranslate("Spectrum", "Rotate")
                        fontFamily: content.theme.fontFamily
                        fontSize: content.theme.fontSize - 2
                        backgroundColor: content.theme.colors.surface
                        foregroundColor: content.theme.colors.foreground
                        onClicked: content.theme.runAction([content.theme.backend("control-adapter"), "display", "rotate", displayRow.modelData.name, String((displayRow.modelData.transform + 1) % 4)])
                    }
                }
                Text {
                    visible: !displayRow.modelData.disabled
                    text: qsTranslate("Spectrum", "Workspaces on this display")
                    color: content.theme.colors.muted
                    font { family: content.theme.fontFamily; pixelSize: content.theme.fontSize - 1 }
                }
                Flow {
                    visible: !displayRow.modelData.disabled
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: [1, 2, 3, 4, 5, 6]
                        ShellButton {
                            required property int modelData
                            readonly property bool assigned: content.theme.workspaceAssignments.workspace_monitors && content.theme.workspaceAssignments.workspace_monitors[String(modelData)] === displayRow.modelData.name
                            label: String(modelData)
                            fontFamily: content.theme.fontFamily
                            fontSize: content.theme.fontSize - 1
                            backgroundColor: assigned ? content.featureAccent : content.theme.colors.surface
                            foregroundColor: assigned ? content.theme.colors.background : content.theme.colors.foreground
                            onClicked: content.theme.runAction([content.theme.backend("workspace-layout"), "--workspace", String(modelData), displayRow.modelData.name])
                        }
                    }
                }
            }
        }
    }
    DisplayArrangementControl {
        Layout.fillWidth: true
        theme: content.theme
    }
    BrightnessControls {
        Layout.fillWidth: true
        theme: content.theme
        valueFontSize: content.theme.fontSize + 10
    }
    ScreensaverControls {
        Layout.fillWidth: true
        theme: content.theme
    }
}
