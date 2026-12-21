pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: panel
    required property var targetScreen
    required property var theme
    property bool expanded: false
    property bool openOnIncomingCall: false
    signal openOnIncomingCallRequested(bool enabled)
    property var devices: []
    property string status: ""
    property bool launchFailed: false
    property bool autoConnect: false
    property string selectedSerial: ""
    property bool inputBlocked: false
    property string audioMode: ""
    property bool restarting: false
    property bool wifiSetup: false
    property string wifiAction: ""
    property string wifiResult: ""
    property bool qrMode: false
    property string qrImage: ""
    readonly property bool mirroring: !!selectedSerial
    readonly property bool embeddedFrame: embedded.item?.hasFrame ?? false
    readonly property rect panelGeometry: Qt.rect(card.x, card.y, card.width, card.height)

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.active
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "spectrum-widget-android-mirror"
    WlrLayershell.keyboardFocus: panelFocus.mode
    ShellFocus { id: panelFocus; window: panel; enabled: panel.expanded }

    function toggle(): void {
        launchFailed = false;
        autoConnect = !expanded;
        expanded = !expanded;
    }

    function connectDevice(serial): void {
        if (!expanded || mirroring) return;
        stopQr();
        launchFailed = false;
        inputBlocked = false;
        selectedSerial = serial;
    }

    function stopQr(): void {
        qrMode = false;
        qrImage = "";
        if (qrPair.running) qrPair.running = false;
    }

    function startMirror(): void {
        const socket = embedded.item?.socket;
        if (!expanded || !selectedSerial || !socket || mirror.running || restarting
            || embedded.width < 1 || embedded.height < 1) return;
        const command = [theme.backend("android-mirror"), "mirror", selectedSerial,
            String(Math.max(160, Math.round(embedded.width))),
            String(Math.max(240, Math.round(embedded.height))), socket];
        mirror.exec(audioMode ? command.concat([audioMode]) : command);
    }

    function toggleAudioMode(mode): void {
        audioMode = audioMode === mode ? "" : mode;
        restarting = true;
        mirror.running = false;
    }

    onExpandedChanged: if (!expanded) {
        selectedSerial = "";
        restarting = false;
        wifiSetup = false;
        stopQr();
        wifiResult = "";
        pairingCode.clear();
        address.clear();
        if (mirror.running) mirror.running = false;
    }

    Process {
        id: scan
        command: [panel.theme.backend("android-mirror"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    panel.devices = result.devices;
                    panel.status = result.status;
                    const autoConnect = panel.autoConnect && panel.expanded;
                    panel.autoConnect = false;
                    if (autoConnect && !panel.wifiSetup && panel.devices.length === 1 && panel.devices[0].state === "device")
                        panel.connectDevice(panel.devices[0].serial);
                } catch (_) {
                    panel.devices = [];
                    panel.status = "unavailable";
                }
            }
        }
    }
    Process {
        id: mirror
        stdout: SplitParser {
            onRead: line => {
                if (line === "spectrum-mirror-input-blocked") panel.inputBlocked = true;
            }
        }
        onExited: code => {
            if (panel.restarting) {
                Qt.callLater(() => { panel.restarting = false; });
                return;
            }
            if (panel.expanded && panel.mirroring) {
                panel.launchFailed = code > 0;
                panel.selectedSerial = "";
            }
        }
    }
    Process { id: phoneKey }
    Timer { id: mirrorStart; interval: 60; onTriggered: panel.startMirror() }
    Process {
        id: wireless
        stderr: StdioCollector { id: wirelessError }
        stdinEnabled: true
        onStarted: {
            if (panel.wifiAction === "pair") {
                write(pairingCode.text.trim() + "\n");
                pairingCode.clear();
            }
        }
        onExited: code => {
            if (!panel.expanded) return;
            panel.wifiResult = code !== 0
                ? (panel.wifiAction === "connect" ? wirelessError.text.trim() : "")
                    || qsTranslate("Spectrum", "Wireless debugging failed. Check the address, port, and pairing code.")
                : panel.wifiAction === "pair" ? qsTranslate("Spectrum", "Paired. If the phone does not appear, use Connect with the address on the main Wireless debugging screen.")
                : qsTranslate("Spectrum", "Connected. Select your phone below.");
            if (!scan.running) scan.running = true;
        }
    }
    Process {
        id: qrPair
        command: [panel.theme.backend("android-mirror"), "pair-qr"]
        stdout: SplitParser {
            onRead: line => {
                if (panel.qrMode && line.startsWith("data:image/png;base64,")) panel.qrImage = line;
            }
        }
        onExited: code => {
            if (!panel.qrMode) return;
            panel.stopQr();
            panel.wifiResult = code === 0
                ? qsTranslate("Spectrum", "Paired. If the phone does not appear, use Connect with the address on the main Wireless debugging screen.")
                : qsTranslate("Spectrum", "QR pairing ended. Generate a new code or use the six-digit pairing code.");
            if (!scan.running) scan.running = true;
        }
    }
    Timer {
        interval: 2500
        running: panel.expanded && !panel.mirroring
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!scan.running) scan.running = true
    }
    MouseArea { anchors.fill: parent; onClicked: panel.expanded = false }

    DockedSurface {
        id: card
        dockEnabled: false
        dockTheme: panel.theme
        dockMonitor: panel.targetScreen.name
        undockedAttachTop: true
        topAttachmentHeight: panel.theme.barStyle === "islands" && position === "top" ? Math.max(0, y - 8) : 0
        undockedWidth: Math.min(panel.mirroring ? 502 : 450, availableWidth)
        undockedHeight: Math.min(availableHeight, content.implicitHeight + 40)
        undockedX: (viewportWidth + leftInset - rightInset - width) / 2
        undockedY: topInset
        radius: 24
        color: panel.theme.colors.surface
        focus: panel.expanded
        Keys.onEscapePressed: panel.expanded = false
        transform: ShellMotion {
            id: motion
            surface: card
            animationsEnabled: panel.theme.animationsEnabled !== false
            bounceEnabled: panel.theme.widgetBounceEnabled !== false
            expanded: panel.expanded
            edge: "top"
            viewportWidth: panel.targetScreen.width
            viewportHeight: panel.targetScreen.height
        }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: qsTranslate("Spectrum", "Android Mirror")
                    color: panel.theme.colors.foreground
                    font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize + 7; bold: true }
                }
                ShellButton {
                    id: incomingCalls
                    readonly property string description: qsTranslate("Spectrum", "Automatically open Android Mirror for incoming calls")
                    label: panel.openOnIncomingCall ? "󰂚" : "󰂛"
                    Accessible.name: description
                    Accessible.checkable: true
                    Accessible.checked: panel.openOnIncomingCall
                    fontFamily: panel.theme.fontFamily
                    fontSize: panel.theme.fontSize + 3
                    backgroundColor: panel.openOnIncomingCall ? panel.theme.colors.accent : panel.theme.colors.surface_alt
                    foregroundColor: panel.openOnIncomingCall ? panel.theme.colors.background : panel.theme.colors.foreground
                    onClicked: panel.openOnIncomingCallRequested(!panel.openOnIncomingCall)
                    HoverHandler { id: callsHover }
                    ShellToolTip { theme: panel.theme; visible: callsHover.hovered; text: incomingCalls.description }
                }
                ShellButton {
                    label: qsTranslate("Spectrum", "Wi-Fi")
                    fontFamily: panel.theme.fontFamily
                    fontSize: panel.theme.fontSize
                    backgroundColor: panel.theme.colors.surface_alt
                    foregroundColor: panel.theme.colors.foreground
                    onClicked: {
                        panel.autoConnect = false;
                        panel.wifiSetup = !panel.wifiSetup;
                        if (!panel.wifiSetup) panel.stopQr();
                        if (panel.mirroring) {
                            panel.selectedSerial = "";
                            mirror.running = false;
                        }
                    }
                }
            }
            Text {
                id: inputHint
                Layout.fillWidth: true
                visible: panel.mirroring && panel.inputBlocked
                text: qsTranslate("Spectrum", "The phone blocked input. Enable USB debugging (Security settings) in Developer options, then restart the phone.")
                wrapMode: Text.Wrap
                color: panel.theme.colors.accent_alt || panel.theme.colors.foreground
                font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize }
            }
            Text {
                Layout.fillWidth: true
                visible: !panel.mirroring && !!text
                text: panel.launchFailed ? qsTranslate("Spectrum", "Could not start mirroring. Check the phone and try again.")
                    : panel.status === "missing" ? qsTranslate("Spectrum", "Install scrcpy and android-udev to mirror your phone.")
                    : panel.status === "unavailable" ? qsTranslate("Spectrum", "Could not check for Android devices.")
                    : panel.devices.length === 0 && !panel.wifiSetup ? qsTranslate("Spectrum", "Connect a phone by USB and enable USB debugging.")
                    : panel.devices.some(device => device.state === "permissions") ? qsTranslate("Spectrum", "USB access is blocked. Check your Android USB permissions.")
                    : panel.devices.some(device => device.state !== "device") ? qsTranslate("Spectrum", "Unlock your phone and approve the USB debugging prompt.")
                    : ""
                wrapMode: Text.Wrap
                color: panel.theme.colors.muted
                font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize }
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: panel.wifiSetup && !panel.mirroring
                ShellButton {
                    Layout.fillWidth: true
                    enabled: !wireless.running
                    label: panel.qrMode ? qsTranslate("Spectrum", "Use pairing code") : qsTranslate("Spectrum", "Pair with QR code")
                    fontFamily: panel.theme.fontFamily
                    fontSize: panel.theme.fontSize
                    backgroundColor: panel.theme.colors.surface_alt
                    foregroundColor: panel.theme.colors.foreground
                    onClicked: {
                        panel.wifiResult = "";
                        if (panel.qrMode) panel.stopQr();
                        else if (!qrPair.running) {
                            panel.qrMode = true;
                            qrPair.running = true;
                        }
                    }
                }
                Image {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 210
                    Layout.preferredHeight: 210
                    visible: panel.qrMode && !!panel.qrImage
                    source: panel.qrImage
                    cache: false
                    smooth: false
                    fillMode: Image.PreserveAspectFit
                }
                Text {
                    Layout.fillWidth: true
                    text: panel.qrMode
                        ? qsTranslate("Spectrum", "On your phone, open Wireless debugging → Pair device with QR code and scan this image.")
                        : qsTranslate("Spectrum", "On your phone, open Developer options → Wireless debugging → Pair device with pairing code.")
                    wrapMode: Text.Wrap
                    color: panel.theme.colors.muted
                    font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize }
                }
                PairField {
                    id: address
                    visible: !panel.qrMode
                    placeholderText: qsTranslate("Spectrum", "IP address and port")
                    maximumLength: 80
                }
                PairField {
                    id: pairingCode
                    visible: !panel.qrMode
                    placeholderText: qsTranslate("Spectrum", "Six-digit pairing code")
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhDigitsOnly
                    maximumLength: 6
                }
                RowLayout {
                    visible: !panel.qrMode
                    Repeater {
                        model: ["pair", "connect"]
                        ShellButton {
                            required property string modelData
                            label: modelData === "pair" ? qsTranslate("Spectrum", "Pair") : qsTranslate("Spectrum", "Connect")
                            enabled: !wireless.running && !!address.text.trim()
                                && (modelData === "connect" || /^[0-9]{6}$/.test(pairingCode.text))
                            fontFamily: panel.theme.fontFamily
                            fontSize: panel.theme.fontSize
                            backgroundColor: panel.theme.colors.surface_alt
                            foregroundColor: panel.theme.colors.foreground
                            onClicked: {
                                panel.wifiResult = "";
                                panel.wifiAction = modelData;
                                wireless.exec([panel.theme.backend("android-mirror"), modelData, address.text.trim()]);
                            }
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    visible: !!text
                    text: wireless.running ? (panel.wifiAction === "connect" ? qsTranslate("Spectrum", "Connecting…")
                        : qsTranslate("Spectrum", "Pairing…")) : panel.wifiResult
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: panel.theme.colors.foreground
                    font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: panel.mirroring
                spacing: 10
                Loader {
                    id: embedded
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(0, Math.min(910, card.availableHeight - 88
                        - (inputHint.visible ? inputHint.implicitHeight + 8 : 0)))
                    active: (panel.mirroring && !panel.restarting) || mirror.running
                    source: "AndroidMirrorView.qml"
                    onLoaded: mirrorStart.restart()
                    onWidthChanged: if (active && !mirror.running) mirrorStart.restart()
                    onHeightChanged: if (active && !mirror.running) mirrorStart.restart()
                    onStatusChanged: if (status === Loader.Error) {
                        panel.launchFailed = true;
                        panel.selectedSerial = "";
                    }
                }
                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    spacing: 6
                    Repeater {
                        model: [
                            {id: "pc", icon: panel.audioMode === "pc" ? "󰕾" : "󰖁", name: panel.audioMode === "pc"
                                ? qsTranslate("Spectrum", "Play audio on phone") : qsTranslate("Spectrum", "Play phone audio on PC")},
                            {id: "call", icon: "󰏲", name: panel.audioMode === "call"
                                ? qsTranslate("Spectrum", "Stop playing call audio on PC") : qsTranslate("Spectrum", "Listen to call audio on PC")},
                            {id: "BACK", icon: "󰁍", name: qsTranslate("Spectrum", "Back")},
                            {id: "HOME", icon: "󰋜", name: qsTranslate("Spectrum", "Home")},
                            {id: "close", icon: "󰅖", name: qsTranslate("Spectrum", "Close")}
                        ]
                        ShellButton {
                            id: tool
                            required property var modelData
                            readonly property bool audioControl: modelData.id === "pc" || modelData.id === "call"
                            readonly property bool selected: audioControl && modelData.id === panel.audioMode
                            Layout.preferredWidth: 42
                            label: modelData.icon
                            Accessible.name: modelData.name
                            enabled: modelData.id === "close" || (panel.embeddedFrame && !panel.restarting
                                && (audioControl || (!panel.inputBlocked && !phoneKey.running)))
                            fontFamily: panel.theme.fontFamily
                            fontSize: panel.theme.fontSize + 3
                            backgroundColor: selected
                                ? panel.theme.colors.accent : panel.theme.colors.surface_alt
                            foregroundColor: selected
                                ? panel.theme.colors.background : panel.theme.colors.foreground
                            onClicked: {
                                if (modelData.id === "close") panel.expanded = false;
                                else if (audioControl) panel.toggleAudioMode(modelData.id);
                                else {
                                    phoneKey.exec([panel.theme.backend("android-mirror"), "key", panel.selectedSerial, modelData.id]);
                                }
                            }
                            HoverHandler { id: hover }
                            ShellToolTip { theme: panel.theme; visible: hover.hovered; text: tool.modelData.name }
                        }
                    }
                }
            }
            Connections {
                target: embedded.item
                function onSocketChanged() { mirrorStart.restart(); }
                function onCloseRequested() { panel.expanded = false; }
            }
            ListView {
                id: deviceList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(180, count * 40)
                visible: !panel.mirroring && count > 0
                clip: true
                spacing: 6
                model: panel.devices
                delegate: ShellButton {
                    required property var modelData
                    width: deviceList.width
                    label: modelData.name + " · " + (modelData.transport === "wifi" ? qsTranslate("Spectrum", "Wi-Fi") : "USB")
                    enabled: modelData.state === "device"
                    fontFamily: panel.theme.fontFamily
                    fontSize: panel.theme.fontSize
                    backgroundColor: panel.theme.colors.surface_alt
                    foregroundColor: panel.theme.colors.foreground
                    onClicked: panel.connectDevice(modelData.serial)
                }
            }
        }
    }

    component PairField: Controls.TextField {
        Layout.fillWidth: true
        enabled: !wireless.running
        color: panel.theme.colors.foreground
        placeholderTextColor: panel.theme.colors.muted
        font { family: panel.theme.fontFamily; pixelSize: panel.theme.fontSize }
        background: Rectangle { radius: 8; color: panel.theme.colors.surface_alt }
    }
}
