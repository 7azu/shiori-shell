import "../../common"
import "../../services"
import QtMultimedia
import QtQuick

// Part of the video editor (VideoEditor.qml in this folder): playback row below the video (volume, transport, time, big-view toggle).
// State and logic stay in the core, reached via editor.
Item {
    id: controls

    required property var editor

    x: editor.viewport.x
    y: editor.viewport.y + editor.viewport.height + 8
    width: editor.viewport.width
    height: Theme.px(46)

    // The slider expands on hover. The item covers symbol and slider, so it
    // does not collapse on the way from the symbol to the slider
    Item {
        id: volumeBox

        property bool expanded: (volumeHover.hovered || volumeDrag.pressed) && editor.audioUsable

        anchors.verticalCenter: parent.verticalCenter
        width: volumeIcon.width + (expanded ? Theme.px(118) : 0)
        height: volumeIcon.height
        clip: true

        HoverHandler {
            id: volumeHover
        }

        // Mouse wheel over the symbol or slider, in 5 % steps
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                if (editor.audioUsable)
                    editor.setVolume(editor.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05));

            }
        }

        GlassButton {
            id: volumeIcon

            glyph: {
                if (editor.muted || editor.st.removeAudio || editor.volume === 0)
                    return "";

                return editor.volume < 0.5 ? "" : "";
            }
            dimmed: !editor.audioUsable
            onClicked: editor.muted = !editor.muted
        }

        Item {
            x: volumeIcon.width + Theme.px(12)
            width: Theme.px(96)
            height: parent.height
            opacity: volumeBox.expanded ? 1 : 0

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: Theme.px(4)
                radius: height / 2
                color: Theme.tint(Theme.text, 0.14)

                Rectangle {
                    width: parent.width * editor.shownVolume
                    height: parent.height
                    radius: height / 2
                    color: Theme.text
                }

                Rectangle {
                    x: parent.width * editor.shownVolume - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.px(14)
                    height: width
                    radius: width / 2
                    color: Theme.knob
                }

            }

            MouseArea {
                id: volumeDrag

                function apply(mx) {
                    editor.setVolume(mx / width);
                }

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => {
                    editor.keyScopeRef.forceActiveFocus();
                    apply(mouse.x);
                }
                onPositionChanged: (mouse) => {
                    if (pressed)
                        apply(mouse.x);

                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.anim.durations.fast
                }

            }

        }

        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.durations.fast
                easing.type: Easing.OutCubic
            }

        }

    }

    Row {
        id: transport

        anchors.centerIn: parent
        spacing: Theme.px(14)

        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: ""
            onClicked: editor.seekBy(-5)
        }

        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            size: Theme.px(44)
            prominent: true
            glyph: editor.playerRef.playbackState === MediaPlayer.PlayingState ? "" : ""
            onClicked: editor.togglePlay()
        }

        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: ""
            onClicked: editor.seekBy(5)
        }

    }

    Row {
        id: rightControls

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(12)

        // Digits of equal width: otherwise the running time wobbles on every tenth
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.px(6)

            Text {
                text: editor.formatTime(editor.positionSec)
                color: Theme.text
                font.family: Theme.fontUi
                font.features: Theme.tabular
                font.pixelSize: Theme.sizeBody
                font.weight: Font.DemiBold
            }

            Text {
                text: "/  " + editor.formatTime(editor.st.duration)
                color: Theme.textDim
                font.family: Theme.fontUi
                font.features: Theme.tabular
                font.pixelSize: Theme.sizeBody
            }

        }

        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: editor.enlarged ? "" : ""
            active: editor.enlarged
            dimmed: editor.st.exporting
            onClicked: editor.toggleEnlarged()
        }

    }

    // As in the image tool: in the big view the sidebar is missing, shortcuts ask
    // anyway
    Text {
        anchors.right: rightControls.left
        anchors.rightMargin: Theme.px(12)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, (parent.width - transport.width) / 2 - rightControls.width - Theme.px(24))
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        visible: editor.enlarged
        text: editor.confirmDelete ? "Press Del again to move to trash" : ""
        color: Theme.warn
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeSmall
    }

}
