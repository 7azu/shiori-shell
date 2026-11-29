import "../../services"
import ".."
import QtQuick

// Part of the audio dropdown (core: AudioContent.qml, reached as `audio`):
// header with the source chip and its mini equalizer
DropdownHeader {
    required property var audio

    glyph: "󰝚"
    title: "Now playing"
    settingsSection: "desktop"

    Chip {
        visible: AudioState.hasPlayer
        glyph: audio.sourceGlyph
        text: audio.sourceName

        // Three bars that dance with the music (paused = flat)
        Row {
            height: 10
            spacing: 1.5

            Repeater {
                model: 3

                delegate: Rectangle {
                    required property int index
                    readonly property real lvl: AudioState.isPlaying ? (CavaService.levels[[1, 5, 9][index] % Math.max(1, CavaService.bars)] ?? 0) : 0

                    anchors.bottom: parent.bottom
                    width: 2
                    height: 3 + 7 * lvl
                    radius: 1
                    color: Theme.accent
                }

            }

        }

    }

}
