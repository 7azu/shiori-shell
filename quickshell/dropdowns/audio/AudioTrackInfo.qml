import "../../services"
import QtQuick

// Part of the audio dropdown (core: AudioContent.qml, reached as `audio`):
// title (marquee if too long) + artist · album
Column {
    required property var audio

    width: audio.innerW
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 3
    opacity: audio.stagger(0) * audio.slideFade
    transform: Translate {
        x: audio.slideX
        y: (1 - audio.stagger(0)) * 8
    }

    Item {
        id: marquee

        readonly property real overflow: Math.max(0, titleText.implicitWidth - width)

        width: parent.width
        // Fixed height from the UI font: titles with characters from a fallback font (Japanese,
        // Korean, emoji) are taller and otherwise shifted everything below and the dropdown
        height: Math.ceil(titleMetrics.height) + 2
        clip: true

        FontMetrics {
            id: titleMetrics

            font: titleText.font
        }

        Text {
            id: titleText

            x: marquee.overflow > 0 ? 0 : (marquee.width - implicitWidth) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: AudioState.hasPlayer ? (AudioState.title || "Unknown title") : "Nothing playing"
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeTitle
            font.bold: true
        }

        // Scroll back and forth, with pauses at the ends
        SequentialAnimation {
            running: marquee.overflow > 0 && audio.isCurrent
            loops: Animation.Infinite

            PropertyAction {
                target: titleText
                property: "x"
                value: 0
            }

            PauseAnimation {
                duration: 1600
            }

            NumberAnimation {
                target: titleText
                property: "x"
                to: -marquee.overflow
                duration: Math.max(1200, marquee.overflow * 35)
                easing.type: Easing.InOutSine
            }

            PauseAnimation {
                duration: 1400
            }

            NumberAnimation {
                target: titleText
                property: "x"
                to: 0
                duration: Math.max(1200, marquee.overflow * 35)
                easing.type: Easing.InOutSine
            }

        }

    }

    // The row stays even without an artist (same height for every title)
    Text {
        id: artistText

        width: parent.width
        height: Math.ceil(artistMetrics.height)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.StyledText
        text: {
            const a = AudioState.artist;
            const al = audio.player ? (audio.player.trackAlbum || "") : "";
            const esc = (s) => {
                return s.replace(/&/g, "&amp;").replace(/</g, "&lt;");
            };
            if (a && al)
                return esc(a) + "<font color='" + Theme.textFaint + "'>  ·  " + esc(al) + "</font>";

            return esc(a || al);
        }
        color: Theme.accent
        elide: Text.ElideRight
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeBody

        FontMetrics {
            id: artistMetrics

            font: artistText.font
        }

    }

}
