import "../../common"
import "../../services"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the wallpaper picker (WallpaperPicker.qml in this folder): grid of the own wallpapers (tiles, wheel, hover selection, delete marker).
// State and logic stay in the core, reached via picker.
Item {
    id: gridArea

    required property var picker
    property alias gridView: grid
    property alias scrollAnimation: scrollAnim

    width: picker.cellW * picker.visibleCols
    height: picker.cellH * picker.visibleRows
    anchors.top: picker.searchBar.bottom
    anchors.topMargin: 40
    anchors.horizontalCenter: parent.horizontalCenter
    // When switching to wallhaven the own collection shrinks away slightly
    opacity: picker.tabIn * (1 - picker.browseT)
    visible: opacity > 0.01
    enabled: !picker.browsing
    scale: 1 - 0.04 * picker.browseT
    transformOrigin: Item.Top

    Text {
        anchors.centerIn: parent
        text: "Loading wallpapers…"
        color: WalColors.withAlpha(WalColors.color7, 0.45)
        font.family: Theme.font
        font.pixelSize: 14
        visible: !WallpaperPickerState.wallpapersLoaded && grid.count === 0
    }

    GridView {
        id: grid

        property var wheelHover: null

        anchors.fill: parent
        flow: GridView.FlowLeftToRight
        model: picker.filteredWallpapers
        cellWidth: picker.cellW
        cellHeight: picker.cellH
        currentIndex: 0
        clip: true
        focus: true
        // one row ahead, so the next images already load while scrolling
        cacheBuffer: picker.cellH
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
                return picker.wheelScroll(grid, scrollAnim, event, gridWheel);
            }
        }

        Text {
            anchors.centerIn: parent
            text: "No wallpapers found"
            color: WalColors.withAlpha(WalColors.color7, 0.4)
            font.family: Theme.font
            visible: grid.count === 0 && WallpaperPickerState.wallpapersLoaded
        }

        delegate: Item {
            id: delegateItem

            readonly property bool isCurrent: GridView.isCurrentItem
            // Preview image from the cache; if no preview works, the original
            readonly property string thumbUrl: WallpaperPickerState.thumbCache[modelData.key] || (WallpaperPickerState.thumbFailed[modelData.key] ? modelData.url : "")
            // The preview only came when the tile was already standing -> fade it in softly. Already known ones
            // (searching, reopening) show right away: the small preview loads directly without a gap.
            property bool thumbArrived: false
            // Fade-in animation (staggered, as in the clipboard)
            property real enter: 1

            function playEnter() {
                enterAnim.stop();
                enter = 0;
                enterAnim.start();
            }

            width: grid.cellWidth
            height: grid.cellHeight
            z: isCurrent ? 10 : 0
            // Always full opacity: the selection is shown by size + frame, not by transparency
            scale: isCurrent ? 0.99 : 0.96
            opacity: enter
            onThumbUrlChanged: thumbArrived = true
            Component.onCompleted: {
                if (picker.intro)
                    playEnter();

            }
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    picker.setWallpaper(modelData.url);
                    event.accepted = true;
                }
            }

            Connections {
                function onIntroRunChanged() {
                    delegateItem.playEnter();
                }

                target: picker
            }

            SequentialAnimation {
                id: enterAnim

                PauseAnimation {
                    duration: Math.min(Math.max(0, index), 7) * 55 + 20
                }

                NumberAnimation {
                    target: delegateItem
                    property: "enter"
                    to: 1
                    duration: 460
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            // Opaque placeholder while the image is still loading
            Rectangle {
                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: Qt.lighter(WalColors.color0, 1.5)

                SoftShadow {
                    radius: 20
                    raised: delegateItem.isCurrent
                    spread: 3
                    offsetY: 1
                    opacityScale: 2.65
                }

            }

            // ClippingRectangle rounds with a shader; OpacityMask needed two intermediate
            // textures per tile (expensive on weak GPUs)
            ClippingRectangle {
                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: "transparent"
                opacity: img.status === Image.Ready ? 1 : 0

                Image {
                    id: img

                    anchors.fill: parent
                    source: delegateItem.thumbUrl
                    fillMode: Image.PreserveAspectCrop
                    // The original (fallback) is big -> then always load in the background
                    asynchronous: delegateItem.thumbArrived || source.toString() === modelData.url
                    sourceSize: WallpaperPickerState.thumbSize
                }

                Behavior on opacity {
                    enabled: delegateItem.thumbArrived

                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }

                }

            }

            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: (parent.height - picker.imgH) / 2 + 10
                anchors.rightMargin: (parent.width - picker.imgW) / 2 + 10
                width: modelData.workshop ? 68 : (modelData.video ? 48 : 36)
                height: 21
                radius: 7
                visible: modelData.animated === true
                color: WalColors.withAlpha(WalColors.color0, 0.8)

                Text {
                    anchors.centerIn: parent
                    text: modelData.scene ? "SCENE" : modelData.workshop ? "WORKSHOP" : (modelData.video ? "VIDEO" : "GIF")
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: WalColors.color7
                }
            }

            // Marked for deletion: darkened red with a hint, a second press deletes
            Rectangle {
                readonly property bool armed: WallpaperPickerState.deleteArmed === modelData.key

                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: Qt.rgba(0, 0, 0, 0.62)
                border.width: 2
                border.color: Theme.bad
                opacity: armed ? 1 : 0
                visible: opacity > 0

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "󰆴"
                        font.family: Theme.font
                        font.pixelSize: 34
                        color: Theme.bad
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.workshop ? "Press again to move to trash · unsubscribe in Steam" : "Press again to move to trash"
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        color: WalColors.color7
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }
            }

            // Selection frame in a neutral color (lies above the image)
            Rectangle {
                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: "transparent"
                border.width: 2
                border.color: Theme.selectionFrame
                opacity: delegateItem.isCurrent && WallpaperPickerState.deleteArmed !== modelData.key ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }

                }

            }

            MouseArea {
                id: imageMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPositionChanged: (mouse) => {
                    const p = imageMouseArea.mapToItem(null, mouse.x, mouse.y);
                    if (Math.abs(p.x - picker.lastMouseX) < 3 && Math.abs(p.y - picker.lastMouseY) < 3)
                        return ;

                    picker.lastMouseX = p.x;
                    picker.lastMouseY = p.y;
                    grid.currentIndex = index;
                }
                onClicked: (mouse) => {
                    // Right-click = mark/confirm deletion (like Del)
                    if (mouse.button === Qt.RightButton) {
                        picker.deleteAt(index);
                        return ;
                    }
                    // A left click on a marked tile only cancels instead of setting it
                    if (WallpaperPickerState.deleteArmed === modelData.key) {
                        WallpaperPickerState.deleteArmed = "";
                        return ;
                    }
                    grid.currentIndex = index;
                    picker.setWallpaper(modelData.url);
                }
            }

            transform: Translate {
                y: (1 - delegateItem.enter) * 18
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

}
