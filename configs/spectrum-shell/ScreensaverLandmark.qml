import QtQuick

// Dibuja un lugar del libro de Questline. El shader del atlas lo convierte en caracteres y cambia
// estos tonos por los del tema: rojo es el acento, amarillo la mezcla y azul el secundario.
Item {
    id: landmark
    required property string kind
    // Solo lo usa el árbol: de 0 a 1, qué tanto ha crecido.
    property real growth: 1
    property real clock: 0
    readonly property color warm: "#e0584a"
    readonly property color gold: "#d8c040"
    readonly property color cool: "#4a8cd8"
    // Dónde parpadea la línea del Primer Cursor en cada dibujo que la tiene.
    readonly property var cursor: ({
        chronicle: Qt.rect(60, 52, 2.6, 13), page: Qt.rect(48, 44, 4, 18), terminal: Qt.rect(38, 40, 4, 13)
    })[kind]
    onKindChanged: canvas.requestPaint()
    onGrowthChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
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

    function draw_void(ctx): void {
        for (let index = 0; index < 46; index++) {
            const angle = index * 2.4, reach = 6 + 38 * noise(index);
            ball(ctx, index % 7 === 0 ? cool : index % 3 ? "#484848" : "#6c6c6c",
                50 + Math.cos(angle) * reach, 58 + Math.sin(angle) * reach * 0.75, 1.2 + 3 * noise(index + 60));
        }
        // Lo que casi existió: una puerta y una escalera a medias.
        line(ctx, "#a8a8a8", 2, [40, 78, 40, 46, 58, 46, 58, 62]);
        line(ctx, "#a8a8a8", 2, [64, 74, 70, 74, 70, 67, 76, 67, 76, 60]);
    }
    function draw_sprout(ctx): void {
        shape(ctx, "#585858", [8, 100, 26, 90, 46, 87, 49, 93, 53, 86, 74, 90, 92, 100]);
        line(ctx, gold, 4, [50, 91, 49, 70, 52, 52]);
        ctx.fillStyle = gold;
        for (const side of [-1, 1]) {
            ctx.beginPath();
            ctx.moveTo(51, 60);
            ctx.quadraticCurveTo(51 + side * 10, 32, 51 + side * 36, 36);
            ctx.quadraticCurveTo(51 + side * 28, 60, 51, 60);
            ctx.fill();
        }
        line(ctx, "#ffffff", 1.6, [44, 55, 26, 41]);
        line(ctx, "#ffffff", 1.6, [58, 55, 76, 41]);
    }
    function draw_chronicle(ctx): void {
        shape(ctx, "#3a3a3a", [6, 92, 6, 44, 50, 52, 94, 44, 94, 92, 50, 100]);
        shape(ctx, "#e8e8e8", [11, 86, 11, 40, 48, 48, 48, 94]);
        shape(ctx, "#d0d0d0", [89, 86, 89, 40, 52, 48, 52, 94]);
        for (let row = 0; row < 5; row++) line(ctx, "#606060", 1.8, [16, 51 + row * 7, 43 - (row % 3) * 5, 56 + row * 7]);
        for (let ray = 0; ray < 5; ray++) line(ctx, gold, 1.8, [50 + (ray - 2) * 9, 34, 50 + (ray - 2) * 16, 14]);
    }
    function draw_archive(ctx): void {
        shape(ctx, "#a0a0a0", [4, 34, 50, 8, 96, 34]);
        box(ctx, "#5a5a5a", 8, 34, 84, 60);
        box(ctx, "#b8b8b8", 4, 94, 92, 6);
        for (let shelf = 0; shelf < 4; shelf++) {
            for (let book = 0; book < 17; book++) {
                const tall = 7 + 4 * noise(shelf * 20 + book);
                box(ctx, [warm, gold, cool, "#d8d8d8"][Math.floor(noise(shelf * 31 + book) * 4)],
                    12 + book * 4.5, 48 + shelf * 14 - tall, 3.5, tall);
            }
            box(ctx, "#202020", 10, 48 + shelf * 14, 80, 1.8);
        }
    }
    function bridge(ctx, whole): void {
        shape(ctx, "#6c6c6c", [0, 52, 22, 52, 28, 74, 24, 100, 0, 100]);
        shape(ctx, "#6c6c6c", [100, 52, 78, 52, 72, 74, 76, 100, 100, 100]);
        line(ctx, cool, 3, [30, 96, 42, 93, 54, 97, 70, 94]);
        const parts = whole ? [[0, 100]] : [[0, 36], [68, 100]];
        for (const [from, to] of parts) {
            box(ctx, "#c8c8c8", from, 46, to - from, 6);
            line(ctx, gold, 2, [from, 34, to, 34]);
            for (let post = from + 3; post < to; post += 9) line(ctx, gold, 2, [post, 34, post, 46]);
        }
        if (whole) for (const x of [22, 50]) {
            ctx.strokeStyle = "#c8c8c8"; ctx.lineWidth = 4;
            ctx.beginPath(); ctx.arc(x + 14, 68, 14, Math.PI, 0); ctx.stroke();
        }
    }
    function draw_broken(ctx): void {
        bridge(ctx, false);
        // Los permisos que nunca acabaron de revisarse.
        for (let sheet = 0; sheet < 5; sheet++) box(ctx, "#f0f0f0", 42 + sheet * 4, 26 - sheet * 5 + (sheet % 2) * 7, 6, 8);
    }
    function draw_gorge(ctx): void {
        bridge(ctx, true);
        shape(ctx, "#ffffff", [0, 52, 0, 40, 10, 43, 20, 50, 22, 53]);
        shape(ctx, "#ffffff", [100, 52, 100, 40, 90, 43, 80, 50, 78, 53]);
        for (const x of [14, 38, 62, 86]) { line(ctx, "#909090", 2, [x, 34, x, 20]); ball(ctx, warm, x, 16, 4); }
        for (let flake = 0; flake < 22; flake++) ball(ctx, "#ffffff", noise(flake) * 100, noise(flake + 40) * 34, 1);
    }
    function draw_school(ctx): void {
        ctx.save();
        ctx.translate(50, 100);
        ctx.rotate(0.09);
        ctx.translate(-50, -92);
        house(ctx, 16, 100, 68, 40, warm);
        box(ctx, "#a8a8a8", 43, 8, 14, 20);
        shape(ctx, warm, [40, 9, 50, -4, 60, 9]);
        ball(ctx, gold, 50, 19, 4.5);
        ctx.restore();
        shape(ctx, "#505050", [2, 100, 8, 92, 40, 95, 70, 90, 98, 100]);
    }
    function draw_lanterns(ctx): void {
        for (let puff = 0; puff < 26; puff++)
            ball(ctx, puff % 2 ? "#3c3c3c" : "#545454", 58 + 40 * noise(puff), 30 + 62 * noise(puff + 30), 6 + 7 * noise(puff + 70));
        [[14, 24], [40, 34], [64, 46]].forEach(([x, y]) => {
            line(ctx, "#a0a0a0", 3, [x, 100, x, y, x + 9, y]);
            box(ctx, "#d0d0d0", x + 4, y + 3, 10, 3);
            box(ctx, gold, x + 5, y + 6, 8, 12);
            box(ctx, "#d0d0d0", x + 4, y + 18, 10, 2.5);
        });
    }
    function draw_page(ctx): void {
        shape(ctx, "#f2f2f2", [22, 12, 78, 12, 78, 84, 22, 84]);
        box(ctx, "#2c2c2c", 27, 17, 46, 62);
        box(ctx, "#808080", 10, 88, 80, 5);
        for (const x of [14, 82]) box(ctx, "#808080", x, 92, 4, 8);
        // Las cartas sin entregar.
        for (let letter = 0; letter < 5; letter++) {
            box(ctx, "#c8c8c8", 2 + (letter % 2) * 2, 82 - letter * 6, 16, 4.5);
            box(ctx, warm, 9 + (letter % 2) * 2, 83 - letter * 6, 2.5, 2.5);
        }
    }
    function draw_tree(ctx): void {
        const size = 0.45 + 0.55 * growth, top = 100 - 78 * size;
        // Raíces y tronco.
        for (let root = -3; root <= 3; root++)
            if (root) line(ctx, "#8a8a8a", 3.4 * size, [50, 90, 50 + root * 7 * size, 96, 50 + root * 14 * size, 100]);
        shape(ctx, "#a4a4a4", [50 - 9 * size, 99, 50 - 5 * size, 78, 50 - 4 * size, top + 26 * size,
            50 + 4 * size, top + 26 * size, 50 + 5 * size, 78, 50 + 9 * size, 99]);
        for (const [x, y] of [[-30, 22], [-16, 8], [16, 6], [31, 20]])
            line(ctx, "#a4a4a4", 3.6 * size, [50, top + 48 * size, 50 + x * size, top + y * size + 8 * size]);
        // La copa: hojas de tres tonos, más tupida entre más ha crecido.
        const leaves = Math.round(70 + 150 * growth);
        for (let leaf = 0; leaf < leaves; leaf++) {
            const angle = leaf * 2.39996, reach = Math.sqrt((leaf + 0.5) / leaves);
            const x = 50 + Math.cos(angle) * reach * 45 * size;
            const y = top + 18 * size + Math.sin(angle) * reach * (Math.sin(angle) > 0 ? 19 : 28) * size;
            const tone = noise(leaf);
            ball(ctx, tone < 0.62 ? gold : tone < 0.82 ? cool : tone < 0.94 ? "#e8e8e8" : warm, x, y, (2.4 + 2.4 * noise(leaf + 9)) * size);
        }
    }
    function draw_council(ctx): void {
        draw_tree(ctx);
        // Las seis marcas junto a las raíces.
        for (let stone = 0; stone < 6; stone++) {
            const x = 5 + stone * 15 + (stone > 2 ? 9 : 0);
            shape(ctx, "#c8c8c8", [x, 100, x, 90, x + 3, 86, x + 6, 90, x + 6, 100]);
            box(ctx, [warm, gold, cool][stone % 3], x + 1.8, 91, 2.6, 5);
        }
    }
    function draw_scale(ctx): void {
        box(ctx, "#b0b0b0", 47.5, 18, 5, 72);
        shape(ctx, "#b0b0b0", [28, 100, 34, 90, 66, 90, 72, 100]);
        ball(ctx, gold, 50, 16, 5);
        line(ctx, gold, 3.4, [14, 32, 50, 24, 86, 32]);
        for (const x of [14, 86]) {
            line(ctx, "#909090", 1.6, [x, 32, x - 12, 60]);
            line(ctx, "#909090", 1.6, [x, 32, x + 12, 60]);
            shape(ctx, gold, [x - 15, 60, x + 15, 60, x + 8, 70, x - 8, 70]);
        }
        // Un costal de grano contra un renglón del libro de cuentas.
        shape(ctx, "#d8d8d8", [5, 60, 7, 46, 12, 43, 17, 43, 21, 46, 23, 60]);
        box(ctx, "#f0f0f0", 78, 45, 16, 15);
        for (let row = 0; row < 3; row++) line(ctx, warm, 1.4, [80, 49 + row * 4, 91, 49 + row * 4]);
    }
    function draw_terminal(ctx): void {
        // La torre del reloj arriba y la terminal despierta debajo.
        shape(ctx, "#8c8c8c", [36, 22, 50, 2, 64, 22]);
        ball(ctx, gold, 50, 17, 4);
        shape(ctx, "#a0a0a0", [14, 100, 20, 24, 80, 24, 86, 100]);
        box(ctx, "#1c1c1c", 27, 32, 46, 38);
        line(ctx, cool, 2.6, [31, 38, 36, 42, 31, 46]);
        for (let row = 0; row < 2; row++) line(ctx, cool, 2, [32, 57 + row * 6, 58 - row * 12, 57 + row * 6]);
        for (let row = 0; row < 3; row++)
            for (let key = 0; key < 8; key++) box(ctx, "#404040", 27 + key * 6, 76 + row * 6, 4, 3.6);
    }
    function draw_library(ctx): void {
        for (let wing = 0; wing < 4; wing++) {
            const inset = wing * 11, base = 100 - wing * 20;
            box(ctx, wing % 2 ? "#989898" : "#787878", 4 + inset, base - 20, 92 - inset * 2, 20);
            box(ctx, "#d8d8d8", 2 + inset, base - 21, 96 - inset * 2, 2.4);
            for (let window = 0; window < 8 - wing * 2; window++)
                box(ctx, [gold, cool, warm][(window + wing) % 3], 9 + inset + window * 11, base - 15, 5, 10);
        }
        // El ojo abierto de los Sabios.
        ctx.fillStyle = "#f0f0f0";
        ctx.beginPath(); ctx.moveTo(34, 10); ctx.quadraticCurveTo(50, -4, 66, 10); ctx.quadraticCurveTo(50, 24, 34, 10); ctx.fill();
        ball(ctx, cool, 50, 10, 5);
    }
    function draw_workshop(ctx): void {
        // Un barril de Sella y sus marcas de cada mañana.
        shape(ctx, "#a8a8a8", [16, 100, 10, 76, 16, 50, 52, 50, 58, 76, 52, 100]);
        for (const y of [57, 75, 91]) line(ctx, warm, 3.4, [y === 75 ? 11 : 14, y, y === 75 ? 57 : 54, y]);
        for (const x of [25, 34, 43]) line(ctx, "#606060", 1.4, [x, 52, x, 99]);
        box(ctx, "#707070", 62, 14, 34, 52);
        for (let mark = 0; mark < 10; mark++) {
            const x = 66 + mark % 5 * 5, y = 21 + Math.floor(mark / 5) * 20;
            line(ctx, gold, 2, mark % 5 === 4 ? [x - 17, y + 12, x + 2, y] : [x, y, x, y + 12]);
        }
        line(ctx, "#c8c8c8", 4, [68, 100, 84, 78]);
        shape(ctx, "#e8e8e8", [76, 72, 86, 68, 94, 80, 85, 85]);
    }
    function draw_town(ctx): void {
        house(ctx, 2, 100, 24, 30, cool);
        house(ctx, 74, 100, 24, 28, cool);
        house(ctx, 20, 100, 24, 46, warm);
        house(ctx, 58, 100, 22, 52, gold);
        house(ctx, 40, 100, 24, 26, warm);
        // El pan, donde siempre estuvo: en la lavandería.
        ctx.fillStyle = gold;
        ctx.beginPath(); ctx.moveTo(30, 28); ctx.quadraticCurveTo(50, 2, 70, 28); ctx.closePath(); ctx.fill();
        for (const x of [42, 50, 58]) line(ctx, "#404040", 1.8, [x, 24, x + 3, 18]);
    }
    function draw_timer(ctx): void {
        ball(ctx, warm, 50, 62, 34);
        ball(ctx, warm, 36, 60, 24);
        ball(ctx, warm, 64, 60, 24);
        ball(ctx, "#f0f0f0", 50, 64, 20);
        line(ctx, "#202020", 3, [50, 64, 50, 50]);
        line(ctx, "#202020", 3, [50, 64, 60, 68]);
        for (let tick = 0; tick < 12; tick++)
            ball(ctx, "#606060", 50 + Math.cos(tick * Math.PI / 6) * 16.5, 64 + Math.sin(tick * Math.PI / 6) * 16.5, 1.3);
        shape(ctx, gold, [50, 30, 34, 36, 40, 26, 28, 20, 45, 21, 50, 8, 55, 21, 72, 20, 60, 26, 66, 36]);
    }
    function draw_coins(ctx): void {
        [[20, 5], [42, 9], [64, 6], [84, 3]].forEach(([x, count]) => {
            for (let coin = 0; coin < count; coin++) {
                box(ctx, gold, x - 9, 95 - coin * 7, 18, 5);
                box(ctx, "#404040", x - 9, 99.4 - coin * 7, 18, 1);
            }
        });
        shape(ctx, warm, [28, 28, 26, 8, 35, 18, 42, 4, 49, 18, 58, 8, 56, 28]);
    }
    function draw_backlog(ctx): void {
        // Una montaña de pendientes que nadie quiso definir muy bien.
        for (let scrap = 0; scrap < 150; scrap++) {
            const height = Math.pow(noise(scrap), 1.5), wide = 48 * (1 - height * 0.86);
            const x = 50 + (noise(scrap + 200) * 2 - 1) * wide, y = 95 - height * 82;
            ctx.save();
            ctx.translate(x, y);
            ctx.rotate((noise(scrap + 400) - 0.5) * 1.6);
            box(ctx, ["#343434", "#4c4c4c", "#6a6a6a", "#8c8c8c"][scrap % 4], -5, -3.5, 10, 7);
            if (scrap % 11 === 0) box(ctx, warm, 2, -3, 2.6, 2.6);
            ctx.restore();
        }
    }
}
