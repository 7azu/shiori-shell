import "../../services"
import QtQuick

// Part of the notification center (bar/notifications/NotificationPanel): title with the count,
// "Clear all" and the do-not-disturb switch.
Item {
    id: titleRow

    // The panel (core)
    required property var host

    width: parent.width
    height: 26

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Notifications"
            color: WalColors.withAlpha(WalColors.color7, 0.85)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeBody
            font.bold: true
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: NotificationState.count > 0
            width: countText.implicitWidth + 10
            height: 16
            radius: height / 2
            color: WalColors.withAlpha(WalColors.color4, 0.18)

            Text {
                id: countText

                anchors.centerIn: parent
                text: NotificationState.count
                color: WalColors.color4
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeMicro
                font.features: Theme.tabular
                font.bold: true
            }

        }

    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: NotificationState.count > 0
            text: "Clear all"
            color: clearMouse.containsMouse ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.45)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeSmall

            MouseArea {
                id: clearMouse

                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: titleRow.host.clearAll()
            }

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.durations.fast
                }

            }

        }

        DndSwitch {
            anchors.verticalCenter: parent.verticalCenter
        }

    }

}
