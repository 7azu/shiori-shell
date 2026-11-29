import "../../services"
import QtQuick
import Quickshell.Widgets

// Part of the video editor (VideoEditor.qml in this folder): timeline (progress bar in the player, frame strip with trim grips in the editor, hover preview).
// State and logic stay in the core, reached via editor.
Item {
    id: timeline

    required property var editor

    readonly property real pxPerSec: editor.st.duration > 0 ? width / editor.st.duration : 0
    readonly property real startX: editor.st.trimStart * pxPerSec
    readonly property real endX: editor.st.trimEnd * pxPerSec
    readonly property bool dragging: seekArea.pressed || startGrip.pressed || endGrip.pressed
    // Count from the narrow editor width, not the current one: otherwise it changes
    // in the middle of the switch and the strip visibly rebuilds
    // (that is also why the card's target width, not the one being animated)
    readonly property int cells: Math.max(1, Math.ceil(((editor.enlarged ? editor.cardRef.bigW : editor.cardRef.normalW) - editor.viewport.x - 40 - (editor.browsing ? editor.arrowGutter : 0) - editor.side.width) / 96))
    readonly property int fullHeight: 64

    x: editor.viewport.x
    y: editor.controls.y + editor.controls.height + 8
    width: editor.viewport.width
    // In the player only a narrow progress bar, in the editor the frame strip
    height: 8 + (fullHeight - 8) * editor.editK

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: Theme.track
        opacity: 1 - editor.editK

        Rectangle {
            width: Math.max(0, editor.positionSec * timeline.pxPerSec)
            height: parent.height
            radius: 4
            color: Theme.accent
        }

    }

    ClippingRectangle {
        anchors.fill: parent
        radius: 10
        color: Theme.card
        opacity: editor.editK
        visible: editor.editK > 0.01

        // Fixed image height, centered: on the switch the strip is only uncovered. If the
        // image grew along, PreserveAspectCrop would crop it anew every frame and it looks distorted
        Row {
            y: (timeline.height - timeline.fullHeight) / 2

            Repeater {
                model: timeline.cells

                delegate: Image {
                    required property int index
                    readonly property string file: editor.st.thumbs[Math.floor((index + 0.5) / timeline.cells * editor.st.thumbCount)] || ""

                    width: timeline.width / timeline.cells
                    height: timeline.fullHeight
                    source: file !== "" ? "file://" + encodeURI(file) : ""
                    sourceSize.height: 180
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

            }

        }

    }

    // Darken the trimmed-away parts
    Rectangle {
        width: timeline.startX
        height: parent.height
        radius: 10
        color: Qt.rgba(0, 0, 0, 0.65)
    }

    Rectangle {
        x: timeline.endX
        width: parent.width - x
        height: parent.height
        radius: 10
        color: Qt.rgba(0, 0, 0, 0.65)
    }

    // Frame around the part that stays
    Rectangle {
        x: timeline.startX
        width: timeline.endX - timeline.startX
        height: parent.height
        opacity: editor.editK
        visible: editor.editK > 0.01
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        radius: 4
    }

    MouseArea {
        id: seekArea

        function seek(mouse) {
            editor.seekTo(mouse.x / timeline.pxPerSec);
        }

        anchors.fill: parent
        // The narrow bar in the player should still be easy to hit
        anchors.topMargin: -8
        anchors.bottomMargin: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (mouse) => {
            editor.keyScopeRef.forceActiveFocus();
            seek(mouse);
        }
        onPositionChanged: (mouse) => {
            if (pressed)
                seek(mouse);

        }
    }

    TrimGrip {
        id: startGrip

        visible: editor.editK > 0.01
        enabled: editor.editing
        opacity: editor.editK
        gripX: timeline.startX
        onDragged: (x) => {
            editor.st.setTrimStart(x / timeline.pxPerSec);
            editor.seekTo(editor.st.trimStart);
        }
    }

    TrimGrip {
        id: endGrip

        visible: editor.editK > 0.01
        enabled: editor.editing
        opacity: editor.editK
        gripX: timeline.endX
        onDragged: (x) => {
            editor.st.setTrimEnd(x / timeline.pxPerSec);
            editor.seekTo(editor.st.trimEnd - 0.05);
        }
    }

    // Abspielposition
    Rectangle {
        x: editor.positionSec * timeline.pxPerSec - width / 2
        y: -3
        width: 2
        height: parent.height + 6
        radius: 1
        opacity: editor.editK
        color: "white"
    }

    // Preview above the timeline on hover
    Rectangle {
        id: hoverPreview

        readonly property real hoverSec: seekArea.mouseX / Math.max(0.001, timeline.pxPerSec)
        readonly property string file: editor.st.thumbs[Math.min(editor.st.thumbCount - 1, Math.floor(hoverSec / Math.max(0.001, editor.st.duration) * editor.st.thumbCount))] || ""

        x: Math.max(0, Math.min(timeline.width - width, seekArea.mouseX - width / 2))
        y: -height - 10
        width: 216
        height: 142
        radius: 10
        visible: seekArea.containsMouse && editor.st.duration > 0
        color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.08))
        border.width: 1
        border.color: Theme.stroke

        ClippingRectangle {
            x: 4
            y: 4
            width: parent.width - 8
            height: parent.height - 28
            radius: 7
            color: Theme.card

            Image {
                anchors.fill: parent
                source: hoverPreview.file !== "" ? "file://" + encodeURI(hoverPreview.file) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

        }

        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 5
            anchors.horizontalCenter: parent.horizontalCenter
            text: editor.formatTime(hoverPreview.hoverSec)
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.sizeSmall
        }

    }

}
