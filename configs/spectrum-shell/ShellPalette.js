.pragma library

const featureRoles = {
    accent_alt: "accent_alt", media: "accent_alt", audio: "accent_alt",
    audioRecorder: "accent_alt", mouse: "accent_alt", typography: "accent_alt",
    calculator: "accent_alt", clipboard: "accent_alt", color: "accent_alt", "default-apps": "accent_alt",
    accent_3: "accent_3", network: "accent_3", wifi: "accent_3", battery: "accent_3",
    "battery-level": "accent_3", services: "accent_3", spectrumdrop: "accent_3",
    updates: "accent_3", "system-health": "accent_3", vpn: "accent_3", hydration: "accent_3",
    accent_4: "accent_4", weather: "accent_4", brightness: "accent_4", night: "accent_4",
    "night-color": "accent_4", nightcolor: "accent_4", favorites: "accent_4", time: "accent_4",
    "game-mode": "accent_4", focus: "accent_4", breaks: "accent_4", "keep-awake": "accent_4", timer: "accent_4",
    accent_5: "accent_5", notifications: "accent_5", wallpapers: "accent_5", screenshot: "accent_5",
    recorder: "accent_5", webapps: "accent_5", appstore: "accent_5", igor: "accent_5", welcome: "accent_5",
    bluetooth: "accent", displays: "accent", shortcuts: "accent", hotkey: "accent", password: "accent",
    session: "accent", appimages: "accent", questline: "accent", dashboard: "accent"
};

function channels(color) {
    if (typeof color !== "string" || !/^#[0-9a-f]{6}$/i.test(color))
        return null;
    return [1, 3, 5].map(offset => parseInt(color.slice(offset, offset + 2), 16));
}

function hex(rgb) {
    return "#" + rgb.map(value => Math.round(value).toString(16).padStart(2, "0")).join("");
}

function mix(source, target, fraction) {
    return source.map((value, index) => value + (target[index] - value) * fraction);
}

function luminance(rgb) {
    const linear = rgb.map(value => {
        const channel = value / 255;
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
    });
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2];
}

function minimumContrast(rgb, backgrounds) {
    const light = luminance(rgb);
    return Math.min(...backgrounds.map(background =>
        (Math.max(light, background) + 0.05) / (Math.min(light, background) + 0.05)));
}

function readable(rgb, backgrounds) {
    if (minimumContrast(rgb, backgrounds) >= 4.5)
        return hex(rgb);
    const dark = [0, 0, 0];
    const light = [255, 255, 255];
    const target = minimumContrast(light, backgrounds) > minimumContrast(dark, backgrounds) ? light : dark;
    for (let step = 1; step < 32; ++step) {
        const candidate = mix(rgb, target, step / 32).map(Math.round);
        if (minimumContrast(candidate, backgrounds) >= 4.5)
            return hex(candidate);
    }
    return hex(target);
}

function surfaceLuminances(roles) {
    return ["background", "surface", "surface_alt"].map(key => channels(roles[key]))
        .filter(rgb => rgb !== null).map(luminance);
}

function withFeatureAccents(roles) {
    const colors = {};
    for (const role of ["background", "surface", "surface_alt", "foreground", "muted", "accent", "accent_alt"])
        colors[role] = roles[role];
    const base = channels(colors.accent);
    const backgrounds = surfaceLuminances(colors);
    if (!base || !backgrounds.length)
        return colors;
    const alternate = channels(colors.accent_alt) || base;
    const featureAccents = {
        accent: readable(base, backgrounds),
        accent_alt: readable(alternate, backgrounds),
        accent_3: readable(mix(base, alternate, 0.22), backgrounds),
        accent_4: readable(mix(base, alternate, 0.54), backgrounds),
        accent_5: readable(mix(base, alternate, 0.8), backgrounds)
    };
    return Object.assign(colors, {featureAccents});
}

function accent(colors, feature) {
    const role = featureRoles[feature] || "accent";
    if (colors.featureAccents?.[role])
        return colors.featureAccents[role];
    return withFeatureAccents(colors).featureAccents?.[role] || colors[role] || colors.accent;
}

function tintedSurface(colors, feature, fraction) {
    const surface = channels(colors.surface);
    const tint = channels(accent(colors, feature));
    const ink = channels(colors.foreground);
    if (!surface || !tint || !ink)
        return colors.surface;
    const mixed = mix(surface, tint, fraction).map(Math.round);
    return minimumContrast(ink, [luminance(mixed)]) >= 4.5 ? hex(mixed) : colors.surface;
}

function blendAccents(colors, first, second) {
    const base = accent(colors, first);
    const start = channels(base);
    const end = channels(accent(colors, second));
    const backgrounds = surfaceLuminances(colors);
    return start && end && backgrounds.length ? readable(mix(start, end, 0.5), backgrounds) : base;
}
