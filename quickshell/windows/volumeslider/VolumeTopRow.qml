import "../../services"
import ".."
import QtQuick

// Part of the volume slider popup (VolumeSliderPopup.qml in this folder):
// the top row (VolumeOrb, system volume slider, percent label).
// State and logic stay in the core, reached via win.
Row {
    id: topRow

    required property var win

    width: parent.width
    height: win.baseHeight - 24
    spacing: 16

    VolumeOrb {
        id: audioOrb

        anchors.verticalCenter: parent.verticalCenter
        onClicked: VolumeSliderState.toggleSystemMute()
        onRightClicked: VolumeSliderState.toggleExpanded()
    }

    Item {
        id: sliderArea

        readonly property real v: Math.max(0, Math.min(VolumeSliderState.systemVolume, 1))
        readonly property bool dragging: volMouse.pressed
        readonly property bool hot: dragging || volMouse.containsMouse

        anchors.verticalCenter: parent.verticalCenter
        width: topRow.width - audioOrb.width - percentLabel.width - 2 * topRow.spacing
        height: 34

        Rectangle {
            id: track

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 10
            radius: height / 2
            color: WalColors.withAlpha(WalColors.color7, 0.1)

            Repeater {
                model: 4

                delegate: Rectangle {
                    readonly property real pos: (index + 1) / 5

                    x: track.width * pos - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1.5
                    height: 1.5
                    radius: 1
                    color: WalColors.withAlpha(WalColors.color7, 0.3)
                }

            }

        }

        Rectangle {
            id: filled

            anchors.left: track.left
            anchors.verticalCenter: track.verticalCenter
            width: track.width * sliderArea.v
            height: track.height
            radius: track.radius

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: WalColors.withAlpha(WalColors.color4, 0.7)
                }

                GradientStop {
                    position: 1
                    color: WalColors.color4
                }

            }

        }

        Rectangle {
            anchors.verticalCenter: track.verticalCenter
            x: track.width * sliderArea.v - width / 2
            width: 26
            height: 26
            radius: width / 2
            color: WalColors.color4
            opacity: sliderArea.hot ? 0.3 : 0.1

            Behavior on opacity {
                NumberAnimation {
                    duration: 250
                }

            }

            Behavior on x {
                NumberAnimation {
                    duration: 80
                    easing.type: Easing.OutQuad
                }

            }

        }

        Rectangle {
            id: handle

            anchors.verticalCenter: parent.verticalCenter
            x: track.width * sliderArea.v - width / 2
            width: 22
            height: 22
            radius: width / 2
            color: WalColors.color7
            border.width: 2
            border.color: WalColors.withAlpha(WalColors.color0, 0.9)
            scale: sliderArea.dragging ? 1.15 : (volMouse.containsMouse ? 1.08 : 1)

            Rectangle {
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: height / 2
                color: WalColors.color4
                opacity: 0.85
            }

            Behavior on scale {
                SpringAnimation {
                    spring: 5.5
                    damping: 0.4
                    epsilon: 0.1
                }

            }

            Behavior on x {
                NumberAnimation {
                    duration: 80
                    easing.type: Easing.OutQuad
                }

            }

        }

        Text {
            anchors.centerIn: handle
            text: Math.round(sliderArea.v * 100)
            color: WalColors.color0
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeMicro
            font.features: Theme.tabular
            font.bold: true
            opacity: sliderArea.dragging ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.anim.durations.fast
                    easing.type: Easing.OutCubic
                }

            }

        }

        MouseArea {
            id: volMouse

            function updateVol(me) {
                VolumeSliderState.setSystemVolume(Math.max(0, Math.min(me.x / width, 1)));
                VolumeSliderState.restartAutoClose();
            }

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressedChanged: VolumeSliderState.draggingSystem = pressed
            onPositionChanged: (mouse) => {
                if (pressed)
                    updateVol(mouse);

            }
            onPressed: (mouse) => {
                updateVol(mouse);
            }
        }

    }

    Item {
        id: percentLabel

        anchors.verticalCenter: parent.verticalCenter
        width: 46
        height: 26

        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -4
            text: Math.round(sliderArea.v * 100)
            color: WalColors.color4
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeTitle
            font.features: Theme.tabular
            font.bold: true
        }

        Text {
            anchors.left: parent.horizontalCenter
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 4
            text: "%"
            color: WalColors.withAlpha(WalColors.color4, 0.5)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeMicro
        }

    }

}
