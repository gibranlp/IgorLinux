#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float elapsed;
    vec2 grid;
    vec2 cell;
    vec4 backgroundColor;
    vec4 foregroundColor;
    vec4 accentColor;
    vec4 secondaryColor;
    vec4 blendColor;
    vec4 bodyA;
    vec4 bodyB;
    vec4 bodyC;
    vec4 bodyD;
    vec4 bodyE;
    vec4 bodyF;
    vec3 planetKinds;
    vec3 igorKinds;
    vec4 orbiter;
    float orbiterKind;
};
layout(binding = 1) uniform sampler2D art;

// Unidades: el radio del horizonte vale 1. Cada celda sigue un rayo que la gravedad va doblando,
// por eso el disco se ve también por encima y por debajo del horizonte.
const float DISK_INNER = 2.7, DISK_OUTER = 9.5, CAMERA = 17.0;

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
float luminance(vec3 color) { return dot(color, vec3(0.25, 0.60, 0.15)); }
vec3 themed(vec3 color) {
    float high = max(color.r, max(color.g, color.b)), low = min(color.r, min(color.g, color.b));
    float span = max(high - low, 0.0001);
    float hue = high == color.r ? mod((color.g - color.b) / span, 6.0)
        : high == color.g ? (color.b - color.r) / span + 2.0 : (color.r - color.g) / span + 4.0;
    return hue < 0.75 || hue > 5.2 ? accentColor.rgb : hue < 2.0 ? blendColor.rgb : secondaryColor.rgb;
}
// Dos fases que se relevan: así el gas gira más rápido adentro sin enrollarse sin fin.
float gas(vec3 p, float r) {
    float spin = 9.0 * pow(r, -1.5), total = 0.0;
    for (int k = 0; k < 2; k++) {
        float phase = fract(elapsed / 9.0 + float(k) * 0.5);
        float turn = spin * phase * 9.0;
        vec2 around = mat2(cos(turn), -sin(turn), sin(turn), cos(turn)) * p.xz / r;
        float streak = 0.62 * noise(vec2(r * 4.2, float(k) * 9.0) + around * 2.6)
            + 0.38 * noise(vec2(r * 11.0, 4.0) + around * 5.0);
        total += streak * (1.0 - abs(phase * 2.0 - 1.0));
    }
    return total;
}
// Regresa color premultiplicado, con cobertura en alfa.
vec4 disk(vec3 p, vec3 ray, float r) {
    float body = smoothstep(DISK_INNER, DISK_INNER + 0.5, r) * (1.0 - smoothstep(DISK_OUTER * 0.55, DISK_OUTER, r));
    if (body <= 0.0) return vec4(0.0);
    float heat = pow(DISK_INNER / r, 1.15);
    vec3 orbit = normalize(vec3(-p.z, 0.0, p.x));
    float beam = 1.0 - 0.38 * dot(orbit, normalize(ray));
    float glow = clamp(body * (0.22 + 1.25 * gas(p, r)) * (0.30 + 1.10 * heat) * beam, 0.0, 1.0);
    vec3 tint = mix(secondaryColor.rgb, accentColor.rgb, smoothstep(0.24, 0.52, heat * beam));
    tint = mix(tint, foregroundColor.rgb, smoothstep(0.62, 1.0, heat * glow) * 0.8);
    return vec4(tint * glow, clamp(glow * 1.15, 0.0, 1.0));
}
// La marea estira lo que cae en dirección al hoyo.
float tide(float r) { return 1.0 + 5.0 * pow(clamp((7.0 - r) / 6.0, 0.0, 1.0), 1.7); }
// Cerca del horizonte la luz ya casi no escapa: primero enrojece hacia el acento y luego se apaga.
vec4 redshift(vec4 light, float r) {
    light.rgb = mix(accentColor.rgb * light.a * 0.7, light.rgb, smoothstep(1.3, 3.6, r));
    return light * smoothstep(1.0, 2.3, r);
}

vec4 planet(vec3 from, vec3 to, vec4 orb, float kind) {
    float r = length(orb.xyz), pull = tide(r);
    vec3 inward = orb.xyz / r;
    vec3 a = from - orb.xyz, b = to - orb.xyz;
    a -= inward * dot(a, inward) * (1.0 - 1.0 / pull);
    b -= inward * dot(b, inward) * (1.0 - 1.0 / pull);
    vec3 d = b - a;
    float size = orb.w / sqrt(pull);
    float A = dot(d, d), B = dot(a, d), C = dot(a, a) - size * size;
    vec4 found = vec4(0.0);
    // Anillos para uno de cada cuatro planetas.
    if (kind > 2.5 && a.y * b.y < 0.0) {
        vec3 hit = mix(a, b, a.y / (a.y - b.y));
        float ring = length(hit) / size;
        if (ring > 1.35 && ring < 2.2) {
            float level = 0.45 + 0.35 * step(0.5, fract(ring * 3.5));
            found = vec4(blendColor.rgb * level, level);
        }
    }
    float root = B * B - A * C;
    if (root > 0.0) {
        float t = (-B - sqrt(root)) / A;
        if (t >= 0.0 && t <= 1.0) {
            vec3 n = normalize(a + d * t);
            // El disco es la fuente de luz, así que alumbra el lado que mira al hoyo.
            float lit = 0.44 + 0.56 * clamp(dot(n, -inward) * 0.75 + 0.35, 0.0, 1.0);
            float band = kind < 0.5 ? smoothstep(0.42, 0.58, noise(n.xy * 2.6 + kind + elapsed * 0.05))
                : 0.5 + 0.5 * sin(n.y * (6.0 + 3.0 * kind) + 1.6 * noise(n.xz * 3.0 + elapsed * 0.1));
            vec3 base = kind < 0.5 ? secondaryColor.rgb : kind < 1.5 ? accentColor.rgb : kind < 2.5 ? secondaryColor.rgb : accentColor.rgb;
            vec3 tint = mix(base, mix(foregroundColor.rgb, blendColor.rgb, 0.45), band * 0.6);
            found = vec4(tint * lit, 1.0);
        }
    }
    return found;
}
// Igor es un retrato plano que siempre mira a la cámara, pero su luz se dobla como la de todo lo demás.
vec4 igor(vec3 from, vec3 to, vec4 orb, float berth, vec3 right, vec3 up, vec3 facing) {
    float a = dot(from - orb.xyz, facing), b = dot(to - orb.xyz, facing);
    if (a * b > 0.0 || a == b) return vec4(0.0);
    vec3 hit = mix(from, to, a / (a - b)) - orb.xyz;
    vec2 local = vec2(dot(hit, right), dot(hit, up));
    float r = length(orb.xyz), pull = tide(r);
    vec2 inward = vec2(dot(orb.xyz, right), dot(orb.xyz, up)) / r;
    float reach = length(inward);
    if (reach > 0.05) {
        inward /= reach;
        local -= inward * dot(local, inward) * (1.0 - 1.0 / mix(1.0, pull, reach));
    }
    float turn = 0.6 * sin(elapsed * (0.4 + 0.13 * berth) + berth * 2.1);
    local = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * local * sqrt(pull) / orb.w;
    vec2 uv = vec2(0.5 + local.x * 0.5 * grid.y * cell.y / (grid.x * cell.x), 0.5 - local.y * 0.5);
    if (uv.x <= 0.0 || uv.x >= 1.0 || uv.y <= 0.0 || uv.y >= 1.0) return vec4(0.0);
    // Cada Igor vive en un cuarto de la textura.
    uv = (uv + vec2(mod(berth, 2.0), floor(berth / 2.0))) * 0.5;
    vec2 blur = vec2(0.003, 0.0055);
    vec4 s = 0.25 * (texture(art, uv + blur) + texture(art, uv - blur)
        + texture(art, uv + vec2(blur.x, -blur.y)) + texture(art, uv + vec2(-blur.x, blur.y)));
    if (s.a < 0.08) return vec4(0.0);
    vec3 color = s.rgb / s.a;
    float lum = luminance(color), high = max(color.r, max(color.g, color.b));
    float saturation = high > 0.12 ? (high - min(color.r, min(color.g, color.b))) / high : 0.0;
    vec3 body = mix(mix(backgroundColor.rgb, secondaryColor.rgb, 0.34), foregroundColor.rgb, pow(lum, 0.75));
    vec3 ink = mix(body, themed(color) * (0.45 + 0.55 * lum), smoothstep(0.22, 0.45, saturation));
    // Contorno claro para que un gato negro no se pierda en el espacio.
    vec2 edge = vec2(0.006);
    float around = min(min(texture(art, uv + vec2(edge.x, 0)).a, texture(art, uv - vec2(edge.x, 0)).a),
        min(texture(art, uv + vec2(0, edge.y * 1.6)).a, texture(art, uv - vec2(0, edge.y * 1.6)).a));
    ink = mix(mix(foregroundColor.rgb, accentColor.rgb, 0.45), ink, smoothstep(0.2, 0.9, around));
    return vec4(ink, 1.0) * smoothstep(0.08, 0.5, s.a);
}
vec4 fall(vec3 from, vec3 to, vec4 orb, float kind, vec3 right, vec3 up, vec3 facing) {
    if (kind < -0.5) return vec4(0.0);
    // Lo que está lejos del rayo ni se calcula.
    vec3 gap = from - orb.xyz;
    float reach = orb.w * 5.5 + 2.0;
    if (orb.w < 0.01 || dot(gap, gap) > reach * reach) return vec4(0.0);
    return redshift(kind > 9.0 ? igor(from, to, orb, kind - 10.0, right, up, facing) : planet(from, to, orb, kind), length(orb.xyz));
}
vec4 sky(vec3 ray) {
    float haze = noise(ray.xy * 3.0 + ray.z * 2.0) * noise(ray.yz * 5.0 + 8.0);
    vec4 light = vec4(mix(secondaryColor.rgb, accentColor.rgb, 0.25), 1.0) * haze * 0.30;
    vec2 place = floor(vec2(atan(ray.z, ray.x), asin(clamp(ray.y, -1.0, 1.0))) * vec2(170.0, 95.0));
    float star = hash(place + 17.0);
    if (star > 0.991) {
        float twinkle = 0.55 + 0.45 * sin(elapsed * (0.8 + 2.0 * hash(place)) + star * 900.0);
        light = mix(light, vec4(foregroundColor.rgb, 1.0), twinkle * (0.35 + 0.65 * hash(place + 5.0)));
    }
    return light;
}
// Los mundos de Interstellar giran alrededor del hoyo, fuera del disco: nunca caen, pero su luz sí se dobla.
vec4 world(vec3 from, vec3 to, vec4 orb, float kind, vec3 right, vec3 up, vec3 facing) {
    vec3 a = from - orb.xyz, d = to - from;
    float A = dot(d, d), B = dot(a, d), root = B * B - A * (dot(a, a) - orb.w * orb.w);
    if (root <= 0.0) return vec4(0.0);
    float t = (-B - sqrt(root)) / A;
    if (t < 0.0 || t > 1.0) return vec4(0.0);
    vec3 normal = (a + d * t) / orb.w;
    vec3 n = vec3(dot(normal, right), dot(normal, up), -dot(normal, facing));
    vec2 ground = vec2(n.x + elapsed * 0.035, n.y);
    vec3 tint;
    if (kind < 0.5) {
        // Miller: puro mar, con olas enormes que lo recorren.
        float swell = 0.5 + 0.5 * sin(n.y * 13.0 + 2.2 * noise(ground * 2.5) + elapsed * 0.5);
        tint = mix(secondaryColor.rgb * 0.75, foregroundColor.rgb, pow(swell, 5.0) * 0.8);
    } else if (kind < 1.5) {
        // Mann: hielo y nubes congeladas.
        float ice = 0.6 * noise(ground * 3.0) + 0.4 * noise(ground * 8.0 + 5.0);
        tint = mix(blendColor.rgb * 0.7, foregroundColor.rgb, smoothstep(0.3, 0.62, ice));
    } else {
        // Edmunds: desierto con manchas de tierra habitable.
        float land = 0.7 * noise(ground * 2.4 + 9.0) + 0.3 * noise(ground * 7.0);
        tint = mix(accentColor.rgb, secondaryColor.rgb * 0.6, smoothstep(0.46, 0.6, land));
    }
    float lit = 0.52 + 0.48 * smoothstep(-0.35, 0.75, dot(normal, -normalize(orb.xyz)));
    return vec4(tint * lit, 1.0);
}
vec4 trace(vec2 id) {
    float tall = grid.y * cell.y;
    vec2 screen = vec2((id.x - grid.x * 0.5) * cell.x, (grid.y * 0.5 - id.y) * cell.y) / tall;
    // En pantallas verticales se aleja para que el disco no se salga por los lados.
    screen *= max(1.0, 1.45 * tall / (grid.x * cell.x));
    float roll = -0.13 + 0.03 * sin(elapsed * 0.05);
    screen = mat2(cos(roll), sin(roll), -sin(roll), cos(roll)) * screen;

    float azimuth = elapsed * 0.012, tilt = 0.135 + 0.055 * sin(elapsed * 0.07);
    vec3 eye = CAMERA * vec3(cos(azimuth) * cos(tilt), sin(tilt), sin(azimuth) * cos(tilt));
    vec3 forward = -normalize(eye);
    vec3 right = normalize(cross(forward, vec3(0, 1, 0))), up = cross(right, forward);
    vec3 at = eye, velocity = normalize(forward + (screen.x * right + screen.y * up) * 1.12);
    float momentum = dot(cross(at, velocity), cross(at, velocity));

    vec4 total = vec4(0.0);
    float swallowed = 0.0;
    for (int i = 0; i < 150; i++) {
        float r = length(at);
        if (r < 1.0) { swallowed = 1.0; break; }
        if ((r > CAMERA + 3.0 && dot(at, velocity) > 0.0) || total.a > 0.985) break;
        float stride = clamp((r - 0.8) * 0.13, 0.035, 1.1);
        velocity += -1.5 * momentum * at / pow(r, 5.0) * stride;
        vec3 next = at + velocity * stride;
        vec4 hit = fall(at, next, bodyA, planetKinds.x, right, up, forward);
        if (hit.a == 0.0) hit = fall(at, next, bodyB, planetKinds.y, right, up, forward);
        if (hit.a == 0.0) hit = fall(at, next, bodyC, planetKinds.z, right, up, forward);
        if (hit.a == 0.0) hit = fall(at, next, bodyD, igorKinds.x, right, up, forward);
        if (hit.a == 0.0) hit = fall(at, next, bodyE, igorKinds.y, right, up, forward);
        if (hit.a == 0.0) hit = fall(at, next, bodyF, igorKinds.z, right, up, forward);
        if (hit.a == 0.0 && orbiter.w > 0.01) {
            vec3 gap = at - orbiter.xyz;
            float reach = orbiter.w + stride * 1.3;
            if (dot(gap, gap) < reach * reach) hit = world(at, next, orbiter, orbiterKind, right, up, forward);
        }
        total += (1.0 - total.a) * hit;
        if (at.y * next.y < 0.0) {
            vec3 cross_ = mix(at, next, at.y / (at.y - next.y));
            total += (1.0 - total.a) * disk(cross_, velocity, length(cross_));
        }
        at = next;
    }
    float light = step(0.5, luminance(backgroundColor.rgb));
    // En temas claros el horizonte se pinta con la tinta oscura del tema para que siga siendo un hoyo.
    vec4 behind = swallowed > 0.5 ? vec4(foregroundColor.rgb, 1.0) * light * 0.92 : sky(normalize(velocity));
    total += (1.0 - total.a) * behind;
    return clamp(total, 0.0, 1.0);
}
void main() {
    vec2 id = floor(qt_TexCoord0 * grid);
    // Dos rayos por celda; con uno solo el anillo de luz se ve cortado.
    vec4 total = 0.5 * (trace(id + vec2(0.3, 0.25)) + trace(id + vec2(0.7, 0.75)));
    vec3 result = backgroundColor.rgb * (1.0 - total.a) + total.rgb;
    float strength = abs(luminance(result) - luminance(backgroundColor.rgb))
        / max(0.2, abs(luminance(foregroundColor.rgb) - luminance(backgroundColor.rgb)));
    float glyph = floor(clamp(pow(strength, 0.75) * 1.05, 0.0, 1.0) * 14.9 + hash(id + 7.0) * 0.95);
    fragColor = vec4(result, glyph / 255.0);
}
