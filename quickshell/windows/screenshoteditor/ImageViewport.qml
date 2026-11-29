import "../../common"
import "../../services"
import QtQuick
import QtQuick.Effects

// Part of the screenshot editor (ScreenshotEditor.qml in this folder):
// the image area: zoom/pan, the exported stage (photo, strokes, pen), crop layer,
// switch slide, pen preview and zoom badge.
// State and logic stay in the core, reached via editor.
Item {
    id: viewport

    required property var editor
    property alias panZoom: zoomer
    property alias mediaSlide: slide
    property alias exportStage: stage
    property alias imageHolder: holder

    // The arrows get their own margins: above the image they would disturb painting.
    // Always on the right: there also sits the button for the big view next to the image
    readonly property real leftSpace: editor.browsing ? editor.strip.width + 14 + editor.arrowGutter : editor.arrowGutter * editor.enlargeK
    readonly property real rightSpace: (editor.side.width + 20) * (1 - editor.enlargeK) + editor.arrowGutter

    x: 20 + leftSpace
    y: 20
    width: parent.width - 40 - leftSpace - rightSpace
    height: parent.height - 40
    // Only during the slide or when zoomed: otherwise the crop handles may stick out over the edge
    clip: slide.active || zoomer.zoomed

    // Zoom/pan of the view (see common/PanZoom)
    PanZoom {
        id: zoomer

        viewW: viewport.width
        viewH: viewport.height
        contentW: holder.width
        contentH: holder.height
    }

    // Every opening starts fitted, even if the new image has the same size
    Connections {
        function onIsOpenChanged() {
            zoomer.reset();
        }

        target: editor.st
    }

    // Mouse wheel: zoom to the pointer. The MouseAreas in the image take no wheel, it arrives here
    WheelHandler {
        id: zoomWheel

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            const p = zoomWheel.point.position;
            zoomer.zoomAt(p.x, p.y, Math.pow(1.0015, event.angleDelta.y));
        }
    }

    // Pan with the middle or right button (left is the pen)
    DragHandler {
        id: panDrag

        property point last

        target: null
        acceptedButtons: Qt.MiddleButton | Qt.RightButton
        enabled: zoomer.zoomed
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onActiveChanged: last = Qt.point(0, 0)
        onTranslationChanged: {
            if (!active)
                return ;

            zoomer.panBy(translation.x - last.x, translation.y - last.y);
            last = Qt.point(translation.x, translation.y);
        }
    }

    Item {
        id: holder

        anchors.centerIn: parent
        width: editor.frame.w * editor.fit
        height: editor.frame.h * editor.fit
        opacity: slide.contentOpacity
        // A stroke during the slide would otherwise land on the wrong image
        enabled: !slide.active
        // Zoom around the anchor, then move the anchor to its screen position (+ switch slide)
        transform: [
            Scale {
                origin.x: zoomer.anchorX
                origin.y: zoomer.anchorY
                xScale: zoomer.zoom
                yScale: zoomer.zoom
            },
            Translate {
                x: zoomer.screenX - holder.x - zoomer.anchorX + slide.contentOffset
                y: zoomer.screenY - holder.y - zoomer.anchorY
            }
        ]

        // Exported scene at the original size, the view only scales it
        Item {
            id: stage

            width: editor.frame.w
            height: editor.frame.h
            clip: true
            transformOrigin: Item.TopLeft
            scale: editor.fit
            // Strong scaling down needs mipmaps, otherwise text flickers in the preview
            layer.enabled: editor.fit < 0.75
            layer.mipmap: true
            layer.smooth: editor.fit * zoomer.zoom < 3

            // Original image + strokes; order of the transforms: rotate, then
            // move back into the positive range, then set to the section
            Item {
                id: content

                width: editor.st.imageW
                height: editor.st.imageH
                transform: [
                    Rotation {
                        angle: editor.st.rotation
                    },
                    Translate {
                        x: (editor.st.rotation === 90 ? editor.st.imageH : (editor.st.rotation === 180 ? editor.st.imageW : 0)) - editor.frame.x
                        y: (editor.st.rotation === 180 ? editor.st.imageH : (editor.st.rotation === 270 ? editor.st.imageW : 0)) - editor.frame.y
                    }
                ]

                Image {
                    id: photo

                    // Without sliders no effect layer: this way the pixels stay exactly the original
                    readonly property bool adjusted: editor.st.brightness !== 0 || editor.st.contrast !== 0 || editor.st.saturation !== 0

                    anchors.fill: parent
                    // Only swap when the new image is ready: otherwise it flashes empty when browsing
                    source: editor.st.shownUrl
                    autoTransform: true
                    // From 300 % on real pixels instead of washed out (for a close look)
                    smooth: editor.fit * zoomer.zoom < 3
                    layer.enabled: adjusted
                    layer.effect: MultiEffect {
                        brightness: editor.st.brightness
                        contrast: editor.st.contrast
                        saturation: editor.st.saturation
                    }
                }

                Canvas {
                    id: paint

                    // New points of the running stroke are only appended: a complete
                    // redraw pass per mouse move would be too expensive on big images
                    property var live: null
                    property int liveDrawn: 0
                    property bool fullRepaint: true

                    function drawPiece(ctx, s, i) {
                        const p = s.points;
                        if (i === 0) {
                            ctx.fillStyle = s.color;
                            ctx.beginPath();
                            ctx.arc(p[0].x, p[0].y, s.width / 2, 0, Math.PI * 2);
                            ctx.fill();
                            return ;
                        }
                        ctx.strokeStyle = s.color;
                        ctx.lineWidth = s.width;
                        ctx.lineCap = "round";
                        ctx.lineJoin = "round";
                        const midX = (p[i].x + p[i - 1].x) / 2;
                        const midY = (p[i].y + p[i - 1].y) / 2;
                        ctx.beginPath();
                        if (i === 1) {
                            ctx.moveTo(p[0].x, p[0].y);
                            ctx.lineTo(midX, midY);
                        } else {
                            ctx.moveTo((p[i - 1].x + p[i - 2].x) / 2, (p[i - 1].y + p[i - 2].y) / 2);
                            ctx.quadraticCurveTo(p[i - 1].x, p[i - 1].y, midX, midY);
                        }
                        ctx.stroke();
                    }

                    // Last half piece up to the end point (the curves end on the midpoints)
                    function drawTail(ctx, s) {
                        const p = s.points;
                        const n = p.length;
                        if (n < 2)
                            return ;

                        ctx.strokeStyle = s.color;
                        ctx.lineWidth = s.width;
                        ctx.lineCap = "round";
                        ctx.beginPath();
                        ctx.moveTo((p[n - 1].x + p[n - 2].x) / 2, (p[n - 1].y + p[n - 2].y) / 2);
                        ctx.lineTo(p[n - 1].x, p[n - 1].y);
                        ctx.stroke();
                    }

                    function repaintAll() {
                        fullRepaint = true;
                        requestPaint();
                    }

                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d");
                        if (fullRepaint) {
                            ctx.clearRect(0, 0, width, height);
                            const all = editor.st.strokes;
                            for (let k = 0; k < all.length; k++) {
                                for (let i = 0; i < all[k].points.length; i++) drawPiece(ctx, all[k], i)
                                drawTail(ctx, all[k]);
                            }
                            fullRepaint = false;
                            liveDrawn = 0;
                        }
                        if (live) {
                            for (let i = liveDrawn; i < live.points.length; i++) drawPiece(ctx, live, i)
                            liveDrawn = live.points.length;
                        }
                    }

                    Connections {
                        function onStrokesChanged() {
                            paint.repaintAll();
                        }

                        target: editor.st
                    }

                }

                // Lies in the image: so the coordinates are automatically those of the original,
                // no matter how it is rotated and scaled right now
                MouseArea {
                    id: penArea

                    readonly property point viewPos: {
                        // Dependencies, so the preview follows zooming/panning
                        zoomer.zoom;
                        zoomer.screenX;
                        zoomer.screenY;
                        return mapToItem(viewport, mouseX, mouseY);
                    }

                    anchors.fill: parent
                    enabled: editor.tool === "draw"
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.BlankCursor : Qt.ArrowCursor
                    onPressed: (mouse) => {
                        editor.keyScopeItem.forceActiveFocus();
                        paint.live = {
                            "color": editor.penColor.toString(),
                            "width": editor.penSize / (editor.fit * zoomer.zoom),
                            "points": [{ "x": mouse.x, "y": mouse.y }]
                        };
                        paint.liveDrawn = 0;
                        paint.requestPaint();
                    }
                    onPositionChanged: (mouse) => {
                        if (!paint.live)
                            return ;

                        paint.live.points.push({ "x": mouse.x, "y": mouse.y });
                        paint.requestPaint();
                    }
                    onReleased: {
                        if (!paint.live)
                            return ;

                        const s = paint.live;
                        paint.live = null;
                        editor.st.addStroke(s);
                    }
                }

            }

        }

        // ---------- Crop: darkened rest, frame, handles ----------
        Item {
            id: cropLayer

            readonly property real px: editor.draft.x * editor.fit
            readonly property real py: editor.draft.y * editor.fit
            readonly property real pw: editor.draft.w * editor.fit
            readonly property real ph: editor.draft.h * editor.fit

            anchors.fill: parent
            visible: editor.cropping

            Shade {
                width: parent.width
                height: cropLayer.py
            }

            Shade {
                y: cropLayer.py + cropLayer.ph
                width: parent.width
                height: parent.height - y
            }

            Shade {
                y: cropLayer.py
                width: cropLayer.px
                height: cropLayer.ph
            }

            Shade {
                x: cropLayer.px + cropLayer.pw
                y: cropLayer.py
                width: parent.width - x
                height: cropLayer.ph
            }

            // Dragging beside = a new frame
            MouseArea {
                property point start

                anchors.fill: parent
                cursorShape: Qt.CrossCursor
                onPressed: (mouse) => {
                    start = Qt.point(mouse.x / editor.fit, mouse.y / editor.fit);
                }
                onPositionChanged: (mouse) => {
                    const cx = Math.max(0, Math.min(mouse.x / editor.fit, editor.st.rotatedW));
                    const cy = Math.max(0, Math.min(mouse.y / editor.fit, editor.st.rotatedH));
                    editor.draft = editor.clampDraft({
                        "x": Math.min(start.x, cx),
                        "y": Math.min(start.y, cy),
                        "w": Math.abs(cx - start.x),
                        "h": Math.abs(cy - start.y)
                    });
                }
            }

            Rectangle {
                x: cropLayer.px
                y: cropLayer.py
                width: cropLayer.pw
                height: cropLayer.ph
                color: "transparent"
                border.width: 1
                border.color: "white"

                // Lines of thirds help with aligning
                Repeater {
                    model: 4

                    delegate: Rectangle {
                        required property int index
                        readonly property bool vertical: index < 2
                        readonly property real k: (index % 2 + 1) / 3

                        x: vertical ? parent.width * k : 0
                        y: vertical ? 0 : parent.height * k
                        width: vertical ? 1 : parent.width
                        height: vertical ? parent.height : 1
                        color: Qt.rgba(1, 1, 1, 0.25)
                    }

                }

                // Move the frame
                MouseArea {
                    property point grab
                    property var from

                    anchors.fill: parent
                    cursorShape: Qt.SizeAllCursor
                    onPressed: (mouse) => {
                        grab = mapToItem(cropLayer, mouse.x, mouse.y);
                        from = editor.draft;
                    }
                    onPositionChanged: (mouse) => {
                        const p = mapToItem(cropLayer, mouse.x, mouse.y);
                        editor.draft = editor.clampDraft({
                            "x": from.x + (p.x - grab.x) / editor.fit,
                            "y": from.y + (p.y - grab.y) / editor.fit,
                            "w": from.w,
                            "h": from.h
                        });
                    }
                }

                // dx/dy: which edge the handle moves (-1 left/top, 1 right/bottom, 0 none)
                Repeater {
                    model: [
                        { "dx": -1, "dy": -1, "c": Qt.SizeFDiagCursor },
                        { "dx": 0, "dy": -1, "c": Qt.SizeVerCursor },
                        { "dx": 1, "dy": -1, "c": Qt.SizeBDiagCursor },
                        { "dx": -1, "dy": 0, "c": Qt.SizeHorCursor },
                        { "dx": 1, "dy": 0, "c": Qt.SizeHorCursor },
                        { "dx": -1, "dy": 1, "c": Qt.SizeBDiagCursor },
                        { "dx": 0, "dy": 1, "c": Qt.SizeVerCursor },
                        { "dx": 1, "dy": 1, "c": Qt.SizeFDiagCursor }
                    ]

                    delegate: Item {
                        required property var modelData

                        x: (modelData.dx + 1) / 2 * parent.width - width / 2
                        y: (modelData.dy + 1) / 2 * parent.height - height / 2
                        width: 22
                        height: 22

                        Rectangle {
                            anchors.centerIn: parent
                            width: 10
                            height: 10
                            radius: height / 2
                            color: "white"
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.5)
                        }

                        MouseArea {
                            property point grab
                            property var from

                            anchors.fill: parent
                            cursorShape: parent.modelData.c
                            onPressed: (mouse) => {
                                grab = mapToItem(cropLayer, mouse.x, mouse.y);
                                from = editor.draft;
                            }
                            onPositionChanged: (mouse) => {
                                const p = mapToItem(cropLayer, mouse.x, mouse.y);
                                const mx = (p.x - grab.x) / editor.fit;
                                const my = (p.y - grab.y) / editor.fit;
                                const dx = parent.modelData.dx;
                                const dy = parent.modelData.dy;
                                let left = from.x;
                                let top = from.y;
                                let right = from.x + from.w;
                                let bottom = from.y + from.h;
                                // The handle stays in the image and cannot overtake the opposite edge
                                if (dx < 0)
                                    left = Math.max(0, Math.min(left + mx, right - 8));

                                if (dx > 0)
                                    right = Math.min(editor.st.rotatedW, Math.max(right + mx, left + 8));

                                if (dy < 0)
                                    top = Math.max(0, Math.min(top + my, bottom - 8));

                                if (dy > 0)
                                    bottom = Math.min(editor.st.rotatedH, Math.max(bottom + my, top + 8));

                                editor.draft = editor.clampDraft({
                                    "x": left,
                                    "y": top,
                                    "w": right - left,
                                    "h": bottom - top
                                });
                            }
                        }

                    }

                }

            }

        }

    }

    MediaSlide {
        id: slide

        anchors.fill: parent
        source: holder
    }

    // Pen preview: outside of stage, so it is never exported
    Rectangle {
        visible: penArea.containsMouse && editor.tool === "draw"
        x: penArea.viewPos.x - width / 2
        y: penArea.viewPos.y - height / 2
        width: Math.max(4, editor.penSize)
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: editor.penColor
    }

    // Zoom level (pixels of the original per screen pixel), only while zoomed
    ZoomBadge {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        shown: zoomer.zoomed
        percent: editor.fit * zoomer.zoom * 100
    }

}
