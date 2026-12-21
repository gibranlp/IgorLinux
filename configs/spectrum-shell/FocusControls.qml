import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell.Io
import "ShellPalette.js" as ShellPalette

ColumnLayout {
    id: focusControls
    required property var theme
    readonly property color featureAccent: ShellPalette.accent(focusControls.theme.colors, "focus")
    required property var focusState
    required property string backendDir
    signal focusAction(string action)
    signal focusStart(var request)
    signal questlineRequested()
    property bool viewActive: false
    property var questline: ({ available: false, campaigns: [], tasks: [] })
    property string projectId: focusState.project_id || ""
    property string taskId: focusState.task_id || ""
    property string soundscape: focusState.soundscape || "Silent"
    property int duration: focusState.duration || 25
    readonly property bool active: ["starting", "work", "paused"].includes(focusState.phase)
    readonly property var campaigns: [{ id: "", name: qsTranslate("Spectrum", "Unfiled / no campaign") }].concat(questline.campaigns || [])
    readonly property var tasks: [{ id: "", title: qsTranslate("Spectrum", "No specific task") }].concat((questline.tasks || []).filter(task => (task.project_id || "") === projectId))
    readonly property var soundscapes: ["Silent", "LoFi Radio", "Forest Sounds", "Rain Sounds", "Ocean Waves", "White Noise", "Music For Programming", "Local Folder"]
    spacing: 9

    function refresh(): void {
        if (viewActive && visible && !catalog.running)
            catalog.exec([backendDir + "/questline-adapter", "--json"]);
    }
    Component.onCompleted: refresh()
    onVisibleChanged: refresh()
    onViewActiveChanged: refresh()
    onFocusStateChanged: {
        if (active) {
            projectId = focusState.project_id || "";
            taskId = focusState.task_id || "";
            duration = focusState.duration || 25;
            soundscape = focusState.soundscape || "Silent";
        }
    }
    Process {
        id: catalog
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    focusControls.questline = JSON.parse(text);
                    if (!focusControls.active) {
                        if (!focusControls.campaigns.some(item => item.id === focusControls.projectId)) focusControls.projectId = "";
                        if (!focusControls.tasks.some(item => item.id === focusControls.taskId)) focusControls.taskId = "";
                    }
                }
                catch (error) { console.warn("Questline focus:", error); }
            }
        }
    }
    Timer { interval: 10000; repeat: true; running: focusControls.viewActive && focusControls.visible; onTriggered: focusControls.refresh() }

    Text {
        Layout.fillWidth: true
        visible: focusControls.active
        horizontalAlignment: Text.AlignHCenter
        text: focusControls.active ? String(Math.floor(focusControls.focusState.remaining / 60)).padStart(2, "0") + ":" + String(focusControls.focusState.remaining % 60).padStart(2, "0") : ""
        color: focusControls.featureAccent
        font { family: focusControls.theme.fontFamily; pixelSize: Math.max(64, focusControls.theme.fontSize * 4); bold: true }
    }
    Text {
        Layout.fillWidth: true
        visible: focusControls.active && text.length > 0
        text: focusControls.focusState.phase === "paused" ? qsTranslate("Spectrum", "Paused") : focusControls.focusState.task || focusControls.focusState.campaign || ""
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: focusControls.theme.colors.muted
        font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize }
    }
    ColumnLayout {
        Layout.fillWidth: true
        visible: !focusControls.active
        spacing: 6
        Text { text: qsTranslate("Spectrum", "Minutes"); color: focusControls.theme.colors.muted; font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize - 1 } }
        Controls.SpinBox {
            id: minutes
            Layout.fillWidth: true
            Layout.preferredHeight: 68
            Accessible.name: qsTranslate("Spectrum", "Minutes")
            from: 5; to: 180; stepSize: 5; editable: true
            value: focusControls.duration
            onValueModified: focusControls.duration = value
            background: Rectangle {
                radius: 12
                color: focusControls.theme.colors.surface_alt
                border.width: minutes.activeFocus ? 1 : 0
                border.color: focusControls.featureAccent
            }
            font { family: focusControls.theme.fontFamily; pixelSize: 38; weight: Font.DemiBold }
            palette {
                base: focusControls.theme.colors.surface_alt
                button: focusControls.theme.colors.surface_alt
                buttonText: focusControls.featureAccent
                text: focusControls.featureAccent
                highlight: focusControls.featureAccent
                highlightedText: focusControls.theme.colors.background
            }
        }
        Text { text: qsTranslate("Spectrum", "Campaign"); color: focusControls.theme.colors.muted; font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize - 1 } }
        Flow {
            id: campaignButtons
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: focusControls.campaigns
                ShellButton {
                    required property var modelData
                    readonly property bool selected: modelData.id === focusControls.projectId
                    width: Math.min(implicitWidth, campaignButtons.width)
                    wrapLabel: true
                    label: modelData.name
                    fontFamily: focusControls.theme.fontFamily
                    fontSize: focusControls.theme.fontSize
                    backgroundColor: selected ? focusControls.featureAccent : focusControls.theme.colors.surface_alt
                    foregroundColor: selected ? focusControls.theme.colors.background : focusControls.theme.colors.foreground
                    onClicked: {
                        if (selected) return;
                        focusControls.projectId = modelData.id;
                        focusControls.taskId = "";
                    }
                }
            }
        }
        Text { text: qsTranslate("Spectrum", "Task"); color: focusControls.theme.colors.muted; font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize - 1 } }
        FocusChoice {
            Layout.fillWidth: true
            theme: focusControls.theme
            enabled: !focusControls.active
            model: focusControls.tasks.map(item => item.title)
            currentIndex: Math.max(0, focusControls.tasks.findIndex(item => item.id === focusControls.taskId))
            onActivated: focusControls.taskId = focusControls.tasks[currentIndex].id
        }
        Text { text: qsTranslate("Spectrum", "Soundscape"); color: focusControls.theme.colors.muted; font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize - 1 } }
        FocusChoice {
            Layout.fillWidth: true
            theme: focusControls.theme
            enabled: !focusControls.active
            translateModel: true
            model: focusControls.soundscapes
            currentIndex: Math.max(0, focusControls.soundscapes.indexOf(focusControls.soundscape))
            onActivated: focusControls.soundscape = focusControls.soundscapes[currentIndex]
        }
    }
    RowLayout {
        Layout.fillWidth: true
        ShellButton {
            Layout.fillWidth: true
            label: focusControls.focusState.phase === "work" ? qsTranslate("Spectrum", "Pause") : focusControls.focusState.phase === "paused" ? qsTranslate("Spectrum", "Resume") : focusControls.focusState.phase === "starting" ? qsTranslate("Spectrum", "Starting…") : qsTranslate("Spectrum", "Start focus")
            enabled: focusControls.questline.available && focusControls.focusState.phase !== "starting"
            fontFamily: focusControls.theme.fontFamily
            fontSize: focusControls.theme.fontSize
            backgroundColor: focusControls.featureAccent
            foregroundColor: focusControls.theme.colors.background
            onClicked: {
                if (focusControls.active) focusControls.focusAction("toggle");
                else focusControls.focusStart({ duration: focusControls.duration, project_id: focusControls.projectId, task_id: focusControls.taskId,
                    campaign: focusControls.projectId ? (focusControls.campaigns.find(item => item.id === focusControls.projectId) || {}).name || "" : "",
                    task: focusControls.taskId ? (focusControls.tasks.find(item => item.id === focusControls.taskId) || {}).title || "" : "", soundscape: focusControls.soundscape });
            }
        }
        ShellButton {
            label: qsTranslate("Spectrum", "Reset")
            fontFamily: focusControls.theme.fontFamily
            fontSize: focusControls.theme.fontSize
            backgroundColor: focusControls.theme.colors.surface_alt
            foregroundColor: focusControls.theme.colors.foreground
            onClicked: focusControls.focusAction("reset")
        }
        ShellButton {
            label: "Questline"
            fontFamily: focusControls.theme.fontFamily
            fontSize: focusControls.theme.fontSize
            backgroundColor: focusControls.theme.colors.surface_alt
            foregroundColor: focusControls.theme.colors.foreground
            onClicked: focusControls.questlineRequested()
        }
    }
    Text {
        Layout.fillWidth: true
        visible: !focusControls.questline.available || !!focusControls.focusState.message
        text: qsTranslate("Spectrum", focusControls.focusState.message || "") || (!focusControls.questline.available ? qsTranslate("Spectrum", "Complete Questline setup to start.") : "")
        wrapMode: Text.Wrap
        color: focusControls.focusState.phase === "error" ? focusControls.theme.colors.accent_alt || focusControls.theme.colors.foreground : focusControls.featureAccent
        font { family: focusControls.theme.fontFamily; pixelSize: focusControls.theme.fontSize - 1 }
    }
}
