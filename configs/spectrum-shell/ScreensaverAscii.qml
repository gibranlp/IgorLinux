pragma ComponentBehavior: Bound

import QtQuick
import "ScreensaverAscii.js" as Ascii

Rectangle {
    id: scene
    required property var colors
    required property string effect
    property bool running: false
    property int bookmark: 0
    signal chapterReached(int stop)
    readonly property bool animating: running && visible
    property real elapsed: 0
    property real startedAt: 0
    property var planes: Ascii.render(effect, 0)
    color: colors.background
    clip: true

    function renderFrame(seconds): void {
        elapsed = Math.max(0, seconds);
        planes = Ascii.render(effect, elapsed);
        if (effect === "questline" && igorScene.fallback && running)
            chapterReached(Ascii.chapterStart(Ascii.moment(elapsed).stop));
    }

    onAnimatingChanged: if (animating) {
        const start = effect === "questline" ? Ascii.arrivals[Ascii.chapterStart(bookmark)] : 0;
        startedAt = Date.now() - start * 1000;
        renderFrame(start);
    }
    onEffectChanged: renderFrame(0)

    FontMetrics {
        id: metrics
        font { family: "DejaVu Sans Mono"; pixelSize: scene.effect === "igor" ? 14 : 16 }
    }

    ScreensaverIgorLoader {
        id: igorScene
        anchors.fill: parent
        colors: scene.colors
        mode: scene.effect === "questline" ? "atlas" : scene.effect
        bookmark: scene.bookmark
        onChapterReached: stop => scene.chapterReached(stop)
        running: scene.running
    }

    Item {
        visible: igorScene.fallback
        width: metrics.advanceWidth("M") * Ascii.columns
        height: Math.ceil(metrics.height) * Ascii.rows
        anchors.centerIn: parent
        scale: (scene.effect === "igor" ? 0.64 : 0.78) * Math.min(scene.width / width, scene.height / height)

        Repeater {
            model: [scene.colors.muted, scene.colors.accent,
                scene.colors.accent_alt || scene.colors.accent, scene.colors.foreground]

            Text {
                required property int index
                required property color modelData
                text: scene.planes[index] || ""
                textFormat: Text.PlainText
                color: modelData
                font: metrics.font
                lineHeightMode: Text.FixedHeight
                lineHeight: Math.ceil(metrics.height)
            }
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: scene.animating && igorScene.fallback
        onTriggered: scene.renderFrame((Date.now() - scene.startedAt) / 1000)
    }
}
