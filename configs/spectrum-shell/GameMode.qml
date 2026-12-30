pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "ShellPalette.js" as ShellPalette

ThinScrollView {
    id: widget
    required property var theme
    required property string backendDir
    property bool active: false
    property bool igorAvailable: false
    property var state: ({})
    property var tools: []
    property bool loaded: false
    readonly property color featureAccent: ShellPalette.accent(widget.theme.colors, "game-mode")
    readonly property var missingTools: tools.filter(tool => !tool.installed)
    readonly property bool toolsReady: tools.length > 0 && !missingTools.some(tool => ["MangoHud"].includes(tool.name))
    readonly property var groups: [
        {title:qsTranslate("Spectrum", "Performance"), choices:[
            {key:"power", label:qsTranslate("Spectrum", "Use Performance power profile")},
            {key:"animations", label:qsTranslate("Spectrum", "Pause desktop animations")},
            {key:"blur", label:qsTranslate("Spectrum", "Turn off window blur")},
            {key:"transparency", label:qsTranslate("Spectrum", "Make windows opaque")}]},
        {title:qsTranslate("Spectrum", "Display"), choices:[
            {key:"display", label:qsTranslate("Spectrum", "Smoother fullscreen games (adaptive sync)")},
            {key:"tearing", label:qsTranslate("Spectrum", "Allow tearing for lower delay")}]},
        {title:qsTranslate("Spectrum", "Desktop"), choices:[
            {key:"desktop", label:qsTranslate("Spectrum", "Hide bars, frame and desktop logo")},
            {key:"sounds", label:qsTranslate("Spectrum", "Mute shell notification sounds")},
            {key:"hydration", label:qsTranslate("Spectrum", "Shrink hydration reminders to an icon")},
            {key:"igor", label:qsTranslate("Spectrum", "Show Gaming Igor")}]}
    ]
    signal closeRequested()

    thumbColor: featureAccent
    contentWidth: availableWidth
    clip: true

    function optionEnabled(key): bool {
        if (key === "tearing") return theme.gamingOptions?.tearing === true;
        return theme.gamingOptions?.[key] !== false;
    }
    function optionActive(key): bool {
        if (!theme.gamingActive || !theme.gamingStatus.active) return false;
        if (key === "power") return theme.gamingStatus.powerApplied === true;
        if (["animations", "blur", "transparency", "display", "tearing"].includes(key))
            return theme.gamingStatus.desktopOverrides?.[key] === true;
        return optionEnabled(key) && (key !== "igor" || igorAvailable && theme.igorEnabled);
    }
    function signed(value): string { return (value > 0 ? "+" : "") + value.toFixed(1); }
    function load(): void { backend.call("status", {}); }
    property bool created: false
    onActiveChanged: if (active && created) load()
    Component.onCompleted: {
        created = true;
        if (active) load();
    }

    BackendRequest {
        id: backend
        executable: widget.backendDir + "/gaming-adapter"
        onCompleted: result => {
            widget.state = result;
            if (result.tools) widget.tools = result.tools;
            widget.loaded = true;
        }
    }
    Timer {
        interval: widget.state.benchmark ? 1000 : 3000
        repeat: true
        running: widget.active
        onTriggered: backend.call(widget.loaded ? "live" : "status", {})
    }

    component Label: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: widget.theme.colors.muted
        font { family: widget.theme.fontFamily; pixelSize: widget.theme.fontSize - 1 }
        textFormat: Text.PlainText
    }
    component Heading: Label {
        color: widget.featureAccent
        font.pixelSize: widget.theme.fontSize
        font.bold: true
    }
    component Action: ShellButton {
        Layout.fillWidth: true
        fontFamily: widget.theme.fontFamily
        fontSize: widget.theme.fontSize
        backgroundColor: widget.theme.colors.surface_alt
        foregroundColor: widget.featureAccent
    }

    ColumnLayout {
        width: widget.availableWidth - 12
        spacing: 10

        Action {
            objectName: "game-mode-toggle"
            implicitHeight: 48
            label: widget.theme.gamingActive ? qsTranslate("Spectrum", "Gamemode: on") : qsTranslate("Spectrum", "Gamemode: off")
            fontSize: widget.theme.fontSize + 2
            backgroundColor: widget.theme.gamingActive ? widget.featureAccent : widget.theme.colors.surface_alt
            foregroundColor: widget.theme.gamingActive ? widget.theme.colors.background : widget.featureAccent
            onClicked: widget.theme.toggleGamemode()
        }
        Label {
            objectName: "game-mode-error"
            visible: text.length > 0
            text: widget.theme.gamingActive && widget.theme.gamingStatus.error ? qsTranslate("Spectrum", widget.theme.gamingStatus.error)
                : widget.theme.gamingActive && !widget.theme.gamingStatus.active ? qsTranslate("Spectrum", "Activating GameMode…") : backend.error
            color: widget.theme.colors.accent_alt || widget.theme.colors.foreground
        }
        Label {
            objectName: "game-mode-game"
            text: widget.state.game ? qsTranslate("Spectrum", "Playing: %1").arg(widget.state.game) : qsTranslate("Spectrum", "No game detected")
            color: widget.theme.colors.foreground
            font.pixelSize: widget.theme.fontSize
        }
        Repeater {
            model: widget.state.monitors || []
            Label {
                required property var modelData
                text: (modelData.adaptiveSync ? qsTranslate("Spectrum", "%1: adaptive sync in use")
                    : qsTranslate("Spectrum", "%1: adaptive sync not in use")).arg(modelData.name)
                color: modelData.adaptiveSync ? widget.featureAccent : widget.theme.colors.muted
            }
        }

        Label {
            objectName: "game-mode-windowed"
            visible: !!widget.state.game && widget.state.fullscreen === false && widget.optionActive("display")
            text: qsTranslate("Spectrum", "Adaptive sync only works while the game is in fullscreen. Press Super+F to switch.")
        }

        Repeater {
            objectName: "game-mode-groups"
            model: widget.groups
            ColumnLayout {
                id: group
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                Heading { text: group.modelData.title }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8
                    uniformCellWidths: true
                    Repeater {
                        model: group.modelData.choices
                        Action {
                            id: choice
                            required property var modelData
                            readonly property bool optionEnabled: widget.optionEnabled(modelData.key)
                            readonly property bool optionActive: widget.optionActive(modelData.key)
                            objectName: "gaming-option-" + modelData.key
                            Layout.preferredWidth: 1
                            implicitHeight: 46
                            label: (optionActive ? "✓  " : "") + modelData.label
                            Accessible.name: modelData.label
                            Accessible.checkable: true
                            Accessible.checked: optionEnabled
                            fontSize: widget.theme.fontSize - 1
                            wrapLabel: true
                            enabled: widget.theme.gamingOptionsBusy !== true
                            backgroundColor: optionEnabled ? widget.featureAccent : widget.theme.colors.surface_alt
                            foregroundColor: optionEnabled ? widget.theme.colors.background : widget.theme.colors.muted
                            onClicked: widget.theme.setGamingOption(modelData.key, !optionEnabled)
                        }
                    }
                }
            }
        }

        Heading { text: qsTranslate("Spectrum", "FPS test") }
        Label {
            objectName: "game-mode-benchmark-help"
            visible: widget.loaded && !widget.state.ready && !widget.state.benchmark
            text: qsTranslate("Spectrum", "Start the game through igor-benchmark to measure it. In Steam, set the launch options to: igor-benchmark %command%. In Lutris, use igor-benchmark as the command prefix.")
        }
        Action {
            objectName: "gaming-benchmark"
            readonly property var run: widget.state.benchmark || null
            enabled: widget.state.ready === true && widget.toolsReady && !run
            label: !run ? qsTranslate("Spectrum", "Measure FPS for 60 seconds")
                : run.phase === "measuring" ? qsTranslate("Spectrum", "Measuring… %1 s left").arg(run.remaining)
                : qsTranslate("Spectrum", "Starting in %1 s").arg(run.remaining)
            onClicked: {
                widget.theme.runAction(["setsid", "-f", widget.backendDir + "/gaming-benchmark", "start"]);
                // El widget encima del juego alteraría la medición.
                widget.closeRequested();
            }
        }
        Repeater {
            objectName: "gaming-results"
            model: widget.state.results || []
            ColumnLayout {
                id: result
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                Label {
                    text: qsTranslate("Spectrum", "%1 FPS · 1% low %2 · 0.1% low %3").replace("%1", result.modelData.average)
                        .replace("%2", result.modelData.low_1).replace("%3", result.modelData.low_01)
                        + (result.modelData.change === null ? "" : "  (" + widget.signed(result.modelData.change) + ")")
                    color: widget.theme.colors.foreground
                    font.pixelSize: widget.theme.fontSize
                }
                Label {
                    text: [result.modelData.game, new Date(result.modelData.time * 1000).toLocaleString(Qt.locale(), Locale.ShortFormat),
                        result.modelData.display ? qsTranslate("Spectrum", "Adaptive sync allowed") : "",
                        result.modelData.tearing ? qsTranslate("Spectrum", "Tearing allowed") : ""].filter(part => part).join(" · ")
                }
            }
        }

        Heading { text: qsTranslate("Spectrum", "Gaming tools") }
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 4
            uniformCellWidths: true
            Repeater {
                objectName: "gaming-tools"
                model: widget.tools
                Label {
                    required property var modelData
                    Layout.preferredWidth: 1
                    text: modelData.installed ? "✓  " + modelData.name : qsTranslate("Spectrum", "%1 · missing").arg(modelData.name)
                    color: modelData.installed ? widget.theme.colors.foreground : widget.theme.colors.muted
                }
            }
        }
        Action {
            objectName: "gaming-tools-install"
            enabled: widget.missingTools.length > 0
            label: !widget.loaded ? qsTranslate("Spectrum", "Loading…") : enabled ? qsTranslate("Spectrum", "Install missing tools")
                : qsTranslate("Spectrum", "All gaming tools are installed")
            onClicked: {
                widget.theme.runAction(["setsid", "-f", "uwsm", "app", "-t", "scope", "--", widget.backendDir + "/spectrum-terminal",
                    "--wait-after-command=true", "-e", widget.backendDir + "/gaming-tools-install"]);
                widget.closeRequested();
            }
        }
    }
}
