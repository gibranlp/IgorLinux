import QtQuick
import QtQuick.Effects
import "NotificationStyle.js" as NotificationStyle

Item {
    id: icon
    required property var notification
    required property var palette
    property bool animate: true
    readonly property bool hydration: palette.kind.startsWith("hydration")
    readonly property real targetFill: NotificationStyle.hydrationFill(notification)
    property real fill: targetFill
    readonly property bool animating: visible && animate

    function animateFill(): void {
        fillAnimation.stop();
        if (!hydration || !animating) {
            fill = targetFill;
            return;
        }
        fill = 0;
        fillAnimation.restart();
    }

    onPaletteChanged: glass.requestPaint()
    onTargetFillChanged: animateFill()
    onAnimatingChanged: animateFill()
    Component.onCompleted: animateFill()

    NumberAnimation {
        id: fillAnimation
        target: icon
        property: "fill"
        to: icon.targetFill
        duration: 560
        easing.type: Easing.OutCubic
    }

    Canvas {
        id: glass
        objectName: "questline-notification-glass"
        anchors.fill: parent
        visible: icon.hydration
        onVisibleChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.scale(width / 60, height / 60);
            ctx.beginPath();
            ctx.moveTo(13, 10);
            ctx.lineTo(47, 10);
            ctx.lineTo(42, 51);
            ctx.quadraticCurveTo(41, 54, 38, 54);
            ctx.lineTo(22, 54);
            ctx.quadraticCurveTo(19, 54, 18, 51);
            ctx.closePath();
            ctx.fillStyle = icon.palette.alternate;
            ctx.fill();
            if (icon.fill > 0) {
                ctx.save();
                ctx.clip();
                const surface = 53 - 40 * icon.fill;
                ctx.fillStyle = icon.palette.accent;
                ctx.fillRect(12, surface, 36, 55 - surface);
                ctx.fillStyle = icon.palette.foreground;
                ctx.fillRect(12, surface, 36, 2);
                ctx.restore();
            }
            ctx.lineWidth = 2.4;
            ctx.strokeStyle = icon.palette.foreground;
            ctx.stroke();
        }
        Connections {
            target: icon
            function onFillChanged() { glass.requestPaint(); }
        }
    }

    Image {
        id: swarm
        objectName: "questline-notification-swarm"
        anchors.centerIn: parent
        width: parent.width * 0.90
        height: parent.height * 0.90
        visible: !icon.hydration
        source: visible ? icon.notification.iconSource || "" : ""
        fillMode: Image.PreserveAspectFit
        smooth: false
        layer.enabled: visible
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: icon.palette.accent
        }
        SequentialAnimation on rotation {
            running: icon.animating && swarm.visible && swarm.status === Image.Ready
            loops: 3
            NumberAnimation { from: 0; to: -8; duration: 130; easing.type: Easing.InOutSine }
            NumberAnimation { to: 8; duration: 250; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 130; easing.type: Easing.InOutSine }
            onStopped: swarm.rotation = 0
        }
    }

    Text {
        anchors.centerIn: parent
        visible: swarm.visible && swarm.status !== Image.Ready
        text: "!"
        color: icon.palette.foreground
        font { bold: true; pixelSize: Math.round(icon.height / 2) }
    }
}
