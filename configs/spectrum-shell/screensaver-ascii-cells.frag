#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float elapsed;
    float sceneKind;
    float rainGlyphs;
    float cameraX;
    float travelerX;
    float phraseLetters;
    float phraseColumn;
    float phraseHead;
    vec2 grid;
    vec2 cell;
    vec4 backgroundColor;
    vec4 foregroundColor;
    vec4 accentColor;
    vec4 secondaryColor;
    vec4 blendColor;
};
layout(binding = 1) uniform sampler2D art;

// Cada píxel de esta pasada es una celda: el color va en RGB y el índice del símbolo en alfa.
const float RAMP_LAST = 14.9;
const float EDGE_FIRST = 16.0;
const float WAVE = 20.0, PEAK = 21.0, MARK = 22.0, PRINT = 23.0, GRASS = 24.0, TREE = 25.0;
const float RAIN_FIRST = 26.0;

float hash(vec2 value) {
    vec3 p = fract(vec3(value.xyx) * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float amplitude = 0.5, total = 0.0;
    for (int i = 0; i < 4; i++) {
        total += amplitude * noise(p);
        p = p * 2.03 + 17.1;
        amplitude *= 0.5;
    }
    return total / 0.9375;
}
float luminance(vec3 color) { return dot(color, vec3(0.25, 0.60, 0.15)); }
vec4 artAt(vec2 id) {
    vec2 uv = (id + 0.5) / grid, d = 0.25 / grid;
    return 0.25 * (texture(art, uv + d) + texture(art, uv - d)
        + texture(art, uv + vec2(d.x, -d.y)) + texture(art, uv + vec2(-d.x, d.y)));
}
// El tono de cada prenda elige un acento del tema, así nunca aparece un color ajeno al fondo de pantalla.
vec3 themed(vec3 color) {
    float high = max(color.r, max(color.g, color.b)), low = min(color.r, min(color.g, color.b));
    float span = max(high - low, 0.0001);
    float hue = high == color.r ? mod((color.g - color.b) / span, 6.0)
        : high == color.g ? (color.b - color.r) / span + 2.0 : (color.r - color.g) / span + 4.0;
    return hue < 0.75 || hue > 5.2 ? accentColor.rgb : hue < 2.0 ? blendColor.rgb : secondaryColor.rgb;
}
vec2 rainAt(vec2 id) {
    vec2 result = vec2(0.0);
    for (int layer = 0; layer < 5; layer++) {
        float seed = hash(vec2(id.x, float(layer) * 7.0 + 3.0));
        float trail = mix(14.0, 46.0, hash(vec2(id.x, float(layer) * 7.0 + 4.0)));
        float span = grid.y * 0.8 + trail + 12.0 * seed;
        float head = mod(elapsed * mix(6.0, 17.0, hash(vec2(id.x, float(layer) * 7.0 + 5.0))) + seed * span * 3.0, span);
        float gap = head - id.y;
        if (gap >= 0.0 && gap < trail) {
            result.x = max(result.x, exp(-gap / trail * 2.6) * (layer == 0 ? 1.0 : layer < 3 ? 0.70 : 0.42));
            if (gap < 1.0) result.y = max(result.y, layer < 2 ? 1.0 : 0.45);
        }
    }
    return result;
}
// La misma curva está en ScreensaverIgor.qml; los letreros dependen de que coincidan.
float routeY(float x) { return 0.62 + 0.06 * sin(x * 1.9) + 0.03 * sin(x * 4.3 + 1.0); }
float terrain(vec2 p) {
    float nearRoute = exp(-pow((p.y - routeY(p.x)) / 0.09, 2.0));
    return fbm(p * 2.7 + 5.0) + 0.09 * nearRoute;
}
// Devuelve color y símbolo del mapa; lo que queda por delante del viajero sigue bajo la niebla.
vec4 atlasAt(vec2 id, float rough) {
    float unit = grid.y * cell.y;
    vec2 p = vec2(cameraX + (id.x + 0.5) * cell.x / unit, (id.y + 0.5) / grid.y);
    float step_ = cell.x / unit;
    float h = terrain(p);
    vec2 slope = vec2(terrain(p + vec2(step_, 0.0)) - h, terrain(p + vec2(0.0, step_)) - h) / step_;
    float shade = clamp(0.55 - dot(slope, vec2(0.10, 0.13)), 0.0, 1.0);
    float glyph, level;
    vec3 tint;
    if (h < 0.47) {
        float wave = sin(p.x * 46.0 + 9.0 * noise(p * 7.0) + elapsed * 0.9 + p.y * 90.0);
        tint = secondaryColor.rgb;
        level = 0.16 + 0.30 * smoothstep(0.30, 0.47, h) + (wave > 0.72 ? 0.20 : 0.0);
        glyph = wave > 0.72 ? WAVE : rough > 0.55 ? 1.0 : 0.0;
    } else if (h > 0.665) {
        tint = mix(blendColor.rgb, foregroundColor.rgb, smoothstep(0.665, 0.78, h));
        level = 0.35 + 0.60 * shade;
        glyph = rough > 0.35 ? PEAK : slope.x > 0.0 ? 19.0 : 17.0;
    } else {
        float woods = fbm(p * 6.0 + 40.0);
        tint = mix(blendColor.rgb, accentColor.rgb, 0.25);
        level = 0.16 + 0.30 * shade;
        glyph = rough > 0.86 ? GRASS : 1.0 + floor(rough * 2.0);
        if (woods > 0.58 && rough > 0.30) { glyph = TREE; level += 0.18; tint = blendColor.rgb; }
    }
    float coast = abs(h - 0.47) / max(length(slope) * step_, 0.0001);
    if (coast < 0.75) {
        float angle = atan(slope.x / cell.x, -slope.y / cell.y);
        glyph = EDGE_FIRST + mod(floor(angle / 0.7853982 + 0.5) + 4.0, 4.0);
        tint = mix(accentColor.rgb, foregroundColor.rgb, 0.3);
        level = 0.62;
    }
    float ahead = p.x - travelerX;
    float known = 1.0 - smoothstep(0.10, 0.62, ahead + 0.22 * (noise(p * 5.0) - 0.5));
    level *= mix(0.16, 1.0, known);
    if (known < 0.35) glyph = rough > 0.6 ? 1.0 : 0.0;

    float line = abs(p.y - routeY(p.x)) / (cell.y / unit);
    float dash = mod(floor(p.x / step_), 4.0);
    bool walked = ahead < 0.0;
    if (line < 0.62 && (walked ? dash < 2.0 : dash < 1.0)) {
        glyph = walked ? PRINT : 1.0;
        tint = walked ? accentColor.rgb : foregroundColor.rgb;
        level = walked ? 0.95 : 0.45;
    }
    vec2 toward = vec2(ahead, p.y - routeY(travelerX));
    float ring = length(toward), pulse = fract(elapsed * 0.55);
    float halo = exp(-ring * 26.0) * 0.55 + (1.0 - pulse) * 0.55 * smoothstep(0.012, 0.0, abs(ring - pulse * 0.11));
    tint = mix(tint, accentColor.rgb, clamp(halo * 1.6, 0.0, 1.0));
    level = clamp(level + halo, 0.0, 1.0);
    if (ring < 0.011) { glyph = MARK; tint = foregroundColor.rgb; level = 1.0; }
    return vec4(mix(backgroundColor.rgb, tint, level), glyph);
}
void main() {
    vec2 id = floor(qt_TexCoord0 * grid);
    vec2 uv = (id + 0.5) / grid;
    float rough = hash(id + 7.0);
    float light = step(0.5, luminance(backgroundColor.rgb));
    vec4 here = artAt(id);
    vec4 right = artAt(id + vec2(1, 0)), left = artAt(id - vec2(1, 0));
    vec4 below = artAt(id + vec2(0, 1)), above = artAt(id - vec2(0, 1));
    float inside = here.a;

    vec3 color = here.a > 0.02 ? here.rgb / here.a : vec3(0.0);
    float lum = luminance(color);
    float high = max(color.r, max(color.g, color.b));
    float saturation = high > 0.12 ? (high - min(color.r, min(color.g, color.b))) / high : 0.0;
    float cloth = smoothstep(0.22, 0.45, saturation);
    // En un tema claro la tinta es la sombra, no la luz.
    float tone = mix(lum, 1.0 - lum, light);
    vec3 body = mix(mix(backgroundColor.rgb, secondaryColor.rgb, 0.30), foregroundColor.rgb, pow(tone, 0.75));
    vec3 family = themed(color);
    vec3 dyed = mix(mix(backgroundColor.rgb, family, 0.45 + 0.55 * lum), foregroundColor.rgb, smoothstep(0.78, 1.0, lum) * 0.5);
    vec3 ink = mix(body, dyed, cloth);
    float density = 0.12 + 0.86 * pow(mix(tone, max(lum, 0.35), cloth), 0.8);

    vec3 result;
    float glyph;
    if (sceneKind > 1.5) {
        vec4 map = atlasAt(id, rough);
        result = map.rgb;
        glyph = map.a;
        // Los lugares del libro se paran encima del mapa.
        float solid = smoothstep(0.05, 0.75, inside);
        result = mix(result, ink, solid);
        if (inside > 0.35) glyph = floor(clamp(density, 0.0, 1.0) * RAMP_LAST + rough * 0.95);
    } else if (sceneKind < 0.5) {
        vec2 world = vec2(uv.x * grid.x * cell.x / (grid.y * cell.y), uv.y);
        float cloud = fbm(world * 2.6 + vec2(elapsed * 0.035, elapsed * 0.012) + fbm(world * 3.0 + elapsed * 0.03));
        float glow = exp(-3.2 * length((uv - vec2(0.5, 0.72)) * vec2(1.5, 1.0)));
        float sky = pow(smoothstep(0.34, 0.92, cloud), 1.5) * 0.38 + glow * 0.22;
        vec3 skyColor = mix(backgroundColor.rgb, mix(secondaryColor.rgb, accentColor.rgb,
            smoothstep(0.45, 0.80, cloud) * 0.55 + glow * 0.35), 0.16 + sky * 1.05);
        float star = hash(id * 1.7 + 3.0);
        if (star > 0.993) {
            float twinkle = 0.5 + 0.5 * sin(elapsed * (1.0 + 3.0 * rough) + star * 900.0);
            sky = 0.2 + 0.5 * twinkle;
            skyColor = mix(skyColor, foregroundColor.rgb, 0.7 * twinkle);
        }
        result = mix(skyColor, ink, inside);
        glyph = floor(clamp(mix(sky, density, inside), 0.0, 1.0) * RAMP_LAST + rough * 0.95);
    } else {
        vec2 rain = rainAt(id);
        vec3 stream = mix(accentColor.rgb, secondaryColor.rgb, step(0.8, hash(vec2(id.x, 91.0))));
        // Debajo de los chorros siempre queda un manto tenue de símbolos: ninguna celda está vacía.
        float drift = noise(id * vec2(0.09, 0.05) + vec2(0.0, -elapsed * 0.35));
        float level = max(rain.x, 0.13 + 0.17 * drift + 0.10 * step(0.93, rough));
        result = mix(backgroundColor.rgb, stream, clamp(level, 0.0, 1.0));
        result = mix(result, foregroundColor.rgb, rain.y * 0.9);
        float beat = floor(elapsed * mix(1.0, 7.0, hash(id + 31.0)) + rough * 9.0);
        glyph = RAIN_FIRST + floor(hash(id + mod(beat, 977.0) * 13.7) * rainGlyphs);
        float aside = abs(id.x - phraseColumn), back = floor(phraseHead) - id.y;
        if (phraseHead >= 0.0 && aside < 2.5 && back >= -1.0 && back < phraseLetters + 26.0) {
            // Las columnas vecinas se apagan un poco para que la frase se alcance a leer.
            bool spelled = back < phraseLetters;
            if (aside > 0.5) {
                if (back <= phraseLetters) result = mix(backgroundColor.rgb, result, aside < 1.5 ? 0.22 : 0.55);
            } else if (back >= 0.0) {
                result = spelled ? foregroundColor.rgb
                    : mix(backgroundColor.rgb, accentColor.rgb, max(level, exp(-(back - phraseLetters) / 10.0)));
                if (spelled) glyph = RAIN_FIRST + rainGlyphs + phraseLetters - 1.0 - back;
            }
        }
    }

    // La silueta se traza siempre; los contornos internos solo cuando son nítidos, para no ensuciar las prendas.
    vec2 outline = vec2(right.a - left.a, below.a - above.a);
    vec2 crease = vec2(luminance(right.rgb) - luminance(left.rgb), luminance(below.rgb) - luminance(above.rgb));
    float outer = length(outline), inner = length(crease);
    bool rim = outer > 0.45;
    if ((rim || inner > 0.42) && here.a > 0.25) {
        vec2 direction = rim ? outline : crease;
        float angle = atan(direction.x / cell.x, -direction.y / cell.y);
        glyph = EDGE_FIRST + mod(floor(angle / 0.7853982 + 0.5) + 4.0, 4.0);
        result = mix(result, mix(foregroundColor.rgb, accentColor.rgb, 0.45), rim ? 0.80 : 0.30);
    }
    fragColor = vec4(result, glyph / 255.0);
}
