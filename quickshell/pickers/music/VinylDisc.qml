import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// A vinyl record: dark disc, grooves, a light reflection that spins with it,
// the cover as the label (or a number) and a spindle hole.
Item {
    id: vd

    property real size: 80
    property string cover: ""
    // Shows this text (e.g. a queue position) instead of the cover on the label
    property string labelText: ""
    property color labelColor: WalColors.color2
    property bool spin: false
    property int spinDuration: 7000
    // Start angle of the reflection, so records do not all look identical
    property real sheenPhase: 0
    // 0..1: darkens the record (depth in the pile)
    property real dim: 0
    property bool shadow: false
    readonly property real labelSize: labelText !== "" ? size * 0.64 : size * 0.54

    width: size
    height: size

    SoftShadow {
        visible: vd.shadow
        radius: vd.size / 2
        blur: 8
        opacityScale: 2
    }

    // Vinyl body
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: WalColors.color0
        border.width: 1
        border.color: WalColors.withAlpha(WalColors.color7, 0.25)
    }

    // Grooves
    Repeater {
        model: 3

        delegate: Rectangle {
            required property int index

            anchors.centerIn: parent
            width: vd.size * (0.93 - index * 0.11)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: WalColors.withAlpha(WalColors.color7, 0.07)
        }

    }

    // Rotating part: reflection + cover label
    Item {
        anchors.fill: parent
        rotation: vd.sheenPhase

        Item {
            id: spinner

            anchors.fill: parent

            // Two opposite light bands, like light on real vinyl
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: Qt.rgba(1, 1, 1, 0.13)
                    strokeWidth: vd.size * 0.2
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap

                    PathAngleArc {
                        centerX: vd.size / 2
                        centerY: vd.size / 2
                        radiusX: vd.size * 0.355
                        radiusY: vd.size * 0.355
                        startAngle: 205
                        sweepAngle: 32
                    }

                }

                ShapePath {
                    strokeColor: Qt.rgba(1, 1, 1, 0.13)
                    strokeWidth: vd.size * 0.2
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap

                    PathAngleArc {
                        centerX: vd.size / 2
                        centerY: vd.size / 2
                        radiusX: vd.size * 0.355
                        radiusY: vd.size * 0.355
                        startAngle: 25
                        sweepAngle: 32
                    }

                }

            }

            CoverThumb {
                anchors.centerIn: parent
                width: vd.labelSize
                height: width
                source: vd.cover
                visible: vd.labelText === ""
            }

            // NumberAnimation instead of RotationAnimator: animators run in the render thread and, together
            // with the normal animations, messed up the frame timing (laptop: ~20 % dropped frames)
            NumberAnimation on rotation {
                running: vd.spin
                from: 0
                to: 360
                duration: vd.spinDuration
                loops: Animation.Infinite
            }

        }

    }

    // Number label (static, so the digit does not spin)
    Rectangle {
        visible: vd.labelText !== ""
        anchors.centerIn: parent
        width: vd.labelSize
        height: width
        radius: width / 2
        color: vd.labelColor

        Behavior on color {
            ColorAnimation {
                duration: 120
            }

        }

    }

    Text {
        visible: vd.labelText !== ""
        anchors.centerIn: parent
        text: vd.labelText
        font.family: Theme.font
        font.pixelSize: Math.round(vd.size * 0.3)
        font.bold: true
        color: WalColors.color0
    }

    // Label rim
    Rectangle {
        anchors.centerIn: parent
        width: vd.labelSize + 2
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: WalColors.withAlpha(WalColors.color7, 0.3)
    }

    // Spindle hole
    Rectangle {
        visible: vd.labelText === ""
        anchors.centerIn: parent
        width: Math.max(4, vd.size * 0.09)
        height: width
        radius: width / 2
        color: WalColors.color0
        border.width: 1
        border.color: WalColors.withAlpha(WalColors.color7, 0.35)
    }

    // Depth dimming
    Rectangle {
        visible: vd.dim > 0.01
        anchors.fill: parent
        radius: width / 2
        color: WalColors.withAlpha(WalColors.color0, vd.dim)
    }

}
