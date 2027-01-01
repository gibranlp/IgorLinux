import QtQuick

// Decide cuándo se asoma la barra híbrida y cuál de sus dos mitades muestra.
Item {
    id: drawer
    visible: false
    property bool available: false
    property bool blocked: false
    property bool held: false
    property string edgeHalf: ""
    property bool barHovered: false
    property string barHalf: ""
    // La animación vive en la superficie que se desliza; aquí sólo se lee su avance.
    property real progress: 0
    property int openDelay: 150
    property int hideDelay: 400
    property int peekDuration: 1000

    property string half: "start"
    property string pendingHalf: ""
    property bool open: false
    readonly property bool expanded: open && pendingHalf === ""
    readonly property bool presented: available && (open || progress > 0.001)
    readonly property string hoveredHalf: edgeHalf || barHalf
    readonly property bool pointerInside: hoveredHalf !== "" || (barHovered && presented)
    readonly property bool peeking: peekTimer.running

    onProgressChanged: settle()
    onHoveredHalfChanged: evaluateHover()
    onPointerInsideChanged: evaluateHover()
    onAvailableChanged: if (!available) close()
    onBlockedChanged: {
        if (blocked && !held) close();
        else evaluateHover();
    }
    onHeldChanged: {
        // Un widget abierto mientras la barra se esconde la trae de vuelta para no moverse a medio camino.
        if (held && presented && !open) open = true;
        evaluateHover();
    }

    function settle(): void {
        if (pendingHalf === "" || progress > 0.001) return;
        half = pendingHalf;
        pendingHalf = "";
    }

    function show(nextHalf): void {
        if (!available) return;
        hideTimer.stop();
        if (presented && half !== nextHalf) pendingHalf = nextHalf;
        else {
            pendingHalf = "";
            half = nextHalf;
        }
        open = true;
        settle();
    }

    function close(): void {
        dwellTimer.stop();
        hideTimer.stop();
        peekTimer.stop();
        pendingHalf = "";
        open = false;
    }

    function peek(): void {
        if (!available || blocked || held || (open && !peeking)) return;
        show("start");
        peekTimer.restart();
    }

    function hoverAllowed(): bool {
        return available && !blocked && hoveredHalf !== "" && (!held || presented);
    }

    function evaluateHover(): void {
        const target = pendingHalf || half;
        if (hoverAllowed() && (!open || hoveredHalf !== target)) dwellTimer.restart();
        else dwellTimer.stop();
        if (open && !held && !pointerInside && !peeking) hideTimer.restart();
        else hideTimer.stop();
    }

    Timer {
        id: dwellTimer
        interval: drawer.openDelay
        onTriggered: if (drawer.hoverAllowed()) drawer.show(drawer.hoveredHalf)
    }
    Timer {
        id: hideTimer
        interval: drawer.hideDelay
        onTriggered: if (!drawer.held && !drawer.pointerInside) drawer.close()
    }
    Timer {
        id: peekTimer
        interval: drawer.peekDuration
        onTriggered: if (!drawer.held && !drawer.pointerInside) drawer.close()
    }
}
