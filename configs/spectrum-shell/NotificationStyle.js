.pragma library

const swarmColors = {
    background: "#3b2059",
    alternate: "#4a2d68",
    accent: "#e3c6ff",
    foreground: "#f8efff",
    muted: "#d6c0e9"
};
const hydrationColors = {
    background: "#123d64",
    alternate: "#204c77",
    accent: "#a9dcff",
    foreground: "#eff8ff",
    muted: "#b8d4ec"
};

function kind(notification) {
    if (String(notification.appName || "").toLowerCase() !== "questline") return "";
    const hint=notification.questlineKind || (notification.hints || {})["x-questline-kind"] || "";
    if (["swarm","hydration","hydration-progress"].includes(hint)) return hint;
    const icon=String(notification.iconSource || notification.appIcon || "");
    if (icon.includes("notification_swarm.png")) return "swarm";
    if (icon.includes("hydration.png")) return /reminder/i.test(notification.summary || "") ? "hydration" : "hydration-progress";
    if (/^hydration reminder$/i.test(notification.summary || "")) return "hydration";
    return "";
}
function token(notification) {
    return String(notification.reminderToken || (notification.hints || {})["x-questline-reminder-token"] || "");
}
function palette(notification, colors) {
    const type = kind(notification);
    const cardColors = type === "swarm" ? swarmColors : type.startsWith("hydration") ? hydrationColors : {
        background: colors.surface,
        alternate: colors.surface_alt,
        accent: colors.accent,
        foreground: colors.foreground,
        muted: colors.muted
    };
    return Object.assign({kind: type, persistent: type === "hydration"}, cardColors);
}
function isStableUpdate(notification) {
    return notification.stableUpdate === true || (["Igor Linux Updates", "SpectrumOS Updates"].includes(notification.appName) && (notification.hints || {})["x-spectrumos-kind"] === "stable-updates");
}
function isIncomingPhoneCall(notification) {
    const hints = notification.hints || {};
    return hints["x-kde-eventId"] === "callReceived"
        && (String(notification.appName || "").toLowerCase() === "kde connect"
            || ["org.kde.kdeconnect.daemon", "org.kde.kdeconnect"].includes(hints["desktop-entry"]));
}

function actions(notification) {
    if (isStableUpdate(notification)) return [{identifier:"spectrum-open-updates",text:"Open Updates"}];
    if (kind(notification)==="hydration") return [{identifier:"questline-drink",text:"Drink"}];
    const available = Array.from(notification.actions || []).filter(action=>action.identifier!=="default").map(action=>({identifier:action.identifier,text:action.text}));
    if (isIncomingPhoneCall(notification))
        available.unshift({identifier: "spectrum-open-android-mirror", text: "Open Android Mirror"});
    return available;
}

function historyActionEnabled(notification, identifier, active) {
    if (notification.actionBusy) return false;
    if (identifier === "spectrum-open-updates" && isStableUpdate(notification)) return true;
    if (identifier === "questline-drink" && kind(notification) === "hydration")
        return !notification.actionClosed && (active || !!token(notification));
    return active;
}

function snapshot(notification, iconSource) {
    return {notificationId: Number(notification.id === undefined ? notification.notificationId : notification.id),
        appName: String(notification.appName || ""), summary: String(notification.summary || ""),
        body: String(notification.body || ""), iconSource: String(iconSource || notification.iconSource || notification.appIcon || ""),
        questlineKind: kind(notification), reminderToken: token(notification), stableUpdate: isStableUpdate(notification),
        actionsJson: JSON.stringify(actions(notification))};
}

function hydrationFill(notification) {
    const match = String(notification.body || "").match(/(?:^|\s)(\d+)\s*\/\s*(\d+)\s+today\b/i);
    if (!match || Number(match[2]) <= 0) return 0;
    return Math.min(1, Number(match[1]) / Number(match[2]));
}

function displayAppName(name) {
    switch (name) {
    case "SpectrumOS": return "Igor Linux";
    case "SpectrumOS Updates": return "Igor Linux Updates";
    case "SpectrumOS Color Picker":
    case "Igor Linux Color Picker": return "Igor Color Picker";
    default: return name;
    }
}
