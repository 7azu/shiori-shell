import "../../common"
import "../../services"
import QtMultimedia
import QtQuick
import QtQuick.Effects

// Part of the video editor (VideoEditor.qml in this folder): the video surface (zoom/pan, rotation, colour preview, slide between videos, click = play/pause).
// State and logic stay in the core, reached via editor.
Item {
    id: viewport

    required property var editor
    property alias zoomerItem: zoomer
    property alias slideItem: slide
    property alias frameBoxItem: frameBox
    property alias videoViewItem: videoView

    x: editor.browsing ? editor.stripRef.x + editor.stripRef.width + 14 + editor.arrowGutter : 20
    y: 20
    width: parent.width - x - 20 - (editor.browsing ? editor.arrowGutter : 0) - (editor.side.width + 20) * editor.editK
    height: parent.height - 40 - editor.controls.height - editor.timeline.height - 16
    // Only during the slide or when zoomed: the images should end at the edge of the surface
    clip: slide.active || zoomer.zoomed

    // Zoom/pan of the view (see common/PanZoom). Content = the video frame (frameBox)
    PanZoom {
        id: zoomer

        viewW: viewport.width
        viewH: viewport.height
        contentW: frameBox.width
        contentH: frameBox.height
    }

    // Mouse wheel: zoom to the pointer
    WheelHandler {
        id: zoomWheel

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            const p = zoomWheel.point.position;
            zoomer.zoomAt(p.x, p.y, Math.pow(1.0015, event.angleDelta.y));
        }
    }

    // Own shell, because the snapshot does not take along the rotation of the source itself
    Item {
        id: videoBox

        anchors.fill: parent
        opacity: slide.contentOpacity

        // Lies exactly around the rotated image: captureFrame should not take a margin along
        Item {
            id: frameBox

            anchors.centerIn: parent
            width: editor.rotatedW * editor.fit
            height: editor.rotatedH * editor.fit

            VideoOutput {
                id: videoView

                readonly property bool adjusted: editor.st.brightness !== 0 || editor.st.contrast !== 0 || editor.st.saturation !== 0

                anchors.centerIn: parent
                // Rounded middle: rotated, the snapshot would otherwise miss a strip at the edge
                anchors.alignWhenCentered: false
                // At 90/270 degrees width and height of the unrotated surface are swapped.
                // Rounded up and stretched: the surface otherwise rounds down and leaves an empty
                // pixel column in the rotated snapshot
                width: Math.ceil(editor.st.videoW * editor.fit)
                height: Math.ceil(editor.st.videoH * editor.fit)
                fillMode: VideoOutput.Stretch
                rotation: editor.st.rotation
                layer.enabled: adjusted
                // Otherwise a snapshot with a color slider would only have the size of the preview
                layer.textureSize: Qt.size(editor.st.videoW, editor.st.videoH)
                layer.effect: MultiEffect {
                    brightness: editor.st.brightness
                    contrast: editor.st.contrast
                    saturation: editor.st.saturation
                }
            }

        }

        // Zoom sits here instead of on frameBox: frameBox is captured for "Save Frame"
        // and should stay unzoomed. Math as in PanZoom, only offset by frameBox.x/y
        // (videoBox fills the viewport, frameBox lies centered in it).
        transform: [
            Scale {
                origin.x: frameBox.x + zoomer.anchorX
                origin.y: frameBox.y + zoomer.anchorY
                xScale: zoomer.zoom
                yScale: zoomer.zoom
            },
            Translate {
                x: zoomer.screenX - frameBox.x - zoomer.anchorX + slide.contentOffset
                y: zoomer.screenY - frameBox.y - zoomer.anchorY
            }
        ]

    }

    MediaSlide {
        id: slide

        anchors.fill: parent
        source: videoBox
    }

    // Click = play/pause. When zoomed, dragging (any button) pans the image; a drag then does not
    // count as a click, otherwise every pan would pause the video
    MouseArea {
        property point pressPos
        property point last
        property bool panned: false

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: panned ? Qt.ClosedHandCursor : (zoomer.zoomed ? Qt.OpenHandCursor : Qt.PointingHandCursor)
        onPressed: (mouse) => {
            editor.keyScopeRef.forceActiveFocus();
            pressPos = Qt.point(mouse.x, mouse.y);
            last = pressPos;
            panned = false;
        }
        onPositionChanged: (mouse) => {
            if (!pressed || !zoomer.zoomed)
                return ;

            if (!panned && Math.hypot(mouse.x - pressPos.x, mouse.y - pressPos.y) < 4)
                return ;

            panned = true;
            zoomer.panBy(mouse.x - last.x, mouse.y - last.y);
            last = Qt.point(mouse.x, mouse.y);
        }
        onReleased: Qt.callLater(() => {
            panned = false;
        })
        onClicked: (mouse) => {
            if (!panned && mouse.button === Qt.LeftButton)
                editor.togglePlay();

        }
    }

    // Zoom level (video pixels per screen pixel), only while zoomed
    ZoomBadge {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        shown: zoomer.zoomed
        percent: editor.fit * zoomer.zoom * 100
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 80
        visible: editor.st.error !== "" && (editor.st.duration === 0 || !editor.editing)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: editor.st.error
        color: Theme.bad
        font.family: Theme.font
        font.pixelSize: Theme.sizeBody
    }

}
