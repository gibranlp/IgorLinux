import QtQuick

// Actúa un lugar del libro de Questline al ritmo del texto. El shader del atlas lo convierte en caracteres
// y cambia estos tonos por los del tema: rojo es el acento, amarillo la mezcla y azul el secundario.
Item {
    id: landmark
    required property string kind
    // Solo lo usa el árbol: de 0 a 1, qué tanto ha crecido.
    property real growth: 1
    property real clock: 0
    // Página de la historia más lo que lleva leído de ella: 2.5 es la mitad de la tercera.
    property real act: 0
    property bool active: false
    readonly property bool finished: act > 90
    readonly property int frame: active ? Math.floor(clock * 15) : -1
    readonly property color warm: "#e0584a"
    readonly property color gold: "#d8c040"
    readonly property color cool: "#4a8cd8"
    // Dónde parpadea la línea del Primer Cursor en cada dibujo que la tiene.
    readonly property var cursor: {
        if (kind === "chronicle") return Qt.rect(60, 52, 2.6, 13);
        if (kind === "terminal" && act > 0.6 && act < 1) return Qt.rect(38, 40, 4, 13);
        if (kind === "page" && act > 2.35 && act < 3.05) return Qt.rect(48, 44, 4, 18);
        return undefined;
    }
    onKindChanged: canvas.requestPaint()
    onGrowthChanged: canvas.requestPaint()
    onFrameChanged: canvas.requestPaint()
    onFinishedChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        // A media resolución: cada carácter solo alcanza a mostrar cuatro puntos por lado.
        width: Math.ceil(parent.width / 2)
        height: Math.ceil(parent.height / 2)
        scale: 2
        transformOrigin: Item.TopLeft
        renderStrategy: Canvas.Immediate
        onAvailableChanged: if (available) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (width <= 0 || height <= 0) return;
            // Todos se dibujan en un cuadro de 100 × 100 con el suelo en y = 100.
            ctx.scale(width / 100, height / 100);
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            const painter = landmark["draw_" + landmark.kind];
            if (painter) painter(ctx);
        }
    }
    Rectangle {
        visible: landmark.cursor !== undefined && landmark.clock % 1.1 < 0.65
        x: landmark.cursor ? landmark.cursor.x * landmark.width / 100 : 0
        y: landmark.cursor ? landmark.cursor.y * landmark.height / 100 : 0
        width: landmark.cursor ? landmark.cursor.width * landmark.width / 100 : 0
        height: landmark.cursor ? landmark.cursor.height * landmark.height / 100 : 0
        color: landmark.warm
    }

    // De 0 a 1 entre dos momentos de la historia.
    function beat(from, to): real {
        const value = Math.max(0, Math.min(1, (act - from) / (to - from)));
        return value * value * (3 - 2 * value);
    }
    function mix(from, to, part): real { return from + (to - from) * part; }
    function noise(seed): real {
        const value = Math.sin(seed * 127.1 + 11.7) * 43758.5453;
        return value - Math.floor(value);
    }
    function shape(ctx, color, points): void {
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.moveTo(points[0], points[1]);
        for (let index = 2; index < points.length; index += 2) ctx.lineTo(points[index], points[index + 1]);
        ctx.closePath();
        ctx.fill();
    }
    function box(ctx, color, x, y, width, height): void { ctx.fillStyle = color; ctx.fillRect(x, y, width, height); }
    function ball(ctx, color, x, y, radius): void {
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.arc(x, y, radius, 0, Math.PI * 2);
        ctx.fill();
    }
    function line(ctx, color, width, points): void {
        ctx.strokeStyle = color;
        ctx.lineWidth = width;
        ctx.beginPath();
        ctx.moveTo(points[0], points[1]);
        for (let index = 2; index < points.length; index += 2) ctx.lineTo(points[index], points[index + 1]);
        ctx.stroke();
    }
    function house(ctx, x, base, width, height, roof): void {
        box(ctx, "#8c8c8c", x, base - height, width, height);
        shape(ctx, roof, [x - 2, base - height, x + width / 2, base - height - width * 0.6, x + width + 2, base - height]);
        box(ctx, gold, x + width * 0.2, base - height * 0.75, width * 0.22, height * 0.28);
        box(ctx, "#282828", x + width * 0.56, base - height * 0.5, width * 0.26, height * 0.5);
    }

    function person(ctx, color, x, base, walking): void {
        const step = walking ? Math.sin(clock * 7) * 4 : 2.4;
        ball(ctx, color, x, base - 20, 3.8);
        line(ctx, color, 4.6, [x, base - 14, x, base - 8]);
        line(ctx, color, 2.8, [x - step, base - 1, x, base - 8, x + step, base - 1]);
    }
    function fog(ctx, x, y, width, height, count): void {
        for (let puff = 0; puff < count; puff++)
            ball(ctx, puff % 2 ? "#3c3c3c" : "#545454", x + width * noise(puff) + 2 * Math.sin(clock * 0.7 + puff),
                y + height * noise(puff + 30), 6 + 7 * noise(puff + 70));
    }

    function draw_void(ctx): void {
        // Lo que casi pasó flota sin rumbo hasta que pesa tanto que se vuelve suelo.
        const heavy = beat(1.1, 1.9);
        for (let index = 0; index < 46; index++) {
            const angle = index * 2.4 + clock * 0.12 * (1 - heavy), reach = 6 + 38 * noise(index);
            ball(ctx, index % 7 === 0 ? cool : index % 3 ? "#484848" : "#6c6c6c",
                mix(50 + Math.cos(angle) * reach, 4 + index * 2, heavy),
                mix(55 + Math.sin(angle) * reach * 0.8, 95 + 3 * noise(index + 9), heavy), 1.2 + 3 * noise(index + 60));
        }
        if (heavy > 0) shape(ctx, "#686868", [0, 100, 0, 100 - 7 * heavy, 30, 100 - 11 * heavy, 66, 100 - 8 * heavy, 100, 100 - 10 * heavy, 100, 100]);
        const ghost = finished ? 0.4 : (0.45 + 0.4 * Math.sin(clock * 1.3)) * (1 - 0.5 * heavy);
        ctx.globalAlpha = ghost;
        const lift = 3 * Math.sin(clock * 0.8);
        line(ctx, "#a8a8a8", 2, [40, 74 + lift, 40, 42 + lift, 58, 42 + lift, 58, 58 + lift]);
        ctx.globalAlpha = 1 - ghost;
        line(ctx, "#a8a8a8", 2, [64, 74 - lift, 70, 74 - lift, 70, 67 - lift, 76, 67 - lift, 76, 60 - lift]);
        ctx.globalAlpha = 1;
    }
    function draw_sprout(ctx): void {
        const rise = beat(0.55, 1.1), open = beat(1, 1.7), become = beat(2, 2.7);
        if (become > 0) tree(ctx, mix(-0.6, 0.4, become));
        shape(ctx, "#585858", [8, 100, 26, 94, 46, 92, 50, 92 + 5 * beat(0.4, 0.6) * (1 - become), 54, 92, 74, 94, 92, 100]);
        // La mujer que se levantó a arrancar una hierba.
        if (act < 1) {
            const bend = beat(0.25, 0.4) - beat(0.45, 0.55);
            ctx.globalAlpha = 1 - beat(0.7, 0.95);
            line(ctx, "#d8d8d8", 7, [22, 92, 22 + 2 * bend, 78, 22 + 12 * bend, 66 + 6 * bend]);
            ball(ctx, "#ffffff", 22 + 16 * bend, 54 + 10 * bend, 6.5);
            line(ctx, gold, 2, [36, 94 - 14 * beat(0.4, 0.55), 38, 86 - 14 * beat(0.4, 0.55)]);
            ctx.globalAlpha = 1;
        }
        if (rise > 0 && become < 1) {
            const sway = 1.5 * Math.sin(clock * 1.1) * rise;
            ctx.globalAlpha = 1 - become;
            ctx.save();
            ctx.translate(50, 94); ctx.scale(rise, rise); ctx.translate(-50, -94);
            line(ctx, gold, 4, [50, 94, 49, 70, 52 + sway, 52]);
            ctx.fillStyle = gold;
            for (const side of [-1, 1]) {
                const wide = side * mix(0.25, 1, open), droop = mix(-14, 0, open);
                ctx.beginPath();
                ctx.moveTo(51 + sway, 60);
                ctx.quadraticCurveTo(51 + wide * 10 + sway, 32 + droop, 51 + wide * 36 + sway, 36 + droop);
                ctx.quadraticCurveTo(51 + wide * 28 + sway, 60, 51 + sway, 60);
                ctx.fill();
            }
            ctx.restore();
            ctx.globalAlpha = 1;
        }
        if (act > 2.6) fog(ctx, 100 - 18 * beat(2.6, 3), 50, 16, 46, 10);
    }
    function draw_chronicle(ctx): void {
        // Cerrado al principio; se abre, espera en blanco y escribe cuando la niña regresa.
        const open = beat(0.5, 0.9), wide = mix(26, 44, open);
        shape(ctx, "#3a3a3a", [50 - wide, 92, 50 - wide, 44, 50, 44 + 8 * open, 50 + wide, 44, 50 + wide, 92, 50, 92 + 8 * open]);
        if (open > 0) {
            shape(ctx, "#e8e8e8", [48 - 37 * open, 86, 48 - 37 * open, 40, 48, 48, 48, 94]);
            shape(ctx, "#d0d0d0", [52 + 37 * open, 86, 52 + 37 * open, 40, 52, 48, 52, 94]);
        } else for (const y of [50, 86]) line(ctx, "#6a6a6a", 2, [28, y, 72, y]);
        for (let row = 0; row < 5; row++) {
            const ink = beat(1.55 + row * 0.12, 1.7 + row * 0.12), more = beat(2.1 + row * 0.14, 2.25 + row * 0.14);
            if (ink > 0) line(ctx, "#606060", 1.8, [16, 51 + row * 7, mix(16, 43 - row % 3 * 5, ink), mix(51, 56, ink) + row * 7]);
            if (more > 0 && row) line(ctx, "#606060", 1.8, [57, 58 + row * 7, mix(57, 84 - row % 2 * 6, more), mix(58, 53, more) + row * 7]);
        }
        if (act > 1 && act < 2.2) {
            const x = mix(98, 66, beat(1, 1.5));
            ctx.globalAlpha = 1 - beat(2, 2.2);
            person(ctx, "#e8e8e8", x, 40, act < 1.5);
            box(ctx, cool, x - 10, 28, 6, 5);
            line(ctx, gold, 2, [x - 7, 28, x - 7, 22]);
            ctx.globalAlpha = 1;
        }
        const light = beat(1.5, 2.2);
        for (let ray = 0; ray < 5 && light > 0; ray++) {
            const reach = light * (0.8 + 0.2 * Math.sin(clock * 2 + ray));
            line(ctx, gold, 1.8, [50 + (ray - 2) * 9, 34, 50 + (ray - 2) * (9 + 7 * reach), 34 - 20 * reach]);
        }
    }
    function draw_archive(ctx): void {
        shape(ctx, "#a0a0a0", [4, 34, 50, 8, 96, 34]);
        box(ctx, "#5a5a5a", 8, 34, 84, 60);
        box(ctx, "#b8b8b8", 4, 94, 92, 6);
        const filled = 6 + 62 * beat(0, 2.6), marked = 73 * beat(1, 3.2);
        for (let shelf = 0; shelf < 4; shelf++) {
            for (let book = 0; book < 17; book++) {
                const order = (shelf * 17 + book) * 29 % 68;
                if (order >= filled) continue;
                const tall = 7 + 4 * noise(shelf * 20 + book), x = 12 + book * 4.5, y = 48 + shelf * 14;
                box(ctx, [warm, gold, cool, "#d8d8d8"][Math.floor(noise(shelf * 31 + book) * 4)], x, y - tall, 3.5, tall);
                // Las tiras que marcan a dónde pensaban volver.
                if (order * 1.6 < marked) box(ctx, "#ffffff", x + 1, y - tall - 3 - Math.sin(clock * 2 + order), 1.6, 4);
            }
            box(ctx, "#202020", 10, 48 + shelf * 14, 80, 1.8);
        }
        // Al final ya no caben y se amontonan afuera.
        for (let extra = 0; extra < 16 * beat(4, 5); extra++)
            box(ctx, ["#d8d8d8", warm, "#a8a8a8"][extra % 3], (extra % 2 ? 80 : 4) + extra % 4 * 1.5, 96 - Math.floor(extra / 2) * 4, 14, 3);
        if (act > 3.6) fog(ctx, 96 - 14 * beat(3.6, 5), 10, 16, 80, 10);
    }
    // `built` va de 0 a 1: cuánto del claro ya se puede cruzar.
    function bridge(ctx, built, shake): void {
        shape(ctx, "#6c6c6c", [0, 52, 22, 52, 28, 74, 24, 100, 0, 100]);
        shape(ctx, "#6c6c6c", [100, 52, 78, 52, 72, 74, 76, 100, 100, 100]);
        const wave = Math.sin(clock * 2) * 1.6;
        line(ctx, cool, 3, [30, 96 + wave, 42, 93 - wave, 54, 97 + wave, 70, 94 - wave]);
        for (const [from, to] of built >= 1 ? [[0, 100]] : [[0, 36 + 32 * built], [68, 100]]) {
            const drop = to < 100 ? shake : 0;
            box(ctx, "#c8c8c8", from, 46 + drop, to - from, 6);
            line(ctx, gold, 2, [from, 34, to, 34 + drop]);
            for (let post = from + 3; post < to; post += 9) line(ctx, gold, 2, [post, 34, post, 46]);
        }
        if (built >= 1) for (const x of [22, 50]) {
            ctx.strokeStyle = "#c8c8c8"; ctx.lineWidth = 4;
            ctx.beginPath(); ctx.arc(x + 14, 68, 14, Math.PI, 0); ctx.stroke();
        }
    }
    function draw_broken(ctx): void {
        bridge(ctx, 0, 0);
        // Llega a la orilla, mira el hueco y se regresa a dar la vuelta.
        const trip = clock * 0.16 % 1, there = trip < 0.4 ? trip / 0.4 : trip < 0.55 ? 1 : (1 - trip) / 0.45;
        person(ctx, "#f0f0f0", mix(3, 30, there), 46, trip < 0.4 || trip > 0.55);
        // Los permisos se juntan en el aire donde debía ir el puente.
        const sheets = 1 + 13 * beat(0.1, 1.7);
        for (let sheet = 0; sheet < Math.floor(sheets); sheet++)
            box(ctx, sheet % 4 === 3 ? warm : "#f0f0f0", 40 + sheet % 4 * 6 + 2 * Math.sin(clock + sheet),
                30 - Math.floor(sheet / 4) * 9 + sheet % 2 * 4 + 1.5 * Math.sin(clock * 1.4 + sheet * 2), 5, 7);
        if (act > 1.3) fog(ctx, 100 - 20 * beat(1.3, 2), 0, 18, 40, 12);
    }
    function draw_gorge(ctx): void {
        const wind = beat(1, 1.3) * (1 - beat(2.2, 2.6));
        const built = act < 1 ? 0.15 * beat(0.6, 1) : act < 2 ? mix(0.15, 0.55, beat(1, 1.5)) : mix(0.55, 1, beat(2.3, 2.7));
        bridge(ctx, built, wind * (Math.sin(clock * 9) * 1.2 + 4 * beat(1.7, 1.8)));
        shape(ctx, "#ffffff", [0, 52, 0, 40, 10, 43, 20, 50, 22, 53]);
        shape(ctx, "#ffffff", [100, 52, 100, 40, 90, 43, 80, 50, 78, 53]);
        for (const x of [14, 38, 62, 86]) {
            if ((x === 38 || x === 62) && built < 1) continue;
            line(ctx, "#909090", 2, [x, 34, x, 20]);
            ball(ctx, wind > 0.3 && Math.sin(clock * 11 + x) > 0 ? "#605040" : warm, x, 16, 4);
        }
        // Las seis personas bajo la lona, y luego el primer convoy.
        const meeting = beat(1.95, 2.1) * (1 - beat(2.55, 2.7));
        if (meeting > 0) {
            ctx.globalAlpha = meeting;
            shape(ctx, cool, [0, 28, 18, 18, 36, 28]);
            for (let who = 0; who < 6; who++) person(ctx, who % 2 ? "#e8e8e8" : gold, 3 + who * 6, 46, false);
            ctx.globalAlpha = 1;
        }
        if (built >= 1) for (let cart = 0; cart < 3; cart++) {
            const x = finished ? 24 + cart * 24 : beat(2.7, 3) * 80 + 4 - cart * 22 + 22;
            if (x < 0) continue;
            box(ctx, gold, x, 37, 11, 6);
            for (const wheel of [2, 9]) ball(ctx, "#404040", x + wheel, 44.5, 2);
        }
        for (let flake = 0; flake < 34; flake++) {
            const fall = (noise(flake + 40) + clock * (0.05 + 0.05 * noise(flake + 7)) * (1 + wind)) % 1;
            ball(ctx, "#ffffff", ((noise(flake) - fall * 0.9 * wind + 1) % 1) * 100, fall * 60, 1);
        }
    }
    function draw_school(ctx): void {
        const sunk = beat(1.35, 1.75), gather = beat(0.35, 1), leave = beat(1.85, 2);
        ctx.save();
        ctx.translate(50, 94 + 10 * sunk);
        ctx.rotate(0.09 * sunk);
        ctx.scale(0.86, 0.86);
        ctx.translate(-50, -100);
        house(ctx, 16, 100, 68, 40, warm);
        box(ctx, "#a8a8a8", 43, 8, 14, 20);
        shape(ctx, warm, [40, 9, 50, -4, 60, 9]);
        ball(ctx, gold, 50, 19, 4.5);
        ctx.restore();
        shape(ctx, "#505050", [2, 100, 8, 92, 40, 95, 70, 90, 98, 100]);
        // El tablero de avisos, del que se sueltan los pendientes.
        line(ctx, "#909090", 2.4, [8, 94, 8, 66]);
        box(ctx, "#707070", 1, 54, 15, 14);
        if (leave < 1) for (let note = 0; note < 40; note++) {
            const loose = Math.max(0, Math.min(1, gather * 1.6 - note * 0.015));
            // Con ellos se arma una figura que le pone la mano encima a la escuela.
            const arm = note > 27, along = (note - 28) / 11, turn = note * 2.4, reach = Math.sqrt(note / 28);
            const goalX = arm ? mix(82, 58, along * beat(1, 1.3)) : 86 + Math.cos(turn) * reach * 10;
            const goalY = arm ? mix(34, 14 + 8 * sunk, along * beat(1, 1.3)) : 46 + Math.sin(turn) * reach * 34;
            ctx.globalAlpha = 1 - leave;
            box(ctx, note % 6 === 0 ? warm : note % 2 ? "#f0f0f0" : "#b0b0b0",
                mix(2 + note % 4 * 3.4, goalX + 1.5 * Math.sin(clock * 2 + note), loose),
                mix(55 + note % 3 * 4, goalY + 1.5 * Math.cos(clock * 1.7 + note), loose) - 16 * Math.sin(loose * Math.PI), 4, 4.4);
            ctx.globalAlpha = 1;
        }
    }
    function draw_lanterns(ctx): void {
        // La niebla cruza la línea y luego, con tres tareas cumplidas, pierde un poco de terreno.
        const edge = mix(mix(84, 18, beat(0, 0.9)), 52, beat(1.2, 1.9));
        [[14, 24], [40, 34], [64, 46]].forEach(([x, y], index) => {
            const lit = edge > x - 6 || act > 1.25 + index * 0.2;
            const flicker = 0.75 + 0.25 * Math.sin(clock * (5 + index) + index * 2);
            line(ctx, "#a0a0a0", 3, [x, 100, x, y, x + 9, y]);
            box(ctx, "#d0d0d0", x + 4, y + 3, 10, 3);
            if (lit) {
                ctx.globalAlpha = 0.3 * flicker;
                ball(ctx, gold, x + 9, y + 12, 13);
                ctx.globalAlpha = 1;
            }
            box(ctx, lit ? gold : "#383838", x + 5, y + 6, 8, 12);
            box(ctx, "#d0d0d0", x + 4, y + 18, 10, 2.5);
        });
        fog(ctx, edge, 28, 100 - edge + 10, 66, Math.round(8 + (100 - edge) * 0.35));
    }
    readonly property var pixels: ({
        H: "101101111101101", E: "111100110100111", L: "100100100100111", O: "111101101101111",
        W: "101101111111101", R: "110101110101101", D: "110101101101110"
    })
    function word(ctx, color, text, x, y, wide, tall): void {
        for (let letter = 0; letter < text.length; letter++)
            for (let dot = 0; dot < 15; dot++)
                if (pixels[text[letter]][dot] === "1")
                    box(ctx, color, x + (letter * 4 + dot % 3) * wide, y + Math.floor(dot / 3) * tall, wide + 0.2, tall + 0.2);
    }
    function draw_page(ctx): void {
        const found = beat(2, 2.35), light = beat(3.35, 3.8);
        box(ctx, "#808080", 10, 88, 80, 5);
        for (const x of [14, 82]) box(ctx, "#808080", x, 92, 4, 8);
        for (let ray = 0; ray < 9 && light > 0; ray++) {
            const angle = Math.PI * (1.08 + ray * 0.105), reach = light * (48 + 5 * Math.sin(clock * 2 + ray * 2));
            line(ctx, gold, 2, [50 + Math.cos(angle) * 40, 50 + Math.sin(angle) * 40, 50 + Math.cos(angle) * reach, 50 + Math.sin(angle) * reach]);
        }
        if (found > 0) {
            ctx.globalAlpha = found;
            shape(ctx, "#f2f2f2", [22, 12, 78, 12, 78, 84, 22, 84]);
            box(ctx, "#2c2c2c", 26, 16, 48, 64);
            ctx.globalAlpha = 1;
            const typed = Math.floor(10 * Math.max(0, Math.min(1, (act - 3.05) / 0.3)));
            word(ctx, "#ffffff", "HELLO".slice(0, typed), 27.5, 22, 2.35, 4.2);
            word(ctx, gold, "WORLD".slice(0, Math.max(0, typed - 5)), 27.5, 52, 2.35, 4.2);
        }
        // Las cartas llenan el cuarto; luego salen de una en una.
        const arrived = 6 + 24 * beat(0, 0.9), delivered = 25 * Math.max(0, Math.min(1, act - 1));
        for (let letter = 0; letter < arrived; letter++) {
            const pile = letter % 3, home = [3, 34, 66][pile] * (1 - found) + 2 * found;
            const go = Math.max(0, Math.min(1, delivered - (arrived - 1 - letter)));
            if (go >= 1) continue;
            const x = mix(home + Math.floor(letter / 3) % 2 * 2, 104, go);
            const y = (found > 0 ? 82 - letter * 6 : 83 - Math.floor(letter / 3) * 6.4) - 26 * Math.sin(go * Math.PI);
            box(ctx, "#c8c8c8", x, y, 20, 4.8);
            box(ctx, warm, x + 9, y + 1, 2.5, 2.8);
        }
    }
    function tree(ctx, grown): void {
        const size = 0.45 + 0.55 * grown, top = 100 - 78 * size;
        // Raíces y tronco.
        for (let root = -3; root <= 3; root++)
            if (root) line(ctx, "#8a8a8a", 3.4 * size, [50, 90, 50 + root * 7 * size, 96, 50 + root * 14 * size, 100]);
        shape(ctx, "#a4a4a4", [50 - 9 * size, 99, 50 - 5 * size, Math.max(78, top + 40 * size), 50 - 4 * size, top + 26 * size,
            50 + 4 * size, top + 26 * size, 50 + 5 * size, Math.max(78, top + 40 * size), 50 + 9 * size, 99]);
        for (const [x, y] of [[-30, 22], [-16, 8], [16, 6], [31, 20]])
            line(ctx, "#a4a4a4", 3.6 * size, [50, top + 48 * size, 50 + x * size, top + y * size + 8 * size]);
        // La copa: hojas de tres tonos, más tupida entre más ha crecido. `leaves` lleva decimales para que no brinque.
        const leaves = Math.max(14, 70 + 150 * grown);
        for (let leaf = 0; leaf < leaves; leaf++) {
            const angle = leaf * 2.39996, reach = Math.sqrt((leaf + 0.5) / Math.max(leaves, leaf + 0.5));
            const breeze = 0.9 * Math.sin(clock * 1.2 + leaf * 0.35);
            const x = 50 + (Math.cos(angle) * reach * 45 + breeze) * size;
            const y = top + 18 * size + Math.sin(angle) * reach * (Math.sin(angle) > 0 ? 19 : 28) * size;
            const tone = noise(leaf), fresh = Math.min(1, leaves - leaf);
            ball(ctx, tone < 0.62 ? gold : tone < 0.82 ? cool : tone < 0.94 ? "#e8e8e8" : warm, x, y, (2.4 + 2.4 * noise(leaf + 9)) * size * fresh);
        }
    }
    // Una hoja nueva que brilla al abrirse.
    function newLeaf(ctx, x, y, born): void {
        if (born <= 0) return;
        const glow = 1 - Math.abs(born * 2 - 1);
        ctx.globalAlpha = 0.45 * glow;
        ball(ctx, "#ffffff", x, y, 9 * glow);
        ctx.globalAlpha = 1;
        ball(ctx, born < 0.9 ? "#ffffff" : warm, x, y, 4 * born);
    }
    function draw_tree(ctx): void {
        if (growth < 0.5) {
            // La fundación: el árbol responde cuando cuentan lo que sí terminaron.
            tree(ctx, mix(0.12, growth, beat(2, 4)));
            const size = 0.45 + 0.55 * mix(0.12, growth, beat(2, 4));
            newLeaf(ctx, 50 + 22 * size, 100 - 70 * size, beat(2.6, 2.95));
            for (let who = 0; who < 6; who++) {
                const here = beat(1.6 + who * 0.08, 2 + who * 0.08);
                if (here > 0) person(ctx, who % 2 ? "#e8e8e8" : cool, mix(who < 3 ? -6 : 106, [6, 15, 24, 76, 85, 94][who], here), 100, here < 1);
            }
            // Una línea de aventuras: cada paso sale del anterior.
            for (let quest = 0; quest < 5; quest++) {
                const done = beat(3.5 + quest * 0.08, 3.58 + quest * 0.08);
                if (done > 0 && quest) line(ctx, "#ffffff", 1.6, [14 + (quest - 1) * 18, 9, 14 + (quest - 1 + done) * 18, 9]);
                if (done > 0) ball(ctx, gold, 14 + quest * 18, 9, 4 * done);
            }
            return;
        }
        // Agua, magia y rituales no le hacen nada; un pestillo arreglado sí.
        const grown = mix(0.5, growth, beat(2.2, 4)), size = 0.45 + 0.55 * grown;
        tree(ctx, grown);
        if (act < 1) for (let drop = 0; drop < 16; drop++) {
            const fall = (noise(drop) + clock * 0.3) % 1, fancy = act > 0.5;
            ctx.globalAlpha = 1 - beat(0.85, 1);
            if (fancy) ball(ctx, drop % 2 ? warm : "#ffffff", 50 + Math.cos(clock + drop * 0.8) * 46, 60 + Math.sin(clock + drop * 0.8) * 34, 2);
            else line(ctx, cool, 2, [noise(drop + 5) * 100, fall * 90, noise(drop + 5) * 100, fall * 90 + 6]);
            ctx.globalAlpha = 1;
        }
        if (act > 1) person(ctx, "#f0f0f0", mix(-6, 20, beat(1, 1.4)), 100, act < 1.4);
        [[0.55, 1.75], [-0.5, 2.15], [0.1, 2.4], [-0.2, 2.6], [0.75, 2.75]].forEach(([side, start], index) =>
            newLeaf(ctx, 50 + side * 44 * size, 100 - (62 + index % 3 * 8) * size, beat(start, start + 0.25)));
    }
    function draw_council(ctx): void {
        tree(ctx, mix(0.82, 1, beat(1.2, 2)));
        // Las seis marcas junto a las raíces: llegan juntas y se encienden de una en una.
        for (let stone = 0; stone < 6; stone++) {
            const x = 5 + stone * 15 + (stone > 2 ? 9 : 0), up = beat(0.1 + stone * 0.1, 0.35 + stone * 0.1), y = 16 * (1 - up);
            const lit = beat(1.1 + stone * 0.1, 1.2 + stone * 0.1), tint = [warm, gold, cool][stone % 3];
            if (lit > 0) {
                ctx.globalAlpha = 0.55 * lit;
                line(ctx, tint, 1.8, [x + 3, 86, mix(x + 3, 50, lit), mix(86, 62, lit)]);
                ctx.globalAlpha = 1;
            }
            shape(ctx, "#c8c8c8", [x, 100, x, 90 + y, x + 3, 86 + y, x + 6, 90 + y, x + 6, 100]);
            if (up >= 1) box(ctx, lit > 0 ? tint : "#505050", x + 1.8, 91, 2.6, 5);
        }
    }
    function draw_scale(ctx): void {
        // Los registros casi cuadran, pero la balanza dice otra cosa hasta que alguien rastrea cada costal.
        const lean = 7 * beat(1, 1.5) * (1 - beat(2.4, 2.9)) + 2.4 * Math.sin(clock * 1.1) * (1 - beat(2.8, 3.2));
        box(ctx, "#b0b0b0", 47.5, 18, 5, 72);
        shape(ctx, "#b0b0b0", [28, 100, 34, 90, 66, 90, 72, 100]);
        ball(ctx, gold, 50, 16, 5);
        line(ctx, gold, 3.4, [14, 32 - lean, 50, 24, 86, 32 + lean]);
        for (const [x, y] of [[14, -lean], [86, lean]]) {
            line(ctx, "#909090", 1.6, [x, 32 + y, x - 12, 60 + y]);
            line(ctx, "#909090", 1.6, [x, 32 + y, x + 12, 60 + y]);
            shape(ctx, gold, [x - 15, 60 + y, x + 15, 60 + y, x + 8, 70 + y, x - 8, 70 + y]);
        }
        // Un costal de grano contra un renglón del libro de cuentas.
        shape(ctx, "#d8d8d8", [5, 60 - lean, 7, 46 - lean, 12, 43 - lean, 17, 43 - lean, 21, 46 - lean, 23, 60 - lean]);
        box(ctx, "#f0f0f0", 78, 45 + lean, 16, 15);
        for (let row = 0; row < 3; row++) {
            const written = beat(row * 0.25, 0.25 + row * 0.25);
            if (written > 0) line(ctx, act > 2.2 ? gold : warm, 1.4, [80, 49 + row * 4 + lean, mix(80, 91, written), 49 + row * 4 + lean]);
        }
        // El grano por fin se mueve.
        if (act > 2.4 && !finished) for (let sack = 0; sack < 5; sack++) {
            const x = (act - 2.4) * 110 - sack * 16;
            if (x < -4 || x > 100) continue;
            shape(ctx, "#d8d8d8", [x, 100, x + 1, 92, x + 5, 89, x + 9, 92, x + 10, 100]);
        }
    }
    function bell(ctx, x, y, ringing): void {
        ctx.save();
        ctx.translate(x, y);
        if (ringing) ctx.rotate(0.45 * Math.sin(clock * 9 + x));
        shape(ctx, gold, [-5, 10, -3, 2, 0, 0, 3, 2, 5, 10]);
        ball(ctx, gold, 0, 11, 1.8);
        ctx.restore();
    }
    function draw_terminal(ctx): void {
        // La torre del reloj arriba y la terminal despierta debajo.
        const awake = beat(0.45, 0.7), rings = act > 1.3 && act < 1.75;
        shape(ctx, "#8c8c8c", [36, 22, 50, 2, 64, 22]);
        shape(ctx, "#a0a0a0", [14, 100, 20, 24, 80, 24, 86, 100]);
        // Pidió una campana y sonaron tres; con la segunda orden suena la que era.
        [[24, 8], [50, 8], [76, 8]].forEach(([x, y], index) => bell(ctx, x, y, rings || index === 2 && act > 1.85 && act < 2));
        box(ctx, awake > 0 ? "#1c1c1c" : "#707070", 27, 32, 46, 38);
        if (awake > 0) {
            if (act >= 1 || finished) line(ctx, act > 3 ? warm : cool, 2.6, [31, 38, 36, 42, 31, 46]);
            for (let row = 0; row < 3; row++) {
                const written = beat(1 + row * 0.42, 1.25 + row * 0.42);
                if (written > 0) line(ctx, act > 3 ? warm : cool, 2, [row ? 32 : 41, 42 + row * 9, mix(row ? 32 : 41, 66 - row * 8, written), 42 + row * 9]);
            }
        }
        for (let row = 0; row < 3; row++)
            for (let key = 0; key < 8; key++) {
                const pressed = awake >= 1 && active && act < 2.2 && Math.floor(clock * 6) % 24 === (row * 8 + key) * 7 % 24;
                box(ctx, pressed ? "#ffffff" : "#404040", 27 + key * 6, 76 + row * 6, 4, 3.6);
            }
        // Merrowick: todos los pendientes del pueblo entregados al mismo tiempo.
        if (act > 2 && act < 3) for (let load = 0; load < 14; load++) {
            const run = (act - 2) * 2.6 - load * 0.12;
            if (run < 0 || run > 1) continue;
            box(ctx, [warm, cool, "#e8e8e8"][load % 3], run * 104 - 6, 92 - load % 4 * 9, 8 + load % 3 * 3, 7);
        }
    }
    function draw_library(ctx): void {
        // Nadie la planeó: le van saliendo pisos.
        const floors = 1 + 3 * beat(0.1, 2.8);
        for (let wing = 0; wing < 4; wing++) {
            const up = Math.max(0, Math.min(1, floors - wing));
            if (up <= 0) continue;
            const inset = wing * 11, base = 100 - wing * 20, tall = 20 * up;
            box(ctx, wing % 2 ? "#989898" : "#787878", 4 + inset, base - tall, 92 - inset * 2, tall);
            box(ctx, "#d8d8d8", 2 + inset, base - tall - 1, 96 - inset * 2, 2.4);
            if (up > 0.8) for (let window = 0; window < 8 - wing * 2; window++)
                box(ctx, noise(window + wing * 9 + Math.floor(clock * 0.5 + window * 0.3)) < 0.25 ? "#303030" : [gold, cool, warm][(window + wing) % 3],
                    9 + inset + window * 11, base - 15, 5, 10);
        }
        // El ojo de los Sabios se abre sobre lo que lleve construido y busca algo.
        const y = 90 - 20 * floors, blink = active && clock % 5 > 4.8 ? 0.1 : 1, lid = 14 * beat(0.6, 1.1) * blink;
        ctx.fillStyle = "#f0f0f0";
        ctx.beginPath(); ctx.moveTo(34, y); ctx.quadraticCurveTo(50, y - lid, 66, y); ctx.quadraticCurveTo(50, y + lid, 34, y); ctx.fill();
        if (lid > 6) ball(ctx, cool, 50 + (act < 3 ? 5 * Math.sin(clock * 0.9) : 0), y + 3 * beat(3, 3.4), 4.6);
    }
    function draw_workshop(ctx): void {
        // Un barril de Sella y sus marcas de cada mañana.
        shape(ctx, "#a8a8a8", [16, 100, 10, 76, 16, 50, 52, 50, 58, 76, 52, 100]);
        for (const x of [25, 34, 43]) line(ctx, "#606060", 1.4, [x, 52, x, 99]);
        [57, 75, 91].forEach((y, hoop) => {
            const fitted = beat(0.3 + hoop * 0.45, 0.6 + hoop * 0.45), left = y === 75 ? 11 : 14, right = y === 75 ? 57 : 54;
            if (fitted > 0) line(ctx, warm, 3.4, [left, y, mix(left, right, fitted), y]);
        });
        box(ctx, "#707070", 62, 14, 34, 52);
        const mornings = act < 2 ? 1 + 3 * beat(1, 1.6) : 4 + 11 * beat(2, 2.9);
        for (let mark = 0; mark < Math.floor(mornings); mark++) {
            const x = 66 + mark % 5 * 5, y = 18 + Math.floor(mark / 5) * 16;
            line(ctx, gold, 2, mark % 5 === 4 ? [x - 17, y + 11, x + 2, y] : [x, y, x, y + 11]);
        }
        // Golpea con ganas o sin ellas; en la cuarta mañana casi no se levanta.
        const tired = beat(1.3, 1.5) * (1 - beat(1.65, 1.75)), working = active && act < 3.4;
        const swing = working ? (1 - tired) * -0.9 * Math.max(0, Math.sin(clock * 3.4)) : 0;
        ctx.save();
        ctx.translate(70, 98); ctx.rotate(swing);
        line(ctx, "#c8c8c8", 4, [0, 0, 14, -20]);
        shape(ctx, "#e8e8e8", [6, -26, 16, -30, 24, -18, 15, -13]);
        ctx.restore();
        if (working && tired < 0.2 && Math.sin(clock * 3.4) < 0 && Math.sin(clock * 3.4) > -0.5)
            for (const [x, y] of [[94, 70], [98, 78], [96, 90]]) ball(ctx, "#ffffff", x, y, 1.8);
    }
    function draw_town(ctx): void {
        // La reforma acomoda todo derechito y nadie encuentra el pan; tres abuelas lo regresan a su lugar.
        const tidy = beat(2, 2.35) * (1 - beat(3.1, 3.5)), bread = 1 - beat(2.3, 2.5) + beat(3.4, 3.7);
        [[2, 24, 30, cool, 0], [74, 24, 28, cool, 80], [20, 24, 46, warm, 20], [58, 22, 52, gold, 60], [40, 24, 26, warm, 40]]
            .forEach(([x, width, height, roof, slot]) => house(ctx, mix(x, slot + 1, tidy), 100, mix(width, 16, tidy), mix(height, 34, tidy), roof));
        const flood = beat(1.15, 1.45) * (1 - beat(1.75, 1.95));
        if (flood > 0) {
            ctx.globalAlpha = 0.85;
            const level = 100 - 20 * flood, wave = Math.sin(clock * 3) * 2;
            shape(ctx, cool, [0, 100, 0, level + wave, 25, level - wave, 50, level + wave, 75, level - wave, 100, level + wave, 100, 100]);
            ctx.globalAlpha = 1;
            const boat = 100 - clock * 9 % 110;
            shape(ctx, "#e8e8e8", [boat, level - 5, boat + 16, level - 5, boat + 12, level + 1, boat + 4, level + 1]);
        }
        if (bread > 0) {
            ctx.globalAlpha = bread;
            ctx.fillStyle = gold;
            ctx.beginPath(); ctx.moveTo(30, 28); ctx.quadraticCurveTo(50, 2, 70, 28); ctx.closePath(); ctx.fill();
            for (const x of [42, 50, 58]) line(ctx, "#404040", 1.8, [x, 24, x + 3, 18]);
            for (let steam = 0; steam < 3; steam++) {
                const up = (clock * 0.5 + steam / 3) % 1;
                ctx.globalAlpha = bread * (1 - up);
                ball(ctx, "#e8e8e8", 42 + steam * 8 + 2 * Math.sin(clock * 2 + steam), 13 - up * 11, 1.8);
            }
            ctx.globalAlpha = 1;
        }
        if (act > 3 && act < 3.9) for (let who = 0; who < 3; who++)
            person(ctx, "#ffffff", mix(-6, 26 + who * 22, beat(3, 3.4)) - (1 - beat(3, 3.4)) * who * 8, 100, act < 3.4);
    }
    function draw_timer(ctx): void {
        // Una vuelta de la manecilla, suena la campana, descansa y otra vez.
        const running = act >= 1 && act < 2, spin = running ? act % 0.5 / 0.42 : 1, rings = running && spin > 1 || act > 3.5 && act < 3.65;
        ctx.save();
        if (rings) { ctx.translate(50, 90); ctx.rotate(0.08 * Math.sin(clock * 24)); ctx.translate(-50, -90); }
        ball(ctx, warm, 50, 62, 34);
        ball(ctx, warm, 36, 60, 24);
        ball(ctx, warm, 64, 60, 24);
        ball(ctx, "#f0f0f0", 50, 64, 20);
        const angle = Math.PI * 2 * (running ? Math.min(1, spin) : act < 1 ? clock * 0.35 % 1 : 0) - Math.PI / 2;
        if (running && spin < 1) {
            ctx.fillStyle = gold;
            ctx.beginPath(); ctx.moveTo(50, 64); ctx.arc(50, 64, 18, -Math.PI / 2, angle); ctx.closePath(); ctx.fill();
        }
        line(ctx, "#202020", 3, [50, 64, 50 + Math.cos(angle) * 14, 64 + Math.sin(angle) * 14]);
        for (let tick = 0; tick < 12; tick++)
            ball(ctx, "#606060", 50 + Math.cos(tick * Math.PI / 6) * 16.5, 64 + Math.sin(tick * Math.PI / 6) * 16.5, 1.3);
        shape(ctx, gold, [50, 30, 34, 36, 40, 26, 28, 20, 45, 21, 50, 8, 55, 21, 72, 20, 60, 26, 66, 36]);
        ctx.restore();
        if (rings) for (const side of [-1, 1]) for (const reach of [40, 46])
            line(ctx, "#ffffff", 1.8, [50 + side * reach, 48, 50 + side * (reach + 1.5), 60, 50 + side * reach, 72]);
        // Nueve promesas para la misma fiesta: Oren se queda con las que sí importan.
        if (act >= 2 && act < 3.2) for (let promise = 0; promise < 9; promise++) {
            const kept = promise % 3 === 0, gone = kept ? 0 : beat(2.45 + promise * 0.04, 2.6 + promise * 0.04);
            ctx.globalAlpha = beat(2 + promise * 0.03, 2.1 + promise * 0.03) * (1 - gone) * (1 - beat(3, 3.2));
            box(ctx, kept && act > 2.6 ? gold : "#c8c8c8", 4 + promise * 10.4, 2 + 14 * gone, 8, 8);
            ctx.globalAlpha = 1;
        }
    }
    function draw_table(ctx): void {
        box(ctx, "#8c8c8c", 4, 62, 92, 6);
        for (const x of [12, 82]) box(ctx, "#5c5c5c", x, 68, 6, 32);
        // Cada quien pone sobre la mesa lo suyo, discuten, y de ahí salen seis caminos.
        const argue = beat(1, 1.15) * (1 - beat(1.85, 2));
        const put = [
            () => shape(ctx, warm, [8, 62, 8, 53, 17, 56, 26, 53, 26, 62]),
            () => line(ctx, "#e8e8e8", 3, [32, 60, 32, 48, 40, 48]),
            () => { for (const [x, y] of [[48, 59], [55, 59], [51.5, 53]]) ball(ctx, gold, x, y, 3.2); },
            () => shape(ctx, "#d0d0d0", [61, 62, 61, 45, 65, 48, 69, 45, 69, 62]),
            () => shape(ctx, "#e8e8e8", [73, 44, 82, 44, 77.5, 53, 82, 62, 73, 62, 77.5, 53]),
            () => { box(ctx, cool, 85, 50, 11, 12); if (clock % 1 < 0.6) ball(ctx, "#ffffff", 90.5, 56, 2.4); }
        ];
        put.forEach((draw, item) => {
            const landed = beat(0.1 + item * 0.12, 0.25 + item * 0.12), x = [17, 36, 51, 65, 77.5, 90.5][item];
            if (landed <= 0) return;
            const path = beat(2.1 + item * 0.1, 2.35 + item * 0.1), tint = [warm, gold, cool][item % 3], end = 8 + item * 16.8;
            if (path > 0) {
                line(ctx, tint, 2.2, [x, 42, mix(x, end, path), mix(42, 12, path)]);
                if (path >= 1) shape(ctx, tint, [end - 5, 14, end - 5, 3, end + 5, 3, end + 5, 14, end, 10]);
            }
            ctx.save();
            ctx.translate(0, -50 * (1 - landed) - argue * 5 * Math.max(0, Math.sin(clock * 6 + item * 2.1)));
            draw();
            ctx.restore();
        });
    }
    function draw_coins(ctx): void {
        // El oro amontonado no sirve; tendido como camino, sí.
        const spent = beat(2, 2.6);
        let number = 0;
        [[20, 5], [42, 9], [64, 6], [84, 3]].forEach(([x, count]) => {
            for (let coin = 0; coin < count; coin++, number++) {
                const land = beat(1 + number * 0.018, 1.12 + number * 0.018);
                if (land <= 0) continue;
                const left = mix(x - 9, number * 4.4 - 4, spent), y = mix(95 - coin * 7 - 90 * (1 - land), 93 + number % 2 * 3, spent);
                box(ctx, gold, left, y, 18 - 8 * spent, 5 - spent);
                box(ctx, "#404040", left, y + 4.4 - spent, 18 - 8 * spent, 1);
            }
        });
        const crown = 1 - beat(2, 2.4), drop = 12 * Math.sin(clock) * 0.15;
        if (crown > 0) {
            ctx.globalAlpha = crown;
            ctx.save(); ctx.translate(0, drop);
            shape(ctx, warm, [28, 28, 26, 8, 35, 18, 42, 4, 49, 18, 58, 8, 56, 28]);
            ctx.restore();
            ctx.globalAlpha = 1;
        }
        if (act < 1) for (let who = 0; who < 5; who++) person(ctx, who % 2 ? "#b0b0b0" : "#e8e8e8", 12 + who * 19, 100 - 3 * Math.abs(Math.sin(clock * 3 + who)), false);
        // La mujer que preguntó, y lo que salió de su pregunta.
        if (act > 1.5) person(ctx, "#ffffff", mix(104, mix(94, 30, beat(2.8, 3.6)), beat(1.5, 1.7)), 92, act < 1.7 || act > 2.8 && act < 3.6);
        if (spent > 0.9) [[4, 3.0, cool], [40, 2.7, warm], [66, 3.2, gold]].forEach(([x, start, roof]) => {
            const up = beat(start, start + 0.3);
            if (up > 0) house(ctx, x, 91, 20, 24 * up, roof);
        });
        for (let leaf = 0; leaf < 7; leaf++) newLeaf(ctx, 8 + leaf * 14, 20 + 8 * noise(leaf), beat(2.45 + leaf * 0.06, 2.7 + leaf * 0.06));
    }
    function draw_backlog(ctx): void {
        // Una montaña de pendientes que nadie quiso definir muy bien. No se va, pero amanece.
        const dawn = beat(1.2, 2);
        if (dawn > 0) {
            const y = mix(110, 34, dawn);
            for (let ray = 0; ray < 11; ray++) {
                const angle = Math.PI * (1 + ray / 10), reach = 30 + 3 * Math.sin(clock * 1.5 + ray);
                line(ctx, gold, 2, [74 + Math.cos(angle) * 21, y + Math.sin(angle) * 21, 74 + Math.cos(angle) * reach, y + Math.sin(angle) * reach]);
            }
            ball(ctx, gold, 74, y, 17);
        }
        const scraps = mix(90, 150, beat(0, 0.9)), breath = 1 + 0.025 * Math.sin(clock * 1.2);
        for (let scrap = 0; scrap < scraps; scrap++) {
            const height = Math.pow(noise(scrap), 1.5), wide = 48 * (1 - height * 0.86);
            const x = 50 + (noise(scrap + 200) * 2 - 1) * wide * breath, y = 95 - height * 82 * breath;
            ctx.save();
            ctx.translate(x, y);
            ctx.rotate((noise(scrap + 400) - 0.5) * 1.6 + 0.12 * Math.sin(clock + scrap));
            box(ctx, ["#343434", "#4c4c4c", "#6a6a6a", "#8c8c8c"][scrap % 4], -5, -3.5, 10, 7);
            if (scrap % 11 === 0) box(ctx, warm, 2, -3, 2.6, 2.6);
            ctx.restore();
        }
        // Alguien llega, toma una sola cosa y se la lleva.
        if (act > 2) {
            const x = act < 2.4 ? mix(-6, 24, beat(2, 2.4)) : mix(24, -8, beat(2.55, 3));
            person(ctx, "#ffffff", x, 100, act < 2.4 || act > 2.55);
            if (act > 2.45) box(ctx, gold, x - 5, 76 - 2 * Math.sin(clock * 5), 10, 6);
        }
    }
}
