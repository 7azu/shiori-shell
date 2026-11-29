import "../../services"
import QtQuick

// Building block of the notification center (bar/notifications/NotificationTitleRow).
// Do not disturb: small switch, knob with a moon
Item {
    width: 42
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: NotificationState.dnd ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.12)

        Rectangle {
            y: 2
            x: NotificationState.dnd ? parent.width - width - 2 : 2
            width: 18
            height: 18
            radius: height / 2
            color: NotificationState.dnd ? WalColors.color0 : WalColors.withAlpha(WalColors.color7, 0.6)

            Text {
                anchors.centerIn: parent
                text: "󰖔"
                color: NotificationState.dnd ? WalColors.color4 : WalColors.color0
                font.family: Theme.font
                font.pixelSize: 10
                rotation: NotificationState.dnd ? 0 : -90

                Behavior on rotation {
                    NumberAnimation {
                        duration: 380
                        easing.type: Easing.OutBack
                    }

                }

            }

            Behavior on x {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }

            }

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }

            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 200
            }

        }

    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: NotificationState.setDnd(!NotificationState.dnd)
    }

}
