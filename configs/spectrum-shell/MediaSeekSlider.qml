import QtQuick
import QtQuick.Controls as Controls

Controls.Slider {
    id: slider

    required property var player
    required property var colors
    property bool active: false
    property bool interactive: active
    readonly property bool positionAvailable: !!player && player.positionSupported === true
    readonly property real durationSeconds: player && player.lengthSupported && Number.isFinite(player.length) ? Math.max(0, player.length) : 0
    readonly property real displayedSeconds: pressed && dragPosition >= 0 ? dragPosition : positionSeconds
    readonly property string trackKey: player ? JSON.stringify([player.uniqueId, player.trackTitle, player.length]) : ""
    property real positionSeconds: 0
    property var dragPlayer: null
    property string dragTrack: ""
    property real dragPosition: -1

    objectName: "track-progress-bar"
    enabled: interactive && positionAvailable && durationSeconds > 0 && player.canSeek === true
    implicitHeight: 24
    from: 0
    to: durationSeconds || 1
    stepSize: Math.min(5, to / 20)
    snapMode: Controls.Slider.NoSnap
    hoverEnabled: enabled
    Accessible.name: qsTranslate("Spectrum", "Playback position")

    onPlayerChanged: refreshProgress()
    onTrackKeyChanged: refreshProgress()
    onDurationSecondsChanged: refreshProgress()
    onPositionAvailableChanged: refreshProgress()
    onActiveChanged: if (active) refreshProgress()

    function refreshProgress(): void {
        const position = player && player.positionSupported ? Number(player.position) : 0;
        positionSeconds = Number.isFinite(position) ? Math.max(0, durationSeconds > 0 ? Math.min(position, durationSeconds) : position) : 0;
    }

    function seek(seconds): void {
        if (!enabled || !Number.isFinite(seconds)) return;
        const target = Math.max(0, Math.min(durationSeconds, seconds));
        player.position = target;
        positionSeconds = target;
    }

    function formatTime(seconds): string {
        const value = Math.max(0, Math.floor(seconds));
        const hours = Math.floor(value / 3600);
        const minutes = Math.floor(value / 60) % 60;
        return (hours ? hours + ":" + String(minutes).padStart(2, "0") : String(minutes)) + ":" + String(value % 60).padStart(2, "0");
    }

    onPressedChanged: {
        if (pressed) {
            dragPlayer = player;
            dragTrack = trackKey;
            dragPosition = -1;
        } else {
            if (dragPosition >= 0 && dragPlayer === player && dragTrack === trackKey) seek(dragPosition);
            dragPlayer = null;
            dragPosition = -1;
        }
    }
    onMoved: {
        if (pressed) dragPosition = value;
        else seek(value);
    }

    Binding {
        target: slider
        property: "value"
        value: slider.durationSeconds > 0 ? slider.positionSeconds : 0
        when: !slider.pressed
        restoreMode: Binding.RestoreNone
    }
    Connections {
        target: slider.player
        ignoreUnknownSignals: true
        function onPositionChanged() { if (slider.active) slider.refreshProgress(); }
    }
    Timer {
        interval: 250
        repeat: true
        running: slider.active && slider.positionAvailable && slider.player.isPlaying === true
        onTriggered: slider.refreshProgress()
    }

    background: Rectangle {
        x: slider.leftPadding
        y: (slider.height - height) / 2
        width: slider.availableWidth
        height: 4
        radius: 2
        color: slider.colors.surface_alt
        Rectangle {
            width: parent.width * slider.visualPosition
            height: parent.height
            radius: 2
            color: slider.colors.accent
        }
    }
    handle: Rectangle {
        visible: slider.enabled
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: (slider.height - height) / 2
        implicitWidth: 12
        implicitHeight: 12
        radius: 6
        color: slider.activeFocus ? slider.colors.foreground : slider.colors.accent
    }
}
