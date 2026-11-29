import "../../common"
import "../../services"
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets

// Part of the notification center (bar/notifications/NotificationPanel): profile picture, user and
// host name, and the duration of the session on the right.
Item {
    id: profile

    // The panel (core)
    required property var host

    width: parent.width
    height: 60

    Item {
        id: avatar

        width: 60
        height: 60

        // Quiet ring + circling arc
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 1.5
            border.color: WalColors.withAlpha(WalColors.color7, 0.08)
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: WalColors.color4
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: 30
                    centerY: 30
                    radiusX: 29
                    radiusY: 29
                    startAngle: 0
                    sweepAngle: 80
                }

            }

            NumberAnimation on rotation {
                from: 0
                to: 360
                duration: 7000
                loops: Animation.Infinite
                running: profile.host.shown
            }

        }

        ClippingRectangle {
            anchors.centerIn: parent
            width: 50
            height: 50
            radius: height / 2
            color: WalColors.withAlpha(WalColors.color4, 0.18)

            Image {
                id: faceImg

                anchors.fill: parent
                source: NotificationState.avatar
                sourceSize.width: 100
                sourceSize.height: 100
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            // No ~/.face (or not loaded yet): silhouette in the pywal colors
            DefaultAvatar {
                anchors.fill: parent
                visible: faceImg.status !== Image.Ready
            }

            // Hover: darkened with a pen -> a click chooses a new profile picture (yazi)
            Rectangle {
                anchors.fill: parent
                color: WalColors.withAlpha(WalColors.color0, 0.55)
                opacity: faceMouse.containsMouse ? 1 : 0

                Text {
                    anchors.centerIn: parent
                    text: "󰏫"
                    color: WalColors.color7
                    font.family: Theme.font
                    font.pixelSize: 20
                    scale: faceMouse.pressed ? 0.85 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: 120
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.anim.durations.fast
                    }

                }

            }

            MouseArea {
                id: faceMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationState.changeAvatar(profile.host.screenName, profile.host.bottomY + 20)
            }

        }

        // Online dot with a pulse
        Item {
            x: 44
            y: 44
            width: 12
            height: 12

            Rectangle {
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: height / 2
                color: WalColors.color2

                SequentialAnimation on scale {
                    running: profile.host.shown
                    loops: Animation.Infinite

                    NumberAnimation {
                        from: 1
                        to: 2.4
                        duration: 1600
                        easing.type: Easing.OutCubic
                    }

                    PauseAnimation {
                        duration: 400
                    }

                }

                SequentialAnimation on opacity {
                    running: profile.host.shown
                    loops: Animation.Infinite

                    NumberAnimation {
                        from: 0.5
                        to: 0
                        duration: 1600
                        easing.type: Easing.OutCubic
                    }

                    PauseAnimation {
                        duration: 400
                    }

                }

            }

            Rectangle {
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: height / 2
                color: WalColors.color2
                border.width: 2
                border.color: WalColors.color0
            }

        }

    }

    Column {
        anchors.left: avatar.right
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: NotificationState.user
            color: WalColors.color7
            font.family: Theme.fontUi
            font.pixelSize: 18
            font.bold: true
        }

        Text {
            text: "@" + NotificationState.host
            color: WalColors.withAlpha(WalColors.color7, 0.45)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeSmall
        }

    }

    // Session duration big on the right
    Column {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            anchors.right: parent.right
            text: NotificationState.sessionStartMs > 0 ? NotificationState.duration(NotificationState.nowMs - NotificationState.sessionStartMs) : "–"
            color: WalColors.color4
            font.family: Theme.fontUi
            font.pixelSize: 20
            font.features: Theme.tabular
            font.bold: true
        }

        Text {
            anchors.right: parent.right
            text: "SESSION"
            color: WalColors.withAlpha(WalColors.color7, 0.4)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeMicro
            font.bold: true
            font.letterSpacing: 1.5
        }

    }

}
