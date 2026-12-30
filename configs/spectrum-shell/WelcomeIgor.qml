import QtQuick
import Spectrum.Igor 1.0 as Runtime

Item {
    id: host
    property bool active: true
    property bool waving: false
    property bool animationsEnabled: true
    property var outfitSelection: ({mode:"auto", outfitId:"none"})
    property color accent: "#7acfff"
    property bool resting: false
    clip: true

    // La ilustración saluda una sola vez por activación; la pausa la vuelve a disparar.
    Timer {
        interval: host.resting ? 2500 : 6500
        repeat: true
        running: host.active && host.waving && host.animationsEnabled
        onTriggered: host.resting = !host.resting
        onRunningChanged: host.resting = false
    }
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.rgba(host.accent.r, host.accent.g, host.accent.b, 0.55)
    }

    Runtime.IgorIllustration {
        id: cat
        objectName: "welcome-igor-cat"
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        // Deja aire arriba para las orejas y los gorros de temporada.
        width: Math.min(parent.width * 0.88, parent.height * 0.82 * 400 / 164)
        height: width * 164 / 400
        outfitSelection: host.outfitSelection
        headphonesColor: host.accent
        // Sin animaciones se queda quieto con la mano levantada.
        active: host.active && host.animationsEnabled
        waving: host.waving && !host.resting
        palmRise: host.waving && !host.animationsEnabled ? 1 : 0
    }
}
