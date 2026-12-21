import QtQuick
import QtTest
import "../../configs/spectrum-shell" as Shell

Rectangle {
    id: scene
    width: 303
    height: 201
    color: "#39280a"
    property string barPosition: ""
    property color frameColor: "#232324"

    Shell.ShellFrameSurface {
        id: frame
        anchors.fill: parent
        thickness: 8
        curveRadius: 18
        leftInset: scene.barPosition === "left" ? 52 : thickness
        rightInset: scene.barPosition === "right" ? 52 : thickness
        topInset: scene.barPosition === "top" ? 34 : thickness
        bottomInset: scene.barPosition === "bottom" ? 34 : thickness
        surfaceColor: scene.frameColor
    }

    TestCase {
        name: "ShellFrameSurface"
        when: windowShown

        function test_every_frame_strip_is_continuous_data() {
            return ["left", "right", "top", "bottom", "hidden"].map(position => ({tag: position, position: position}));
        }

        function test_every_frame_strip_is_continuous(data) {
            scene.barPosition = data.position;
            verify(waitForRendering(frame));
            const image = grabImage(scene);
            const left = frame.leftInset;
            const right = image.width - frame.rightInset;
            const top = frame.topInset;
            const bottom = image.height - frame.bottomInset;
            for (let y = top - frame.thickness; y < bottom + frame.thickness; y++) {
                for (let x = left - frame.thickness; x < right + frame.thickness; x++) {
                    if (x < left || x >= right || y < top || y >= bottom)
                        compare(image.pixel(x, y), scene.frameColor, "Frame seam at " + x + ", " + y);
                }
            }
            compare(image.pixel(Math.floor(image.width / 2), Math.floor(image.height / 2)), scene.color);
        }
    }
}
