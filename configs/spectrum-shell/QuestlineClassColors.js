.pragma library
.import "ShellPalette.js" as ShellPalette

function forClass(name, colors) {
    const key = String(name || "").toLowerCase().replace(/[^a-z]/g, "");
    const feature = ({
        codewarlock: "questline",
        taskpaladin: "igor",
        mindsage: "network",
        systemsarchitect: "displays",
        timechronomancer: "time",
        archaccountant: "accent_alt"
    })[key];
    return feature ? ShellPalette.accent(colors, feature) : colors.muted;
}
