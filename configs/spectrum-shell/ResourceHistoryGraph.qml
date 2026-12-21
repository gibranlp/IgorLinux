import QtQuick

Canvas {
    id: graph
    required property var samples
    required property color accent
    property real maximum: 100
    property bool animated: true
    property real blend: 1
    implicitHeight: 44

    onSamplesChanged: {
        reveal.stop();
        blend = animated && visible && samples.length > 1 ? 0 : 1;
        if (blend === 0) reveal.restart();
        requestPaint();
    }
    onBlendChanged: requestPaint()
    onAccentChanged: requestPaint()
    onMaximumChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onAnimatedChanged: {
        if (!animated) {
            reveal.stop();
            blend = 1;
        }
    }

    NumberAnimation {
        id: reveal
        target: graph
        property: "blend"
        to: 1
        duration: 350
        easing.type: Easing.OutCubic
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const inset = 4;
        const base = height - inset;
        const span = width - 2 * inset;
        const count = samples.length;
        let connected = false;
        ctx.strokeStyle = accent;
        ctx.fillStyle = accent;
        ctx.lineWidth = 2;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.beginPath();
        for (let index = 0; index < count; ++index) {
            let value = samples[index];
            if (!Number.isFinite(value)) {
                connected = false;
                continue;
            }
            if (index === count - 1 && index > 0 && Number.isFinite(samples[index - 1]))
                value = samples[index - 1] + (value - samples[index - 1]) * blend;
            const x = inset + span * (1 - (count - 1 - index) / 23);
            const y = base - Math.max(0, Math.min(1, value / maximum)) * (base - inset);
            if (connected) ctx.lineTo(x, y);
            else ctx.moveTo(x, y);
            ctx.fillRect(x - 1, y - 1, 2, 2);
            connected = true;
        }
        ctx.stroke();
    }
}
