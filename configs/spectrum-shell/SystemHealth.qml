pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "ShellPalette.js" as ShellPalette

ThinScrollView {
    id: widget
    required property var theme
    required property string backendDir
    property bool active: false
    property bool created: false
    property bool loaded: false
    property var items: []
    property var restore: ({available:false, bootable:false, points:[]})
    property var lastRestore: null
    property string selectedPoint: ""
    readonly property color featureAccent: ShellPalette.accent(widget.theme.colors, "system-health")
    readonly property color alertColor: widget.theme.colors.accent_alt || widget.theme.colors.accent
    readonly property int attention: items.filter(item => item.status !== "ok").length
    readonly property var actionLabels: ({
        "restart-services": qsTranslate("Spectrum", "Restart these services"),
        "restart-audio": qsTranslate("Spectrum", "Restart sound"),
        "restart-portals": qsTranslate("Spectrum", "Repair"),
        "clean-packages": qsTranslate("Spectrum", "Clean old downloads"),
        restart: qsTranslate("Spectrum", "Open session controls"),
        updates: qsTranslate("Spectrum", "Open updates")
    })
    signal closeRequested()
    signal widgetRequested(string action)

    thumbColor: featureAccent
    contentWidth: availableWidth
    clip: true

    function load(): void { backend.call("status", {}); }
    function inTerminal(command): void {
        theme.runAction(["uwsm", "app", "-t", "scope", "--", backendDir + "/spectrum-terminal", "--wait-after-command=true", "-e"].concat(command));
        closeRequested();
    }
    function repair(action): void {
        if (action === "clean-packages") inTerminal([backendDir + "/package-cache-clean"]);
        else if (action === "restart") widgetRequested("session");
        else if (action === "updates") widgetRequested("updates");
        else backend.call("fix", {action:action});
    }
    onActiveChanged: {
        if (active && created) load();
        if (!active) {
            selectedPoint = "";
            reportText = "";
        }
    }
    Component.onCompleted: {
        created = true;
        if (active) load();
    }

    BackendRequest {
        id: backend
        executable: widget.backendDir + "/health-adapter"
        onCompleted: result => {
            widget.items = result.items;
            widget.restore = result.restore;
            widget.lastRestore = result.lastRestore;
            widget.loaded = true;
        }
    }

    property string reportText: ""
    BackendRequest {
        id: reporter
        executable: widget.backendDir + "/health-adapter"
        onCompleted: result => {
            widget.reportText = result.text;
            widget.theme.runAction(["wl-copy", "--", result.text]);
        }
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
        wrapLabel: true
    }

    ColumnLayout {
        width: widget.availableWidth - 12
        spacing: 10

        Label {
            objectName: "health-summary"
            text: !widget.loaded ? qsTranslate("Spectrum", "Checking your system…")
                : widget.attention === 0 ? qsTranslate("Spectrum", "Everything looks good.")
                : qsTranslate("Spectrum", "Things to review: %1").arg(widget.attention)
            color: widget.loaded && widget.attention > 0 ? widget.alertColor : widget.featureAccent
            font { pixelSize: widget.theme.fontSize + 2; bold: true }
        }
        Label {
            objectName: "health-error"
            visible: text.length > 0
            text: backend.error
            color: widget.alertColor
        }
        Label {
            objectName: "health-last-restore"
            visible: !!widget.lastRestore
            text: !widget.lastRestore ? "" : widget.lastRestore.status === "restored"
                ? qsTranslate("Spectrum", "The system went back to an earlier restore point on %1.").arg(new Date(widget.lastRestore.time).toLocaleString(Qt.locale(), Locale.ShortFormat))
                : qsTranslate("Spectrum", "Going back did not work, so nothing was changed. Try another restore point.")
            color: widget.theme.colors.foreground
        }

        Repeater {
            objectName: "health-items"
            model: widget.items
            Rectangle {
                id: card
                required property var modelData
                objectName: "health-" + modelData.id
                Layout.fillWidth: true
                implicitHeight: cardContent.implicitHeight + 20
                radius: 12
                color: widget.theme.colors.surface_alt
                RowLayout {
                    id: cardContent
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                    spacing: 10
                    Text {
                        Layout.alignment: Qt.AlignTop
                        text: card.modelData.status === "ok" ? "✓" : "!"
                        color: card.modelData.status === "ok" ? widget.featureAccent : widget.alertColor
                        font { family: widget.theme.fontFamily; pixelSize: widget.theme.fontSize + 1; bold: true }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Label {
                            text: card.modelData.title
                            color: widget.theme.colors.foreground
                            font.pixelSize: widget.theme.fontSize
                        }
                        Label { visible: text.length > 0; text: card.modelData.detail }
                        Label { visible: text.length > 0; text: card.modelData.details.join("\n"); wrapMode: Text.WrapAnywhere }
                        Action {
                            objectName: "health-action-" + card.modelData.id
                            visible: !!widget.actionLabels[card.modelData.action]
                            enabled: !backend.busy
                            backgroundColor: widget.theme.colors.surface
                            label: widget.actionLabels[card.modelData.action] || ""
                            onClicked: widget.repair(card.modelData.action)
                        }
                    }
                }
            }
        }

        Heading { text: qsTranslate("Spectrum", "Go back to before an update") }
        Label {
            objectName: "health-restore-help"
            text: widget.restore.points.length === 0 ? qsTranslate("Spectrum", "A restore point appears here after your next package update.")
                : !widget.restore.bootable ? qsTranslate("Spectrum", "This computer cannot go back from here. Start the Igor Linux USB and choose system recovery.")
                : qsTranslate("Spectrum", "Programs and system settings return to that moment. Your personal files and app settings stay as they are. You can also choose a restore point when the computer starts.")
        }
        Repeater {
            objectName: "health-restore-points"
            model: widget.restore.points
            ColumnLayout {
                id: point
                required property var modelData
                readonly property bool selected: widget.selectedPoint === modelData.id
                Layout.fillWidth: true
                spacing: 6
                Action {
                    objectName: "restore-point-" + point.modelData.id
                    enabled: widget.restore.bootable
                    label: new Date(point.modelData.created).toLocaleString(Qt.locale(), Locale.ShortFormat) + " · "
                        + (point.modelData.changes === 0 ? qsTranslate("Spectrum", "same packages as now")
                            : qsTranslate("Spectrum", "different packages: %1").arg(point.modelData.changes))
                    backgroundColor: point.selected ? widget.featureAccent : widget.theme.colors.surface_alt
                    foregroundColor: point.selected ? widget.theme.colors.background : widget.featureAccent
                    onClicked: widget.selectedPoint = point.selected ? "" : point.modelData.id
                }
                Action {
                    objectName: "restore-confirm-" + point.modelData.id
                    visible: point.selected
                    label: qsTranslate("Spectrum", "Review and go back…")
                    foregroundColor: widget.alertColor
                    onClicked: widget.inTerminal([widget.backendDir + "/restore-points", "go-back", point.modelData.id])
                }
            }
        }
        Heading { text: qsTranslate("Spectrum", "Ask for help") }
        Label { text: qsTranslate("Spectrum", "The report lists your hardware, Igor Linux versions and recent errors. Names, addresses and networks are removed.") }
        Action {
            objectName: "health-report"
            enabled: !reporter.busy
            label: reporter.busy ? qsTranslate("Spectrum", "Preparing the report…") : qsTranslate("Spectrum", "Copy problem report")
            onClicked: reporter.call("report", {})
        }
        Label {
            visible: text.length > 0
            text: reporter.error
            color: widget.alertColor
        }
        Label {
            objectName: "health-report-copied"
            visible: widget.reportText.length > 0
            text: qsTranslate("Spectrum", "Copied. Read it before you post it:")
            color: widget.theme.colors.foreground
        }
        Label {
            objectName: "health-report-text"
            visible: widget.reportText.length > 0
            text: widget.reportText
            wrapMode: Text.WrapAnywhere
        }
        Action {
            objectName: "health-refresh"
            enabled: !backend.busy
            label: backend.busy ? qsTranslate("Spectrum", "Checking your system…") : qsTranslate("Spectrum", "Check again")
            onClicked: widget.load()
        }
    }
}
