import "../../services"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Performance principle: the window has a FIXED size (no layer shell resize
// per frame). Only panelBody is visible/clickable (mask). All animations run
// inside the window. The stream list is a ListModel that is synced
// in place -> no newly created delegates, no icon flicker.
PanelWindow {
    id: popup

    // ==== Bridge: core ids the parts (volumeslider/*.qml) need, under new names ====
    readonly property var streamListModel: streamModel

    readonly property real panelWidth: 440
    // Room for the shadow left/right in the (fixed) window; on top windowHeight gives enough
    readonly property real shadowPad: 32
    readonly property real baseHeight: 60
    readonly property real cornerR: 18
    readonly property real sideMargin: 32
    readonly property real rowHeight: 56
    readonly property real headerHeight: 34
    readonly property real mixerPadding: 10
    readonly property real emptyHeight: 64
    readonly property int streamsMaxVisible: 5
    readonly property int streamCount: streamModel.count
    readonly property real listTarget: streamCount === 0 ? emptyHeight : Math.min(streamCount, streamsMaxVisible) * rowHeight
    readonly property real windowHeight: baseHeight + headerHeight + streamsMaxVisible * rowHeight + mixerPadding + 32
    // The window is created anew on every opening (layer surface, configure with Hyprland, scene graph,
    // measured ~15 ms). The slide only starts after the first shown frame, otherwise its start is missing.
    property bool surfaceReady: false
    property real shown: (VolumeSliderState.open && surfaceReady) ? 1 : 0
    onVisibleChanged: {
        if (!visible)
            surfaceReady = false;

    }
    property real expandT: VolumeSliderState.expanded ? 1 : 0
    property real listHeight: listTarget
    readonly property real mixerContentHeight: headerHeight + listHeight + mixerPadding
    readonly property real mixerHeight: Math.max(0, expandT * mixerContentHeight)
    readonly property real panelHeight: baseHeight + mixerHeight

    // Keeps the ListModel in sync in place with VolumeSliderState.streams.
    // Grouped: one entry per app, `skey` as a stable ID.
    function syncStreams() {
        const arr = VolumeSliderState.streams;
        // 1) Remove what is no longer there
        for (let i = streamModel.count - 1; i >= 0; i--) {
            const sk = streamModel.get(i).skey;
            let keep = false;
            for (let k = 0; k < arr.length; k++) {
                if (arr[k].key === sk) {
                    keep = true;
                    break;
                }
            }
            if (!keep)
                streamModel.remove(i);

        }
        // 2) Insert/update in order
        for (let i = 0; i < arr.length; i++) {
            const s = arr[i];
            let at = -1;
            for (let j = i; j < streamModel.count; j++) {
                if (streamModel.get(j).skey === s.key) {
                    at = j;
                    break;
                }
            }
            if (at === -1) {
                streamModel.insert(i, {
                    "skey": s.key,
                    "name": s.name,
                    "subtitle": s.subtitle,
                    "icon": String(s.icon || ""),
                    "volume": s.volume,
                    "muted": s.muted
                });
            } else {
                if (at !== i)
                    streamModel.move(at, i, 1);

                const m = streamModel.get(i);
                if (m.name !== s.name)
                    streamModel.setProperty(i, "name", s.name);

                if (m.subtitle !== s.subtitle)
                    streamModel.setProperty(i, "subtitle", s.subtitle);

                // Always as a string (see VolumeSliderState.resolveIcon)
                const icon = String(s.icon || "");
                if (m.icon !== icon)
                    streamModel.setProperty(i, "icon", icon);

                if (Math.abs(m.volume - s.volume) > 0.001)
                    streamModel.setProperty(i, "volume", s.volume);

                if (m.muted !== s.muted)
                    streamModel.setProperty(i, "muted", s.muted);

            }
        }
    }

    Component.onCompleted: syncStreams()
    WlrLayershell.namespace: "quickshell:volume-slider"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1
    visible: VolumeSliderState.open || shown > 0
    color: "transparent"
    implicitWidth: panelWidth + 2 * shadowPad
    implicitHeight: windowHeight
    anchors.bottom: true
    anchors.left: true

    margins {
        bottom: 0
        left: (screen.width - panelWidth) / 2 - popup.shadowPad
    }

    ListModel {
        id: streamModel
    }

    Connections {
        function onFrameSwapped() {
            popup.surfaceReady = true;
        }

        target: panelBody.Window.window
        enabled: popup.visible && !popup.surfaceReady
    }

    // Fallback in case no frameSwapped comes: better open late than not at all
    Timer {
        interval: 200
        running: popup.visible && !popup.surfaceReady
        onTriggered: popup.surfaceReady = true
    }

    Connections {
        function onStreamsChanged() {
            popup.syncStreams();
        }

        target: VolumeSliderState
    }

    Item {
        id: panelBody

        width: popup.panelWidth
        height: popup.panelHeight
        anchors.bottom: parent.bottom
        // Only moved, not faded: slides out of the picture at the bottom by its whole own height
        // (the window edge clips it). The Hyprland layer animation is off for this (hypr/modules/windows.lua).
        anchors.bottomMargin: -(1 - popup.shown) * (popup.panelHeight + 2)
        anchors.horizontalCenter: parent.horizontalCenter

        // ==================== Shadow ====================
        // As under the dropdown (DropdownHost): a RectangularShadow (one shader, no intermediate texture) under
        // the body of the panel, without the bulges at the bottom left/right. Extended down over the
        // screen edge, so no round shadow corners are visible there. Slides with the
        // panel and fades out with shown, otherwise a shimmer would stay at the edge when closing.
        RectangularShadow {
            x: popup.cornerR
            y: 0
            width: parent.width - 2 * popup.cornerR
            height: parent.height + popup.cornerR
            radius: popup.cornerR
            offset: Qt.vector2d(0, -2)
            blur: 19
            color: Qt.rgba(0, 0, 0, 0.5)
            opacity: popup.shown
        }

        // ==================== Panel-Shape ====================
        VolumePanelShape {
            id: bgShapePart

            win: popup
        }

        // ==================== Content ====================
        Column {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: popup.sideMargin
            anchors.rightMargin: popup.sideMargin
            anchors.bottomMargin: 12
            spacing: 0

            // ---------- Mixer (only when expanded) ----------
            VolumeMixer {
                id: mixerPart

                win: popup
            }

            // ---------- Top-Row (Orb + Slider + %) ----------
            VolumeTopRow {
                id: topRowPart

                win: popup
            }

        }

        Item {
            id: closeStrip

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: popup.cornerR
            anchors.rightMargin: popup.cornerR
            height: 6

            MouseArea {
                id: closeMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton
                onClicked: VolumeSliderState.close()
            }

        }

        HoverHandler {
            id: panelHover

            // Scene coordinates: the popup slides up when opening, the position in the panel changes
            // meanwhile even with a resting mouse
            property point restAt
            property bool resting: false

            onHoveredChanged: {
                resting = false;
                if (!hovered)
                    VolumeSliderState.hovered = false;

            }
            onPointChanged: {
                if (!hovered)
                    return ;

                const p = point.scenePosition;
                if (!resting) {
                    restAt = p;
                    resting = true;
                } else if (Math.hypot(p.x - restAt.x, p.y - restAt.y) > 3) {
                    VolumeSliderState.hovered = true;
                }
            }
        }

        Connections {
            // When closing no leave event comes anymore, so start over
            function onOpenChanged() {
                panelHover.resting = false;
            }

            target: VolumeSliderState
        }

    }

    mask: Region {
        item: panelBody
    }

    // Open and close with the same curve (like the bar, see MainBar barSlide): reacts right away, eases out softly
    Behavior on shown {
        NumberAnimation {
            duration: 360
            easing.type: Easing.OutCubic
        }

    }

    Behavior on expandT {
        NumberAnimation {
            duration: VolumeSliderState.expanded ? 460 : 320
            easing.type: VolumeSliderState.expanded ? Easing.OutBack : Easing.InOutCubic
            easing.overshoot: 0.9
        }

    }

    Behavior on listHeight {
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutCubic
        }

    }

}
