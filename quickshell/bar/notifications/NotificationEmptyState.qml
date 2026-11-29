import "../../services"
import QtQuick

// Part of the notification center (bar/notifications/NotificationList): what the list shows without
// notifications.
// Empty: the bell swings softly / in do-not-disturb mode small z's rise.
// The change between both is soft (dndK 0..1): the bell tips away and fades out,
// the crossed-out one springs in, the z's and the text crossfade. When turning off
// the bell rings once briefly ("reachable again")
Item {
    id: emptyState

    // The panel (core)
    required property var host
    property real dndK: NotificationState.dnd ? 1 : 0

    width: parent.width
    height: 100
    visible: NotificationState.count === 0

    Connections {
        function onDndChanged() {
            if (!NotificationState.dnd && emptyState.host.shown && emptyState.visible)
                ringAnim.restart();

        }

        target: NotificationState
    }

    Item {
        id: emptyIcon

        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        width: 40
        height: 40

        // Normal bell: swings at rest, tips away when DND is turned on
        Item {
            anchors.fill: parent
            opacity: Math.max(0, 1 - 1.6 * emptyState.dndK)
            visible: opacity > 0.01
            scale: 1 - 0.3 * emptyState.dndK
            rotation: -28 * emptyState.dndK

            Text {
                id: bell

                anchors.centerIn: parent
                transformOrigin: Item.Top
                text: "󰂜"
                color: WalColors.withAlpha(WalColors.color7, 0.3)
                font.family: Theme.font
                font.pixelSize: 30

                SequentialAnimation on rotation {
                    running: emptyState.host.shown && emptyState.visible && !NotificationState.dnd && !ringAnim.running
                    loops: Animation.Infinite

                    NumberAnimation {
                        from: 0
                        to: 9
                        duration: 900
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        from: 9
                        to: -9
                        duration: 1800
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        from: -9
                        to: 0
                        duration: 900
                        easing.type: Easing.InOutSine
                    }

                }

            }

        }

        // Crossed-out bell: springs in
        Text {
            anchors.centerIn: parent
            text: "󰂛"
            color: WalColors.withAlpha(WalColors.color7, 0.3)
            font.family: Theme.font
            font.pixelSize: 30
            opacity: Math.max(0, (emptyState.dndK - 0.25) / 0.75)
            visible: opacity > 0.01
            scale: 0.6 + 0.4 * emptyState.dndK
            rotation: 18 * (1 - emptyState.dndK)
        }

        Repeater {
            model: 3

            delegate: Text {
                id: zz

                required property int index
                property real t: 0

                x: 30 + index * 7
                y: 6 - t * 22
                opacity: Math.sin(t * Math.PI) * 0.6 * emptyState.dndK
                visible: emptyState.dndK > 0.01
                text: "z"
                color: WalColors.color4
                font.family: Theme.font
                font.pixelSize: 9 + index * 2
                font.bold: true

                SequentialAnimation on t {
                    running: emptyState.host.shown && emptyState.dndK > 0.01
                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: zz.index * 450
                    }

                    NumberAnimation {
                        from: 0
                        to: 1
                        duration: 1800
                        easing.type: Easing.OutSine
                    }

                    PauseAnimation {
                        duration: (2 - zz.index) * 450
                    }

                }

            }

        }

    }

    // Status text: the old one glides down and away, then the new one comes in from the top
    // (one after another, so the two do not overlap)
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: emptyIcon.bottom
        anchors.topMargin: 8
        height: 16

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8 * emptyState.dndK
            opacity: Math.max(0, 1 - 2 * emptyState.dndK)
            text: "All caught up"
            color: WalColors.withAlpha(WalColors.color7, 0.45)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeBody
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -8 * (1 - emptyState.dndK)
            opacity: Math.max(0, 2 * emptyState.dndK - 1)
            text: "Do not disturb is on"
            color: WalColors.withAlpha(WalColors.color7, 0.45)
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeBody
        }

    }

    // Short ringing when turning off (runs instead of the calm swinging)
    SequentialAnimation {
        id: ringAnim

        PauseAnimation {
            duration: 140
        }

        NumberAnimation {
            target: bell
            property: "rotation"
            to: 22
            duration: 90
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            target: bell
            property: "rotation"
            to: -18
            duration: 140
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: bell
            property: "rotation"
            to: 12
            duration: 130
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: bell
            property: "rotation"
            to: -6
            duration: 120
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            target: bell
            property: "rotation"
            to: 0
            duration: 160
            easing.type: Easing.OutQuad
        }

    }

    Behavior on dndK {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }

    }

}
