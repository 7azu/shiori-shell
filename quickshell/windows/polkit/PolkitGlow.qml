import "../../services"
import QtQuick
import QtQuick.Shapes

// Part of the polkit dialog (PolkitDialog.qml in this folder): the glow behind the lock.
// A soft glow of the accent around the lock; brighter on each key and on success
Shape {
    id: glow

    required property var dialog
    readonly property real cy: Theme.px(30) + Theme.px(42)

    anchors.fill: parent
    opacity: 0.55 + 0.25 * dialog.keyKick + (dialog.auth.succeeded ? 0.35 : 0)
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: "transparent"
        startX: 0
        startY: 0

        fillGradient: RadialGradient {
            centerX: glow.width / 2
            centerY: glow.cy
            centerRadius: Theme.px(120)
            focalX: centerX
            focalY: centerY

            GradientStop {
                position: 0
                color: Theme.tint(dialog.tone, 0.16)
            }

            GradientStop {
                position: 0.45
                color: Theme.tint(dialog.tone, 0.05)
            }

            GradientStop {
                position: 1
                color: "transparent"
            }

        }

        PathLine {
            x: glow.width
            y: 0
        }

        PathLine {
            x: glow.width
            y: glow.cy * 2
        }

        PathLine {
            x: 0
            y: glow.cy * 2
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: 300
        }

    }

}
