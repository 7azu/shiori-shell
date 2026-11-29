import "../../services"
import QtQuick

// Arrow next to the ring to switch the player (only visible if there are several)
Item {
    id: sa

    required property var audio

    property int dir: 1

    width: 26
    height: 48
    visible: AudioState.players.length > 1
    opacity: audio.stagger(1)

    Rectangle {
        anchors.fill: parent
        radius: 13
        color: Theme.accent
        opacity: saMouse.containsMouse ? 0.14 : 0
        scale: saMouse.containsMouse ? 1 : 0.75

        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutBack
            }

        }

    }

    Text {
        anchors.centerIn: parent
        // On hover move a bit in the arrow direction
        anchors.horizontalCenterOffset: saMouse.containsMouse ? sa.dir * 2 : 0
        text: sa.dir > 0 ? "󰅂" : "󰅁"
        color: saMouse.containsMouse ? Theme.accent : Theme.textDim
        font.family: Theme.font
        font.pixelSize: 20
        scale: saMouse.pressed ? 0.8 : 1

        Behavior on anchors.horizontalCenterOffset {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutBack
            }

        }

    }

    MouseArea {
        id: saMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: audio.switchPlayer(sa.dir)
    }

}
