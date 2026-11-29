import "../../services"
import QtQuick
import QtQuick.Shapes

// Part of the volume slider popup (VolumeSliderPopup.qml in this folder):
// the panel background (Shape with the bulges at the bottom left/right, redrawn on a
// wallpaper color change).
// State and logic stay in the core, reached via win.
Shape {
    id: bgShape

    required property var win

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        id: shapePath

        fillColor: WalColors.withAlpha(WalColors.color0, 0.97)
        strokeColor: "transparent"
        strokeWidth: 0
        startX: 0
        startY: bgShape.height

        PathArc {
            x: win.cornerR
            y: bgShape.height - win.cornerR
            radiusX: win.cornerR
            radiusY: win.cornerR
            direction: PathArc.Counterclockwise
        }

        PathLine {
            x: win.cornerR
            y: win.cornerR
        }

        PathArc {
            x: 2 * win.cornerR
            y: 0
            radiusX: win.cornerR
            radiusY: win.cornerR
            direction: PathArc.Clockwise
        }

        PathLine {
            x: bgShape.width - 2 * win.cornerR
            y: 0
        }

        PathArc {
            x: bgShape.width - win.cornerR
            y: win.cornerR
            radiusX: win.cornerR
            radiusY: win.cornerR
            direction: PathArc.Clockwise
        }

        PathLine {
            x: bgShape.width - win.cornerR
            y: bgShape.height - win.cornerR
        }

        PathArc {
            x: bgShape.width
            y: bgShape.height
            radiusX: win.cornerR
            radiusY: win.cornerR
            direction: PathArc.Counterclockwise
        }

        PathLine {
            x: 0
            y: bgShape.height
        }

    }

    Connections {
        function onColorsUpdated() {
            // Without an intermediate step "transparent": it was visible for one frame (flicker)
            redrawTimer.start();
        }

        target: WalColors
    }

    Timer {
        id: redrawTimer

        interval: 10
        onTriggered: shapePath.fillColor = Qt.binding(() => {
            return WalColors.withAlpha(WalColors.color0, 0.97);
        })
    }

}
