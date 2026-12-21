import QtQuick
import QtQuick.Shapes

Shape {
    id: frame

    required property int thickness
    required property int curveRadius
    required property int leftInset
    required property int rightInset
    required property int topInset
    required property int bottomInset
    required property color surfaceColor

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: frame.surfaceColor
        fillRule: ShapePath.OddEvenFill

        PathSvg {
            path: {
                const left = frame.leftInset;
                const right = frame.width - frame.rightInset;
                const top = frame.topInset;
                const bottom = frame.height - frame.bottomInset;
                const t = frame.thickness;
                const r = Math.max(0, Math.min(frame.curveRadius, (right - left) / 2, (bottom - top) / 2));
                if (right <= left || bottom <= top)
                    return "";
                return `M ${left - t} ${top - t} H ${right + t} V ${bottom + t} H ${left - t} Z
                        M ${left + r} ${top} H ${right - r}
                        A ${r} ${r} 0 0 1 ${right} ${top + r}
                        V ${bottom - r} A ${r} ${r} 0 0 1 ${right - r} ${bottom}
                        H ${left + r} A ${r} ${r} 0 0 1 ${left} ${bottom - r}
                        V ${top + r} A ${r} ${r} 0 0 1 ${left + r} ${top} Z`;
            }
        }
    }
}
