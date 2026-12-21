#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 fieldSize;
    float elapsed;
    vec4 backgroundColor;
    vec4 accentColor;
    vec4 secondaryColor;
    vec4 headColor;
};
const float tau = 6.28318530718;
const vec2 cellSize = vec2(7.0, 10.0);
const int blank = -1;
const uvec2 font[] = uvec2[](
    uvec2(0xa33ae62eu, 0x03u),
    uvec2(0x884210c4u, 0x03u),
    uvec2(0xc444422eu, 0x07u),
    uvec2(0xe306420fu, 0x03u),
    uvec2(0x11f4a988u, 0x02u),
    uvec2(0xa3083c3fu, 0x03u),
    uvec2(0xa317844cu, 0x03u),
    uvec2(0x8422221fu, 0x00u),
    uvec2(0xa317462eu, 0x03u),
    uvec2(0x910f462eu, 0x01u),
    uvec2(0x631fc62eu, 0x04u),
    uvec2(0xe317c62fu, 0x03u),
    uvec2(0x8210843eu, 0x07u),
    uvec2(0xe318c62fu, 0x03u),
    uvec2(0xc217843fu, 0x07u),
    uvec2(0x4217843fu, 0x00u),
    uvec2(0xa31e862eu, 0x07u),
    uvec2(0x631fc631u, 0x04u),
    uvec2(0x8842108eu, 0x03u),
    uvec2(0x9294211cu, 0x01u),
    uvec2(0x52519531u, 0x04u),
    uvec2(0xc2108421u, 0x07u),
    uvec2(0x631ad771u, 0x04u),
    uvec2(0x739ace71u, 0x04u),
    uvec2(0xa318c62eu, 0x03u),
    uvec2(0x4217c62fu, 0x00u),
    uvec2(0x9358c62eu, 0x05u),
    uvec2(0x5257c62fu, 0x04u),
    uvec2(0xe107043eu, 0x03u),
    uvec2(0x0842109fu, 0x01u),
    uvec2(0xa318c631u, 0x03u),
    uvec2(0x1518c631u, 0x01u),
    uvec2(0x775ac631u, 0x04u),
    uvec2(0x62a22a31u, 0x04u),
    uvec2(0x08422a31u, 0x01u),
    uvec2(0xc222221fu, 0x07u),
    uvec2(0x0420884cu, 0x03u),
    uvec2(0x90882106u, 0x01u),
    uvec2(0x8421084eu, 0x03u),
    uvec2(0x9084210eu, 0x03u),
    uvec2(0x01f07c00u, 0x00u),
    uvec2(0x084f9080u, 0x00u),
    uvec2(0x000f8000u, 0x00u),
    uvec2(0x2aefbaa0u, 0x00u),
    uvec2(0x00400080u, 0x00u),
    uvec2(0x08000000u, 0x01u),
    uvec2(0x88400080u, 0x00u),
    uvec2(0x08208888u, 0x02u),
    uvec2(0x88882082u, 0x00u),
    uvec2(0x42211110u, 0x00u),
    uvec2(0x08210888u, 0x02u),
    uvec2(0x88842082u, 0x00u),
    uvec2(0xc0000000u, 0x07u),
    uvec2(0x15f52beau, 0x00u),
    uvec2(0x83daf62eu, 0x07u)
);
const int spectrum[] = int[](28, 25, 14, 12, 29, 27, 30, 22);
const int templates[] = int[](
    -1, -1, 15, 23, -1, 24, 27, 11, 18, 29, 50, 27, -1, 29, 51, -1, 36, -1, 27, 14, 29, 30, 27, 23, -1, 31, 14, 12, 2, 50, 27, -1, 29, 51, 46, -1, 37,
    -1, -1, 18, 15, -1, 50, 27, -1, 47, -1, 21, 18, 22, 18, 29, 51, -1, 36, -1, 22, 10, 28, 28, -1, 41, 40, -1, 15, 21, 30, 33, 46, -1, 37, -1, -1, -1,
    -1, -1, 21, 14, 29, -1, 38, 33, -1, 34, 39, -1, 40, -1, 32, 10, 27, 25, 50, 15, 27, 10, 22, 14, -1, 13, 14, 25, 29, 17, 51, 46, -1, -1, -1, -1, -1,
    -1, -1, 27, 10, 34, -1, 40, -1, 21, 14, 23, 28, 50, 27, 10, 34, -1, 13, 29, 51, 46, -1, 49, 49, -1, 29, 27, 10, 12, 14, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 0, 1, 0, 0, 1, 1, 1, 0, -1, -1, 0, 33, 2, 10, -1, -1, 38, 0, 1, 3, -1, 0, 5, 5, -1, 1, 0, 8, 39, -1, -1, -1, -1, -1, -1,
    -1, -1, 32, 17, 18, 21, 14, -1, 50, 27, 48, 0, 51, -1, 36, -1, 14, 23, 14, 27, 16, 34, -1, 41, 40, -1, 27, 43, 27, 46, -1, 37, -1, -1, -1, -1, -1
);
float hash(vec2 p) {
    vec3 value = fract(vec3(p.xyx) * 0.1031);
    value += dot(value, value.yzx + 33.33);
    return fract((value.x + value.y) * value.z);
}

mat2 rotation(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat2(c, s, -s, c);
}

float starLayer(vec2 position, vec2 drift, float spacing, float density) {
    vec2 sky = (position + drift) / spacing;
    vec2 tile = floor(sky);
    float seed = hash(tile + spacing);
    if (seed < density) return 0.0;
    vec2 location = 0.17 + 0.66 * vec2(hash(tile + 91.0), hash(tile + 57.0));
    return (1.0 - smoothstep(0.05, 0.20, length(fract(sky) - location))) * seed;
}

bool glyphInterior(vec2 local) {
    vec2 position = local * cellSize;
    return position.x >= 1.0 && position.x < 6.0 && position.y >= 1.0 && position.y < 8.0;
}

float ink(int glyph, vec2 local) {
    if (glyph < 0) return 0.0;
    vec2 bitmap = floor(local * cellSize) - vec2(1.0);
    uint bit = uint(bitmap.y * 5.0 + bitmap.x);
    uvec2 bits = font[glyph];
    return float(bit < 32u ? ((bits.x >> bit) & 1u) : ((bits.y >> (bit - 32u)) & 1u));
}

vec3 codeColor(vec2 pixel, float collapse) {
    vec2 center = fieldSize * vec2(0.5, 0.49);
    float aperture = mix(length(fieldSize) * 0.52, min(fieldSize.x, fieldSize.y) * 0.073, collapse);
    if (length(pixel - center) > aperture) return vec3(0.0);
    vec2 source = rotation(-0.32 * collapse) * (pixel - center) / mix(1.0, 0.26, collapse) + center;
    if (any(lessThan(source, vec2(0.0))) || any(greaterThanEqual(source, fieldSize))) return vec3(0.0);
    vec2 grid = source / cellSize;
    if (!glyphInterior(fract(grid))) return vec3(0.0);
    vec2 cell = floor(grid);
    float rowSeed = hash(vec2(cell.y, 37.0));
    float wait = cell.y * cellSize.y / fieldSize.y * 2.45 + 0.42 * rowSeed;
    float end = (fieldSize.x / cellSize.x) * smoothstep(0.0, 2.55, elapsed - wait);
    if (cell.x >= end) return vec3(0.0);

    int row = int(cell.y);
    int column = int(cell.x);
    int glyph = blank;
    float brightness = mix(0.32, 0.92, rowSeed);
    vec3 tint = rowSeed > 0.63 ? secondaryColor.rgb : accentColor.rgb;
    if (row % 11 == 3 && column >= 4 && column < 12) {
        glyph = spectrum[column - 4];
        tint = headColor.rgb;
        brightness = 1.0;
    } else if (column < 4) {
        glyph = int(floor(hash(cell) * 16.0));
    } else if (column < 4 + 37) {
        glyph = templates[(row % 6) * 37 + column - 4];
    } else if (column % 9 != 0) {
        glyph = int(floor(hash(cell + vec2(2.0, 17.0)) * float(55)));
    }
    if (cell.x + 1.0 >= end && end < fieldSize.x / cellSize.x - 1.0) {
        glyph = 52;
        brightness = 1.0;
        tint = headColor.rgb;
    }
    return tint * ink(glyph, fract(grid)) * brightness * (1.0 - smoothstep(7.72, 8.02, elapsed));
}

vec3 burstColor(vec2 grid, float span) {
    float charge = smoothstep(6.55, 7.60, elapsed);
    float pulse = smoothstep(7.78, 8.92, elapsed);
    vec2 p = ((floor(grid) + 0.5) * cellSize - fieldSize * vec2(0.5, 0.49)) / span;
    float distance = length(p);
    float radius = mix(0.073, 0.66, pulse);
    float rim = 1.0 - smoothstep(0.006, mix(0.024, 0.055, pulse), abs(distance - radius));
    float seed = hash(floor(grid));
    float light = rim * charge * (1.0 - smoothstep(0.15, 1.0, pulse));
    return mix(accentColor.rgb, headColor.rgb, seed) *
        ink(int(floor(seed * 55.0)), fract(grid)) * light;
}

vec3 holeColor(vec2 grid, float reveal, float span) {
    vec2 cell = floor(grid);
    float shot = max(0.0, elapsed - 6.25);
    float radius = span * mix(0.054, 0.17 + 0.012 * sin(shot * 0.29), reveal);
    vec2 center = fieldSize * vec2(0.5, 0.49) + radius * reveal * vec2(0.18 * sin(shot * 0.43), 0.12 * sin(shot * 0.63));
    vec2 cellPosition = (cell + 0.5) * cellSize;
    vec2 point = (cellPosition - center) / radius;
    float distance = length(point);
    float angle = atan(point.y, point.x);
    float seed = hash(cell);
    float tilt = 0.17 + 0.21 * sin(shot * 0.36);
    float inclination = 4.0 + 1.15 * sin(shot * 0.27);

    // Las bandas proyectan el disco inclinado; los arcos de arriba y abajo forman la lente.
    vec2 disk = rotation(tilt) * point;
    vec2 orbit = vec2(disk.x, (disk.y - 0.10) * inclination);
    float orbitRadius = length(orbit);
    float orbitAngle = atan(orbit.y, orbit.x);
    float band = smoothstep(1.0, 1.18, orbitRadius) * (1.0 - smoothstep(2.9, 3.95, orbitRadius));
    float materialAngle = orbitAngle - shot * (0.48 + 0.93 / max(0.7, orbitRadius));
    float wave = 0.5 + 0.5 * cos(orbitRadius * 23.0 + materialAngle * 5.0);
    float strand = 0.40 + 0.60 * wave * wave;
    float eddy = 0.56 + 0.44 * sin(materialAngle * 7.0 + orbitRadius * 12.0);
    float doppler = 0.63 + 0.37 * (1.0 - smoothstep(-1.3, 1.6, disk.x));
    bool front = disk.y > 0.19;
    float diskLight = (distance > 1.0 || front) ? band * strand * eddy * doppler * (front ? 1.0 : 0.68) : 0.0;

    float lensDistance = length(vec2(disk.x / 1.53, disk.y / (disk.y < 0.0 ? 1.27 : 1.07)));
    float lens = (1.0 - smoothstep(0.015, 0.095, abs(lensDistance - 1.0))) *
        smoothstep(0.08, 0.42, abs(point.y)) * (point.y < 0.0 ? 0.85 : 0.38);
    // Las crestas giran alrededor del horizonte y dejan una estela detrás.
    float rimPhase = fract((shot * 3.10 - angle) / tau);
    float rimHead = 1.0 - smoothstep(0.018, 0.22, rimPhase);
    float rimEcho = 0.68 * (1.0 - smoothstep(0.015, 0.15, fract(rimPhase + 0.46)));
    float rimSweep = max(rimHead, rimEcho);
    float rimCoverage = 1.0 - smoothstep(0.012, mix(0.092, 0.155, rimSweep), abs(distance - 1.045));
    float ring = rimCoverage * (0.38 + 0.78 * rimSweep);

    // El flujo se muestrea río arriba para que cada marca se desplace hacia el horizonte.
    float streamAngle = angle - shot * 0.39 / max(1.0, distance);
    float spiral = 1.0 - smoothstep(0.04, 0.22, abs(fract(streamAngle / tau * 3.0 + distance * 0.43) - 0.5));
    vec2 flow = vec2(fract(streamAngle / tau) * 52.0, (distance + shot * 0.46) * 8.0);
    float grain = hash(floor(flow));
    float pulse = 1.0 - smoothstep(0.12, 0.48, abs(fract(flow.y) - 0.5));
    float infall = distance > 1.02 && grain > 0.52 ?
        spiral * pulse * (1.0 - smoothstep(1.75, 5.1, distance)) * (0.22 + 0.78 * grain) : 0.0;
    float stars = 0.0;
    if (distance > 1.06) {
        float farStars = starLayer(grid, shot * vec2(0.24, 0.13), 5.0, 0.63);
        float nearStars = starLayer(grid, shot * vec2(0.95, -0.34), 8.0, 0.62);
        stars = max(farStars * 0.47, nearStars * 0.76);
    }
    float light = max(max(lens, ring), max(diskLight, max(infall, stars)));
    vec3 tint = mix(accentColor.rgb, secondaryColor.rgb, smoothstep(-2.2, 1.8, disk.x));
    tint = mix(tint, headColor.rgb, clamp(max(ring * (0.55 + 0.4 * rimSweep), stars * 0.85), 0.0, 1.0));
    float diskGlyph = hash(floor(vec2(fract(materialAngle / tau) * 65.0, orbitRadius * 11.0)));
    float rimGlyph = hash(vec2(floor(rimPhase * 70.0), 81.0));
    float grainGlyph = ring >= max(diskLight, max(infall, lens)) ? rimGlyph
        : infall > max(diskLight, lens) ? grain
        : diskLight > lens ? diskGlyph : seed;
    int glyph = (stars > max(infall, diskLight) && stars > max(lens, ring)) ? 45 :
        int(floor(grainGlyph * float(55)));

    float planetTime = elapsed - 12.0;
    float progress = mod(planetTime, 29.0) / 7.0;
    if (planetTime >= 0.0 && progress < 1.0 && distance > 1.02) {
        float direction = mod(floor(planetTime / 29.0), 2.0) < 1.0 ? 1.0 : -1.0;
        float orbit = direction * (0.55 - progress * 2.0);
        float approach = mix(0.77, length(fieldSize) / radius * 0.47, pow(1.0 - progress, 1.5));
        vec2 planet = vec2(direction * cos(orbit), 0.83 * sin(orbit)) * approach;
        vec2 surface = (point - planet) / vec2(mix(0.39, 0.63, progress), mix(0.39, 0.19, progress));
        float disc = dot(surface, surface);
        if (disc <= 1.0) {
            float shade = clamp(sqrt(1.0 - disc) * 0.83 - surface.x * 0.49, 0.0, 1.0);
            light = (0.24 + shade * 0.76) * min(smoothstep(0.0, 0.1, progress), 1.0 - smoothstep(0.8, 1.0, progress));
            tint = mix(secondaryColor.rgb, headColor.rgb, shade);
            glyph = shade > 0.72 ? 54 : shade > 0.5 ? 24 : 45;
        }
    }

    return tint * ink(glyph, fract(grid)) * clamp(light * reveal * 1.42, 0.0, 1.0);
}

void main() {
    vec2 pixel = qt_TexCoord0 * fieldSize;
    vec2 grid = pixel / cellSize;
    float span = min(fieldSize.x, fieldSize.y);
    float reveal = smoothstep(7.82, 9.18, elapsed);
    vec3 base = backgroundColor.rgb * 0.28;
    vec3 ascii = elapsed < 8.02 ? codeColor(pixel, smoothstep(6.0, 7.72, elapsed)) : vec3(0.0);
    if (glyphInterior(fract(grid))) {
        if (elapsed >= 6.55 && elapsed < 8.92) ascii += burstColor(grid, span);
        if (reveal > 0.0) ascii += holeColor(grid, reveal, span);
    }
    fragColor = vec4(clamp(base + ascii, 0.0, 1.0), 1.0) * qt_Opacity;
}
