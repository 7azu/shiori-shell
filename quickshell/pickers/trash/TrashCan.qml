import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Bin made of rectangles (no font icon): this way the lid can really open
Item {
    id: can

    property real size: 16
    property color tint: WalColors.color7
    property real lid: 0
    property real floatY: 0
    property real flapAngle: 0
    property real dip: 0
    readonly property real stroke: Math.max(1.3, size * 0.075)

    function flap() {
        flapAnim.restart();
    }

    width: size
    height: size

    Item {
        anchors.fill: parent

        Rectangle {
            x: can.size * 0.19
            y: can.size * 0.3
            width: can.size * 0.62
            height: can.size * 0.66
            radius: can.size * 0.1
            color: "transparent"
            border.width: can.stroke
            border.color: can.tint

            Repeater {
                model: can.size > 30 ? 3 : 0

                Rectangle {
                    required property int index

                    x: parent.width * (0.27 + index * 0.23) - width / 2
                    y: parent.height * 0.22
                    width: can.stroke
                    height: parent.height * 0.56
                    radius: width / 2
                    color: can.tint
                }

            }

        }

        Item {
            anchors.fill: parent

            Rectangle {
                x: can.size * 0.08
                y: can.size * 0.17
                width: can.size * 0.84
                height: can.stroke
                radius: height / 2
                color: can.tint
            }

            Rectangle {
                x: can.size * 0.36
                y: can.size * 0.04
                width: can.size * 0.28
                height: can.size * 0.14
                radius: can.size * 0.05
                color: "transparent"
                border.width: can.stroke
                border.color: can.tint
            }

            transform: Rotation {
                origin.x: can.size * 0.92
                origin.y: can.size * 0.2
                angle: Math.max(can.lid, can.flapAngle)
            }

        }

        transform: Translate {
            y: can.floatY + can.dip
        }

    }

    SequentialAnimation {
        id: flapAnim

        ParallelAnimation {
            NumberAnimation {
                target: can
                property: "flapAngle"
                to: 38
                duration: 110
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: can
                property: "dip"
                to: 1.5
                duration: 110
            }

        }

        PauseAnimation {
            duration: 110
        }

        ParallelAnimation {
            NumberAnimation {
                target: can
                property: "flapAngle"
                to: 0
                duration: 380
                easing.type: Easing.OutBounce
            }

            NumberAnimation {
                target: can
                property: "dip"
                to: 0
                duration: Appearance.anim.durations.normal
                easing.type: Easing.OutBack
            }

        }

    }

    Behavior on lid {
        Springy {
        }

    }

}
