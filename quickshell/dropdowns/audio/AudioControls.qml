import "../../services"
import QtQuick
import Quickshell.Services.Mpris

// Part of the audio dropdown (core: AudioContent.qml, reached as `audio`):
// controls: shuffle · back · play · next · repeat
Row {
    required property var audio

    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 10
    opacity: audio.stagger(3)
    transform: Translate {
        y: (1 - audio.stagger(3)) * 8
    }

    CtrlButton {
        anchors.verticalCenter: parent.verticalCenter
        size: 30
        glyph: audio.player && audio.player.shuffle ? "󰒝" : "󰒞"
        available: audio.player !== null && audio.player.shuffleSupported
        active: audio.player !== null && audio.player.shuffle
        onClicked: audio.player.shuffle = !audio.player.shuffle
    }

    CtrlButton {
        anchors.verticalCenter: parent.verticalCenter
        size: 36
        glyphSize: 19
        glyph: "󰒮"
        available: audio.player !== null && audio.player.canGoPrevious
        onClicked: AudioState.previous()
    }

    // Play/pause: filled circle, breathes with the music
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 52
        height: 52

        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: width
            radius: width / 2
            color: Theme.accent
            opacity: 0.25
            scale: 1 + 0.28 * audio.energy

            Behavior on scale {
                NumberAnimation {
                    duration: 90
                }

            }

        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.accent
            scale: playMouse.pressed ? 0.92 : (playMouse.containsMouse ? 1.06 : 1)

            Text {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: AudioState.isPlaying ? 0 : 2
                text: AudioState.isPlaying ? "󰏤" : "󰐊"
                color: Theme.onAccent
                font.family: Theme.font
                font.pixelSize: 24
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }

            }

        }

        MouseArea {
            id: playMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: AudioState.togglePlay()
        }

    }

    CtrlButton {
        anchors.verticalCenter: parent.verticalCenter
        size: 36
        glyphSize: 19
        glyph: "󰒭"
        available: audio.player !== null && audio.player.canGoNext
        onClicked: AudioState.next()
    }

    // Repeat: off -> playlist -> track
    CtrlButton {
        readonly property int ls: audio.player ? audio.player.loopState : MprisLoopState.None

        anchors.verticalCenter: parent.verticalCenter
        size: 30
        glyph: ls === MprisLoopState.Track ? "󰑘" : (ls === MprisLoopState.Playlist ? "󰑖" : "󰑗")
        available: audio.player !== null && audio.player.loopSupported
        active: ls !== MprisLoopState.None
        onClicked: audio.player.loopState = ls === MprisLoopState.None ? MprisLoopState.Playlist : (ls === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None)
    }

}
