import "../../services"
import QtQuick

// Part of the notification center (bar/notifications/NotificationPanel): the day as a line from
// 0 to 24 h, the session marked on it, the dot is now.
Item {
    id: day

    // The panel (core)
    required property var host
    // Progress of the section's fade-in (Reveal.t): the line grows along with it
    required property real revealT
    readonly property real dayStart: {
        const d = new Date(NotificationState.nowMs);
        d.setHours(0, 0, 0, 0);
        return d.getTime();
    }
    readonly property real fracNow: Math.max(0, Math.min(1, (NotificationState.nowMs - dayStart) / 86400000))
    readonly property real fracStart: NotificationState.sessionStartMs > 0 ? Math.max(0, Math.min(fracNow, (NotificationState.sessionStartMs - dayStart) / 86400000)) : fracNow

    width: parent.width
    height: 26

    Rectangle {
        y: 5
        width: parent.width
        height: 3
        radius: 1.5
        color: WalColors.withAlpha(WalColors.color7, 0.08)
    }

    Rectangle {
        y: 5
        x: day.fracStart * day.width
        width: Math.max(0, (day.fracNow - day.fracStart) * day.width * day.revealT)
        height: 3
        radius: 1.5
        color: WalColors.withAlpha(WalColors.color4, 0.6)
    }

    Item {
        x: (day.fracStart + (day.fracNow - day.fracStart) * day.revealT) * day.width - 6.5
        y: 0
        width: 13
        height: 13

        Rectangle {
            anchors.centerIn: parent
            width: 13
            height: 13
            radius: height / 2
            color: WalColors.color4

            SequentialAnimation on opacity {
                running: day.host.shown
                loops: Animation.Infinite

                NumberAnimation {
                    from: 0.35
                    to: 0
                    duration: 1400
                    easing.type: Easing.OutCubic
                }

                PauseAnimation {
                    duration: 600
                }

            }

            SequentialAnimation on scale {
                running: day.host.shown
                loops: Animation.Infinite

                NumberAnimation {
                    from: 0.6
                    to: 1.6
                    duration: 1400
                    easing.type: Easing.OutCubic
                }

                PauseAnimation {
                    duration: 600
                }

            }

        }

        Rectangle {
            anchors.centerIn: parent
            width: 7
            height: 7
            radius: height / 2
            color: WalColors.color4
            border.width: 2
            border.color: WalColors.color0
        }

    }

    Text {
        anchors.bottom: parent.bottom
        text: NotificationState.sessionStartMs > 0 ? "since " + Qt.formatTime(new Date(NotificationState.sessionStartMs), "hh:mm") : ""
        color: WalColors.withAlpha(WalColors.color7, 0.4)
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeMicro
        font.features: Theme.tabular
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        text: Math.round(day.fracNow * 100) + "% of today"
        color: WalColors.withAlpha(WalColors.color7, 0.4)
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeMicro
        font.features: Theme.tabular
    }

}
