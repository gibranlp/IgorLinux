.pragma library

.import "ShellPalette.js" as Palette

// Questline guarda el color como un número del 0 al 15; aquí cada número es un tono del fondo de pantalla.
function tones(colors) {
    const accent = Palette.channels(colors.accent), alternate = Palette.channels(colors.accent_alt) || accent;
    const light = Palette.channels(colors.foreground), dark = Palette.channels(colors.background);
    if (!accent || !light || !dark) return [];
    const result = [];
    for (const blend of [0, 0.34, 0.67, 1]) {
        const base = Palette.mix(accent, alternate, blend);
        for (const tone of [base, Palette.mix(base, light, 0.5), Palette.mix(base, dark, 0.35), Palette.mix(base, dark, 0.6)]) {
            const fill = Palette.hex(tone), background = [Palette.luminance(tone)];
            const ink = Palette.minimumContrast(light, background) > Palette.minimumContrast(dark, background) ? light : dark;
            result.push({fill: fill, ink: Palette.readable(ink, background)});
        }
    }
    return result;
}

function parts(title) {
    const match = /^((?:★ )*)(?:([✓✗]) )?(?:(\d+)\. )?([\s\S]*)$/.exec(title || "");
    return {stars: match[1].length / 2, mark: match[2] === "✓" ? "done" : match[2] === "✗" ? "failed" : "", number: match[3] || "", text: match[4]};
}

// Coloca las hojas una debajo de otra y centra cada rama frente a las suyas.
function layout(branches, showHidden, measure, rowHeight, gap) {
    const known = new Set(branches.map(branch => branch.id)), children = new Map();
    for (const branch of branches) {
        if (branch.hidden && !showHidden) continue;
        const parent = known.has(branch.parent_id) ? branch.parent_id : "";
        if (!children.has(parent)) children.set(parent, []);
        children.get(parent).push(branch);
    }
    const nodes = [], lines = [];
    let row = 0, right = 0;
    const place = (branch, x) => {
        const width = measure(branch), below = children.get(branch.id) || [], open = branch.collapsed ? [] : below;
        right = Math.max(right, x + width);
        const placed = open.map(child => place(child, x + width + gap));
        const y = placed.length ? (placed[0].y + placed[placed.length - 1].y) / 2 : row++ * rowHeight;
        const node = {branch: branch, x: x, y: y, width: width, folded: branch.collapsed ? below.length : 0, children: below.length};
        nodes.push(node);
        for (const child of placed) lines.push({x: x + width, y: y, toX: child.x, toY: child.y, color: branch.color});
        return node;
    };
    for (const root of children.get("") || []) place(root, 0);
    return {nodes: nodes, lines: lines, width: right, height: row * rowHeight};
}
