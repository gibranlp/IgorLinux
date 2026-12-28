.pragma library

const positions = [0.05, 0.28, 0.39, 0.5, 0.61, 0.72, 0.95];

// Mismo cálculo que IgorStage.qml, con espacio extra hacia adentro para gorros y orejas.
function bounds(stage, edge, position) {
    const depth = stage.size * 0.56;
    const side = edge === "left" || edge === "right";
    const width = side ? depth : stage.size;
    const height = side ? stage.size : depth;
    const roomX = stage.width - stage.left - stage.right;
    const roomY = stage.height - stage.top - stage.bottom;
    const along = (room, length) => {
        const margin = Math.min(stage.clearance, Math.max(0, (room - length) / 2));
        return margin + Math.max(0, room - length - 2 * margin) * position;
    };
    return {
        x: stage.left + (edge === "left" ? 0 : edge === "right" ? roomX - width : along(roomX, width)),
        y: stage.top + (edge === "top" ? 0 : edge === "bottom" ? roomY - height : along(roomY, height)),
        width: width, height: height
    };
}

function touches(area, panels, margin) {
    return panels.some(panel => panel.width > 0 && panel.height > 0
        && area.x < panel.x + panel.width + margin && panel.x < area.x + area.width + margin
        && area.y < panel.y + panel.height + margin && panel.y < area.y + area.height + margin);
}

function freeSpots(stage, edges, panels, margin) {
    const spots = [];
    for (const edge of edges)
        for (const position of positions)
            if (!touches(bounds(stage, edge, position), panels, margin)) spots.push({edge: edge, position: position});
    return spots;
}
