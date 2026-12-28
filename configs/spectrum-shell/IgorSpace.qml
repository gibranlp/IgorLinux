import QtQuick
import "IgorPlacement.js" as Placement

// Decide si Igor cabe en este monitor junto a los widgets abiertos; solo se va cuando uno le cae encima.
Item {
    id: space
    visible: false
    required property var routine
    property string monitorName: ""
    // Medidas del escenario de Igor; null mientras el runtime no está cargado.
    property var stage: null
    property var panels: []
    property bool recording: false
    property int margin: 12
    property var random: Math.random
    readonly property bool here: routine.visiting === true && routine.selectedMonitor === monitorName
    readonly property var spots: stage && panels.length
        ? Placement.freeSpots(stage, routine.gamingActive ? ["bottom"] : ["top", "bottom", "left", "right"], panels, margin) : []
    readonly property bool hasRoom: !stage || !panels.length || spots.length > 0
    readonly property bool blocked: recording || !hasRoom || hiding.running

    readonly property var area: stage ? Placement.bounds(stage, routine.edge, routine.position) : null
    function covered(): bool {
        return here && !!stage && panels.length > 0
            && Placement.touches(Placement.bounds(stage, routine.edge, routine.position), panels, margin);
    }
    // Al llegar busca un hueco libre en vez de asomarse encima de un widget.
    function settle(): void {
        if (!hiding.running && spots.length && covered()) {
            const spot = spots[Math.min(spots.length - 1, Math.floor(random() * spots.length))];
            routine.place(spot.edge, spot.position);
        }
    }
    function evade(): void {
        if (!covered()) return;
        hiding.restart();
        // El runtime no retira los saludos pedidos a mano aunque el monitor esté bloqueado.
        if (here) routine.retreat();
    }

    onPanelsChanged: evade()
    onHereChanged: settle()
    Connections {
        target: space.routine
        function onEdgeChanged() { space.settle(); }
        function onPositionChanged() { space.settle(); }
        function onCelebrationMessageChanged() { if (!space.routine.celebrationMessage) Qt.callLater(space.evade); }
    }
    // Le da tiempo de esconderse antes de que pueda volver a salir en otro lado.
    Timer { id: hiding; interval: 1500 }
}
