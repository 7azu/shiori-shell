import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the music picker (MusicPicker.qml in this folder): the song grid (cover tiles, wheel, hover selection).
// State and logic stay in the core, reached via picker.
Item {
    id: gridArea

    required property var picker
    property alias gridView: grid
    property alias scrollAnimation: scrollAnim

    readonly property real collapsedY: picker.searchBar.y + picker.searchBar.height + Theme.px(48)
    readonly property real expandedY: picker.queueReveal.y + picker.queuePanel.height + Theme.px(18)
    readonly property real viewT: 1 - picker.addT

    function heightAt(top) {
        const available = Math.max(0, picker.height - top - Theme.px(34));
        // In the final state show whole cover rows, as long as one fits.
        return available < picker.cellH ? available : Math.floor(available / picker.cellH) * picker.cellH;
    }

    objectName: "musicSongGrid"
    anchors.horizontalCenter: parent.horizontalCenter
    y: collapsedY + (expandedY - collapsedY) * picker.queueT
    width: picker.gridColumns * picker.cellW
    height: heightAt(collapsedY) * (1 - picker.queueT) + heightAt(expandedY) * picker.queueT
    opacity: viewT * picker.tabIn
    scale: 0.96 + 0.04 * viewT
    enabled: !picker.addOpen
    visible: opacity > 0.01 && height > 0

    // Loading indicator, in case the song list is still coming from the mpc scan
    Text {
        anchors.centerIn: parent
        text: "Loading songs…"
        color: WalColors.withAlpha(WalColors.color7, 0.45)
        font.family: Theme.font
        font.pixelSize: 14
        visible: !MusicPickerState.songsLoaded && grid.count === 0
    }

    GridView {
        id: grid

        property var wheelHover: null

        anchors.fill: parent
        // ScriptModel compares the old and new list and only reports real changes:
        // while typing visible tiles stay instead of all being rebuilt every time
        model: ScriptModel {
            values: picker.filteredSongs
        }
        cellWidth: picker.cellW
        cellHeight: picker.cellH
        currentIndex: 0
        // Keep one row above/below ready: when scrolling the covers are already loaded
        cacheBuffer: picker.cellH
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: scrollAnim.stop()

        // Smooth scrolling: the target position is animated
        NumberAnimation {
            id: scrollAnim

            target: grid
            property: "contentY"
            duration: 260
            easing.type: Easing.OutCubic
            onFinished: picker.selectAfterScroll(grid)
        }

        // Mouse wheel: one notch = one row (touchpad: proportional)
        WheelHandler {
            id: gridWheel

            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                const d = event.angleDelta.y;
                if (d === 0)
                    return ;

                const minY = grid.originY;
                const maxY = Math.max(minY, grid.originY + grid.contentHeight - grid.height);
                const base = scrollAnim.running ? scrollAnim.to : grid.contentY;
                let to;
                if (Math.abs(d) >= 120) {
                    // Mouse wheel: snap to the row border, exactly one row per notch
                    const rows = Math.max(1, Math.round(Math.abs(d) / 120));
                    to = (Math.round((base - minY) / picker.cellH) - (d > 0 ? rows : -rows)) * picker.cellH + minY;
                } else {
                    // Touchpad: kleine Deltas weich mitnehmen
                    to = base - d / 120 * picker.cellH;
                }
                to = Math.max(minY, Math.min(to, maxY));
                scrollAnim.stop();
                scrollAnim.to = to;
                scrollAnim.start();
                picker.noteWheelHover(grid, gridWheel);
                event.accepted = true;
            }
        }

        Text {
            anchors.centerIn: parent
            text: "No songs found"
            color: WalColors.withAlpha(WalColors.color7, 0.4)
            font.family: Theme.font
            visible: grid.count === 0 && MusicPickerState.songsLoaded
        }

        delegate: Item {
            id: cell

            readonly property bool isCurrent: GridView.isCurrentItem
            readonly property string songPath: modelData
            // Cover cache comes from the state – path remains after
            // closing, no need to re-extract.
            readonly property string coverPath: picker.coverCache[songPath] ? ("file://" + picker.coverCache[songPath]) : ""
            readonly property int qIndex: MusicPickerState.queue.indexOf(songPath)
            readonly property bool queued: qIndex !== -1
            // The cover only came when the tile was already standing -> fade it in softly. Already known covers
            // (searching, reopening) are shown right away: the preview image is so small that it
            // can be loaded directly, without a gap and without fading in.
            property bool coverArrived: false
            // Fade-in animation (staggered, as in the clipboard)
            property real enter: 1
            // index is briefly -1 when removing (ScriptModel) -> do not let it go negative
            readonly property int gridCol: Math.max(0, index) % picker.gridColumns
            readonly property int gridRow: Math.floor(Math.max(0, index) / picker.gridColumns)

            function playEnter() {
                enterAnim.stop();
                enter = 0;
                enterAnim.start();
            }

            width: grid.cellWidth
            height: grid.cellHeight
            opacity: enter
            // Buffered covers also load outside the visible grid.
            visible: y < grid.contentY + grid.height && y + height > grid.contentY
            onCoverPathChanged: coverArrived = true
            Component.onCompleted: {
                if (songPath)
                    MusicPickerState.requestCover(songPath);

                if (picker.intro)
                    playEnter();

            }

            Connections {
                function onIntroRunChanged() {
                    cell.playEnter();
                }

                target: picker
            }

            SequentialAnimation {
                id: enterAnim

                PauseAnimation {
                    duration: Math.min(cell.gridRow, 4) * 70 + cell.gridCol * 35 + 20
                }

                NumberAnimation {
                    target: cell
                    property: "enter"
                    to: 1
                    duration: 460
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            // The record that slides out of the sleeve (selected song only).
            // Click it -> it flies into the queue.
            Component {
                id: recordComp

                Item {
                    id: rec

                    property bool out: false
                    readonly property real slide: out ? (recMouse.containsMouse ? 52 : 40) : 0

                    Component.onCompleted: Qt.callLater(() => {
                        rec.out = true;
                    })

                    VinylDisc {
                        id: recDisc

                        size: 86
                        cover: cell.coverPath
                        anchors.verticalCenter: parent.verticalCenter
                        x: (rec.width - width) / 2 + rec.slide
                        spin: rec.out && MusicPickerState.pickerVisible
                        spinDuration: 5000
                        shadow: true
                        scale: recMouse.containsMouse ? 1.05 : 1

                        Behavior on x {
                            NumberAnimation {
                                duration: 340
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.4
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                    // Hit area = only the part of the record that sticks out of the sleeve
                    MouseArea {
                        id: recMouse

                        x: rec.width + 4
                        y: (rec.height - 60) / 2
                        width: 40
                        height: 60
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.toggleQueue(cell.songPath, recDisc)
                    }

                }

            }

            // Queued: small spinning record with the queue position in the corner.
            // Click it -> take the song out of the queue again.
            Component {
                id: badgeComp

                VinylDisc {
                    id: badge

                    readonly property bool hot: badgeMouse.containsMouse
                    property bool born: false

                    size: 38
                    labelText: hot ? "×" : (cell.qIndex + 1)
                    labelColor: hot ? WalColors.color1 : WalColors.color2
                    spin: !hot && MusicPickerState.pickerVisible
                    spinDuration: 3500
                    shadow: true
                    scale: (born ? 1 : 0) * (hot ? 1.15 : 1)
                    Component.onCompleted: Qt.callLater(() => {
                        badge.born = true;
                    })

                    MouseArea {
                        id: badgeMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.toggleQueue(cell.songPath, null)
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutBack
                            easing.overshoot: 2.2
                        }

                    }

                }

            }

            Column {
                anchors.centerIn: parent
                spacing: 10
                // Above the click area so the record gets its clicks
                z: 1

                // Sleeve = cover; the record sits behind it
                Item {
                    id: sleeve

                    width: picker.boxSize
                    height: picker.boxSize
                    anchors.horizontalCenter: parent.horizontalCenter

                    Loader {
                        anchors.fill: parent
                        active: cell.isCurrent && !cell.queued
                        sourceComponent: recordComp
                    }

                    Rectangle {
                        id: iconBg

                        anchors.fill: parent
                        radius: picker.boxRadius
                        // Opaque ground: the record behind must not shine through
                        color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color2, isCurrent ? 0.2 : 0.1))
                        scale: isCurrent ? 1.06 : 1

                        // Soft shadow under the sleeve (same part as in VPN and apps)
                        SoftShadow {
                            radius: picker.boxRadius
                            raised: cell.isCurrent
                            blur: 20
                            spread: 6
                            opacityScale: 2.8
                        }

                        // The cover fills the whole sleeve (no frame in a frame anymore).
                        // ClippingRectangle rounds with a shader; OpacityMask needed two intermediate
                        // textures per tile (expensive on weak GPUs)
                        ClippingRectangle {
                            anchors.fill: parent
                            radius: picker.boxRadius
                            color: "transparent"
                            opacity: coverImage.status === Image.Ready ? 1 : 0

                            Image {
                                id: coverImage

                                anchors.fill: parent
                                source: coverPath
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: cell.coverArrived
                                sourceSize: Qt.size(picker.boxSize * 2, picker.boxSize * 2)
                            }

                            Behavior on opacity {
                                enabled: cell.coverArrived

                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        Text {
                            id: fallback

                            // Only without a cover (do not flash briefly while loading)
                            visible: (cell.coverPath === "" && !!MusicPickerState.noCover[cell.songPath]) || coverImage.status === Image.Error
                            anchors.centerIn: parent
                            text: "♪"
                            font.pixelSize: 44
                            color: WalColors.withAlpha(WalColors.color2, 0.8)
                        }

                        // Subtle shine on top, light shadow below: gives the cover depth
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: coverImage.status === Image.Ready

                            gradient: Gradient {
                                GradientStop {
                                    position: 0
                                    color: "#14FFFFFF"
                                }

                                GradientStop {
                                    position: 0.4
                                    color: "#00000000"
                                }

                                GradientStop {
                                    position: 1
                                    color: "#2A000000"
                                }

                            }

                        }

                        // Fine bright edge
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.width: 1
                            border.color: "#1AFFFFFF"
                        }

                        // Selection ring with a gap: accent = selected, green = in the queue
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -5
                            radius: picker.boxRadius + 5
                            color: "transparent"
                            border.width: 2
                            border.color: cell.queued ? WalColors.color2 : WalColors.color4
                            opacity: cell.isCurrent ? 1 : (cell.queued ? 0.8 : 0)

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                    easing.type: Easing.OutCubic
                                }

                            }

                            Behavior on border.color {
                                ColorAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutCubic
                            }

                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }

                        }

                    }

                    Loader {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: -12
                        anchors.rightMargin: -12
                        z: 5
                        active: cell.queued
                        sourceComponent: badgeComp
                    }

                }

                Text {
                    width: grid.cellWidth - 12
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: picker.displayName(modelData)
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: WalColors.color7
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                }

            }

            // Left click = play now, right click = add to / remove from queue
            MouseArea {
                id: mArea

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: (mouse) => {
                    const p = mArea.mapToItem(null, mouse.x, mouse.y);
                    if (Math.abs(p.x - picker.lastMouseX) < 3 && Math.abs(p.y - picker.lastMouseY) < 3)
                        return ;

                    picker.lastMouseX = p.x;
                    picker.lastMouseY = p.y;
                    grid.currentIndex = index;
                }
                onClicked: (mouse) => {
                    grid.currentIndex = index;
                    if (mouse.button === Qt.RightButton)
                        picker.toggleQueue(modelData, sleeve);
                    else
                        picker.playSong(modelData);
                }
            }

            transform: Translate {
                y: (1 - cell.enter) * 18
            }

        }

    }


}
