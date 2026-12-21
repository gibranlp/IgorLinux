import QtQuick

Item {
    id: scene
    required property var colors
    property bool running: false
    property real elapsed: 0
    property real frameBudget: 0
    readonly property real fillEnd: 6
    readonly property real collapseEnd: 9
    readonly property real planetProgress: elapsed < 12 ? -1 : ((elapsed - 12) % 29) / 7
    readonly property real glyphWidth: 6
    readonly property real lineHeight: 10
    readonly property bool gpuRendering: GraphicsInfo.api !== GraphicsInfo.Software && effect.status !== ShaderEffect.Error
    readonly property real canvasScale: Math.min(1, 680 / Math.max(1, width, height))
    readonly property real shaderScale: Math.min(1, 1024 / Math.max(1, width, height))
    readonly property string glyphs: "01{}[]<>=+-*.:;/!#$%&@"
    readonly property string dustGlyphs: ".:+'*-01x#"
    readonly property var code: [
        "const mass = r * r;  flux += dot(ray, spin);  return horizon;",
        "fn orbit(r, t) { return vec2(cos(t), sin(t)) * r; }",
        "while (photon.r > radius) { photon = lens(photon, dt); }",
        "let [x, y] = warp(frame, depth);  disk[x][y] += energy;",
        "if (distance < limit) { matter.fade(); } else { fall(dt); }",
        "ray.angle += drift * dt;  space = sample(x, y, time);",
        "00101101  0x2a  [013 055 108 121]  ->  0x5f  10110010",
        "for (let i = 0; i < count; i++) { field[i] = trace(i); }"
    ]
    readonly property var codeRows: {
        const columns = Math.ceil(canvas.width / glyphWidth);
        const rows = Math.ceil(canvas.height / lineHeight);
        return Array.from({ length: rows }, (_, row) => makeRow(columns, row));
    }
    readonly property var stars: seeds(140, 601)
    readonly property var disk: seeds(420, 3901)
    readonly property var debris: seeds(175, 7103)

    function seeds(count, start): var {
        return Array.from({ length: count }, (_, index) => {
            const i = start + index * 7;
            return [hash(i), hash(i + 1), hash(i + 2), hash(i + 3)];
        });
    }

    function hash(value): real {
        const sample = Math.sin(value * 127.1 + 311.7) * 43758.5453;
        return sample - Math.floor(sample);
    }

    function unit(value): real { return Math.min(1, Math.max(0, value)); }
    function smooth(value): real {
        const t = unit(value);
        return t * t * (3 - 2 * t);
    }

    function makeRow(columns, row): string {
        const address = (8192 + row * 16).toString(16);
        const marker = row % 11 === 3 ? "// SPECTRUM  " : "";
        let line = address + "  " + marker + code[(row * 3 + Math.floor(row / 7)) % code.length] + "  ";
        while (line.length < columns) {
            const choice = Math.floor(hash(row * 137 + line.length) * glyphs.length);
            line += glyphs[choice];
            if (line.length % 7 === 0) line += " ";
        }
        return line.slice(0, columns);
    }

    function drawGlyph(ctx, glyph, x, y, opacity): void {
        if (opacity <= 0 || x < -glyphWidth || x > canvas.width + glyphWidth ||
            y < -lineHeight || y > canvas.height + lineHeight) return;
        ctx.globalAlpha = Math.min(1, opacity);
        ctx.fillText(glyph, x, y);
    }

    function drawCode(ctx, t, collapse): void {
        const opacity = 1 - smooth((t - 7.72) / 0.30);
        if (opacity <= 0) return;
        const scale = 1 - collapse * 0.74;
        const centerX = canvas.width * 0.5;
        const centerY = canvas.height * 0.49;
        const span = Math.min(canvas.width, canvas.height);
        const aperture = Math.hypot(canvas.width, canvas.height) * 0.52 * (1 - collapse) + span * 0.073 * collapse;
        ctx.save();
        ctx.beginPath();
        ctx.arc(centerX, centerY, aperture, 0, 2 * Math.PI);
        ctx.clip();
        ctx.translate(centerX, centerY);
        ctx.rotate(-0.32 * collapse);
        ctx.scale(scale, scale);
        ctx.translate(-centerX, -centerY);
        ctx.font = "10px monospace";
        ctx.textAlign = "left";
        for (let row = 0; row < codeRows.length; row++) {
            const delay = row / Math.max(1, codeRows.length - 1) * 2.65 + hash(row + 42) * 0.4;
            const line = codeRows[row];
            const length = Math.floor(unit((t - delay) / 2.3) * line.length);
            if (length === 0) continue;
            const y = (row + 0.5) * lineHeight;
            ctx.fillStyle = row % 7 === 0 ? colors.foreground : row % 3 === 1 ? colors.accent_alt || colors.accent : colors.accent;
            drawGlyph(ctx, line.slice(0, length), 3, y, (0.54 + hash(row + 253) * 0.33) * opacity);
            const word = line.indexOf("SPECTRUM");
            if (word >= 0 && length >= word + 8) {
                ctx.fillStyle = colors.foreground;
                drawGlyph(ctx, "SPECTRUM", 3 + word * glyphWidth, y, opacity);
            }
            if (length < line.length) {
                ctx.fillStyle = colors.foreground;
                drawGlyph(ctx, "_", 3 + length * glyphWidth, y, opacity);
            }
        }
        ctx.restore();
    }

    function drawBurst(ctx, t, centerX, centerY, span): void {
        if (t < 6.55 || t >= 8.92) return;
        const pulse = smooth((t - 7.78) / 1.14);
        const radius = span * (0.073 + pulse * 0.587);
        const opacity = smooth((t - 6.55) / 1.05) * (1 - smooth((pulse - 0.15) / 0.85));
        const count = Math.max(12, Math.round(2 * Math.PI * radius / lineHeight));
        for (let i = 0; i < count; i++) {
            const angle = i / count * 2 * Math.PI + (t - 6.55) * 1.2;
            const noise = hash(i + 152);
            ctx.fillStyle = noise > 0.42 ? colors.accent : colors.foreground;
            drawGlyph(ctx, glyphs[Math.floor(noise * glyphs.length)], centerX + Math.cos(angle) * radius,
                centerY + Math.sin(angle) * radius, opacity * (0.45 + noise * 0.55));
        }
    }

    function drawStars(ctx, t, opacity): void {
        ctx.fillStyle = colors.foreground;
        for (const point of stars) {
            const y = point[1] * canvas.height;
            const x = point[0] * canvas.width;
            drawGlyph(ctx, point[2] > 0.95 ? "+" : ".", x, y,
                opacity * (0.13 + point[2] * 0.38) * (0.8 + 0.2 * Math.sin(t * 1.2 + point[3] * 30)));
        }
    }

    function drawDisk(ctx, t, centerX, centerY, radius, opacity, front): void {
        const tilt = -0.14;
        const sinTilt = Math.sin(tilt);
        const cosTilt = Math.cos(tilt);
        for (let band = 0; band < 4; band++) {
            const radial = radius * (1.37 + band * 0.55);
            const points = Math.ceil(radial);
            for (let i = 0; i < points; i++) {
                const angle = (i + t * (11 - band * 2)) / points * Math.PI + (front ? 0 : Math.PI);
                const side = Math.sin(angle);
                if ((side >= 0) !== front) continue;
                const localX = Math.cos(angle) * radial;
                const localY = side * (radius * 0.12 + radial * 0.15);
                if (!front && Math.hypot(localX, localY) < radius) continue;
                const glint = hash(i + band * 171);
                if (glint < 0.24) continue;
                ctx.fillStyle = glint > 0.84 ? colors.foreground : band % 2 === 0 ? colors.accent : colors.accent_alt || colors.accent;
                drawGlyph(ctx, dustGlyphs[Math.floor(glint * dustGlyphs.length)],
                    centerX + localX * cosTilt - localY * sinTilt, centerY + localX * sinTilt + localY * cosTilt,
                    opacity * (0.28 + glint * 0.42) * (1 - band * 0.11));
            }
        }
        for (let i = 0; i < disk.length; i++) {
            const point = disk[i];
            const radial = radius * (1.07 + 2.75 * point[0] ** 1.6);
            const angle = point[1] * 2 * Math.PI + t * (0.14 + 0.70 * (1 - point[0]));
            const side = Math.sin(angle);
            if ((side >= 0) !== front) continue;
            const localX = Math.cos(angle) * radial;
            const localY = side * (radial * 0.21 + radius * 0.07) + (point[2] - 0.5) * radius * 0.16;
            if (Math.hypot(localX, localY) < radius * (front ? 0.91 : 1.02)) continue;
            const x = centerX + localX * cosTilt - localY * sinTilt;
            const y = centerY + localX * sinTilt + localY * cosTilt;
            ctx.fillStyle = point[3] > 0.85 ? colors.foreground : point[2] > 0.6 ? colors.accent_alt || colors.accent : colors.accent;
            drawGlyph(ctx, dustGlyphs[Math.floor(point[3] * dustGlyphs.length)], x, y,
                opacity * (0.31 + point[3] * 0.61) * (1 - 0.46 * point[0]));
        }
    }

    function drawRings(ctx, t, centerX, centerY, radius, opacity): void {
        for (let band = 0; band < 3; band++) {
            const count = band === 0 ? 104 : 83;
            for (let i = 0; i < count; i++) {
                const angle = i / count * 2 * Math.PI + t * (band === 0 ? 0.042 : -0.025);
                const upper = Math.sin(angle) < 0;
                const noise = hash(i + band * 113);
                if (band !== 0 && noise > (upper ? 0.91 : 0.53)) continue;
                const r = radius * (band === 0 ? 1.035 : 1.14 + band * 0.14 + (noise - 0.5) * 0.08);
                const x = centerX + Math.cos(angle) * r * (band === 0 ? 1 : 1 + band * 0.075);
                const y = centerY + Math.sin(angle) * r * (band === 0 ? 1 : upper ? 0.95 : 0.80);
                const bright = 0.64 + 0.36 * Math.sin(angle + t * 0.40) ** 2;
                const tone = band === 0 && noise > 0.53 ? colors.foreground : band === 2 ? colors.accent_alt || colors.accent : colors.accent;
                ctx.fillStyle = tone;
                drawGlyph(ctx, dustGlyphs[Math.floor(noise * dustGlyphs.length)], x, y,
                    opacity * bright * (band === 0 ? 0.90 : (upper ? 0.67 : 0.42) / band));
            }
        }
    }

    function drawInfall(ctx, t, centerX, centerY, radius, opacity, collapse): void {
        for (const point of debris) {
            const phase = t < collapseEnd ? unit((collapse - point[2] * 0.5) / 0.68)
                : ((t - collapseEnd) * (0.11 + point[3] * 0.14) + point[2]) % 1;
            if (phase <= 0 || phase >= 1) continue;
            const initialX = (point[0] - 0.5) * canvas.width;
            const initialY = (point[1] - 0.5) * canvas.height;
            const start = Math.max(radius * 1.2, Math.hypot(initialX, initialY));
            const distance = radius + (start - radius) * (1 - phase) ** 1.45;
            const angle = Math.atan2(initialY, initialX) + phase * phase * 2.7;
            const fade = Math.min(1, phase * 9, (1 - phase) * 4);
            ctx.fillStyle = point[3] > 0.8 ? colors.foreground : colors.accent_alt || colors.accent;
            drawGlyph(ctx, glyphs[Math.floor(point[3] * glyphs.length)], centerX + Math.cos(angle) * distance,
                centerY + Math.sin(angle) * distance, opacity * fade * (0.37 + 0.53 * point[3]));
        }
    }

    function drawPlanet(ctx, centerX, centerY, radius): void {
        const progress = planetProgress;
        if (progress < 0 || progress >= 1) return;
        const orbit = Math.floor((elapsed - 12) / 29);
        const direction = orbit % 2 === 0 ? 1 : -1;
        const angle = direction * (0.62 - progress * 2.22) - (direction < 0 ? Math.PI : 0);
        const initial = Math.max(canvas.width, canvas.height) * 0.62;
        const distance = radius * 0.81 + (initial - radius * 0.81) * (1 - progress) ** 1.4;
        const x = centerX + Math.cos(angle) * distance;
        const y = centerY + Math.sin(angle) * distance * 0.84;
        const size = Math.max(1, Math.min(4, Math.floor(radius / 22)));
        const fade = Math.min(1, progress * 10, (1 - progress) * 6);
        const stretch = 1 + progress * 0.65;
        for (let row = -size; row <= size; row++) {
            for (let column = -size * 2; column <= size * 2; column++) {
                const u = column / (size * 2);
                const v = row / size;
                if (u * u + v * v > 1) continue;
                const px = x + column * glyphWidth * stretch;
                const py = y + row * lineHeight / stretch;
                if (Math.hypot(px - centerX, py - centerY) < radius) continue;
                const light = unit(Math.sqrt(1 - u * u - v * v) * 0.78 - u * 0.36);
                ctx.fillStyle = light > 0.56 ? colors.foreground : colors.accent_alt || colors.accent;
                drawGlyph(ctx, ".:-=+oO#@"[Math.floor(light * 8)], px, py, fade * (0.25 + light * 0.74));
            }
        }
    }

    onRunningChanged: if (running) {
        elapsed = 0;
        frameBudget = 0;
    }
    onElapsedChanged: if (!gpuRendering) canvas.requestPaint()
    onColorsChanged: if (!gpuRendering) canvas.requestPaint()
    onGpuRenderingChanged: if (!gpuRendering) canvas.requestPaint()

    ShaderEffect {
        id: effect
        objectName: "screensaver-black-hole-effect"
        anchors.fill: parent
        visible: scene.gpuRendering
        layer.enabled: visible
        layer.smooth: false
        layer.textureSize: fieldSize
        property size fieldSize: Qt.size(Math.max(1, Math.round(width * scene.shaderScale)),
                                         Math.max(1, Math.round(height * scene.shaderScale)))
        property real elapsed: scene.elapsed
        property color backgroundColor: scene.colors.background
        property color accentColor: scene.colors.accent
        property color secondaryColor: scene.colors.accent_alt || scene.colors.accent
        property color headColor: scene.colors.foreground
        fragmentShader: "screensaver-black-hole.frag.qsb"
    }

    Canvas {
        id: canvas
        objectName: "screensaver-black-hole-canvas"
        width: scene.width * scene.canvasScale
        height: scene.height * scene.canvasScale
        scale: 1 / scene.canvasScale
        transformOrigin: Item.TopLeft
        visible: !scene.gpuRendering
        renderStrategy: Canvas.Threaded
        onAvailableChanged: if (available && visible) requestPaint()
        onPaint: {
            if (!visible || !width || !height) return;
            const ctx = getContext("2d");
            const t = scene.elapsed;
            const collapse = scene.smooth((t - scene.fillEnd) / 1.72);
            const opacity = scene.smooth((t - 7.82) / 1.36);
            const centerX = width * 0.50;
            const centerY = height * 0.49;
            const span = Math.min(width, height);
            const radius = span * (0.054 + opacity * 0.119);
            ctx.globalAlpha = 1;
            ctx.fillStyle = scene.colors.background;
            ctx.fillRect(0, 0, width, height);
            ctx.fillStyle = "rgba(0,0,0,0.72)";
            ctx.fillRect(0, 0, width, height);
            ctx.font = "11px monospace";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            if (opacity > 0) {
                scene.drawStars(ctx, t, opacity);
                scene.drawDisk(ctx, t, centerX, centerY, radius, opacity, false);
                // La sombra tapa el fondo antes de dibujar el lado delantero del disco.
                ctx.globalAlpha = opacity;
                ctx.fillStyle = "#030305";
                ctx.beginPath();
                ctx.arc(centerX, centerY, radius, 0, 2 * Math.PI);
                ctx.fill();
                scene.drawRings(ctx, t, centerX, centerY, radius, opacity);
                scene.drawInfall(ctx, t, centerX, centerY, radius, opacity, collapse);
                scene.drawDisk(ctx, t, centerX, centerY, radius, opacity, true);
                scene.drawPlanet(ctx, centerX, centerY, radius);
            }
            scene.drawCode(ctx, t, collapse);
            scene.drawBurst(ctx, t, centerX, centerY, span);
            ctx.globalAlpha = 1;
        }
    }

    FrameAnimation {
        objectName: "screensaver-black-hole-clock"
        running: scene.running && scene.visible
        onTriggered: {
            const interval = 1 / (scene.gpuRendering ? 60 : 15);
            scene.frameBudget += frameTime;
            if (scene.frameBudget + 0.002 < interval) return;
            scene.elapsed = elapsedTime;
            scene.frameBudget = (scene.frameBudget - interval) % interval;
        }
    }
}
