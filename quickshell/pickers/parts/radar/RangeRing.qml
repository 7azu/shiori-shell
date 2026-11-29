import "../../../services"
import QtQuick
import QtQuick.Shapes

// Part of the radar picker (pickers/parts/RadarPicker.qml): distance ring of the radar (size = share of the radar ellipse, k = build progress).
// Used by RadarField.
// State and logic stay in the core, reached via picker.
ShapePath {
    id: ring

    required property var picker

    property real size: 1
    property real k: 1
    property bool strong: false
    readonly property real f: size * k

    strokeColor: WalColors.withAlpha(WalColors.color7, (strong ? 0.16 : 0.09) * k)
    strokeWidth: 1
    strokeStyle: ShapePath.DashLine
    dashPattern: strong ? [1, 5] : [1, 7]
    capStyle: ShapePath.RoundCap
    fillColor: "transparent"
    startX: picker.cx + picker.radarGrid.rx * f
    startY: picker.cy

    PathAngleArc {
        centerX: picker.cx
        centerY: picker.cy
        radiusX: picker.radarGrid.rx * ring.f
        radiusY: picker.radarGrid.ry * ring.f
        startAngle: 0
        sweepAngle: 360
    }

}
