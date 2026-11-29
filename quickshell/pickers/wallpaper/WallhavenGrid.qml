import "../../common"
import "../../services"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the wallpaper picker (WallpaperPicker.qml in this folder): grid of the wallhaven.cc search hits (download state, next page).
// State and logic stay in the core, reached via picker.
Item {
    id: whArea

    required property var picker
    property alias whGridView: whGrid
    property alias whScrollAnimation: whScrollAnim

    width: picker.cellW * picker.visibleCols
    height: picker.cellH * picker.visibleRows
    anchors.top: picker.searchBar.bottom
    // Room for the filter bar; taken from the bottom margin (there is enough air there)
    anchors.topMargin: 60
    anchors.horizontalCenter: parent.horizontalCenter
    opacity: picker.tabIn * picker.browseT
    visible: opacity > 0.01
    enabled: picker.browsing

    Text {
        anchors.centerIn: parent
        visible: whGrid.count === 0
        text: WallhavenState.loading ? "Searching wallhaven…" : (WallhavenState.failed ? "wallhaven.cc not reachable" : "No wallpapers found")
        color: WalColors.withAlpha(WalColors.color7, 0.45)
        font.family: Theme.font
        font.pixelSize: 14
    }

    GridView {
        id: whGrid

        property var wheelHover: null

        anchors.fill: parent
        flow: GridView.FlowLeftToRight
        model: WallhavenState.results
        cellWidth: picker.cellW
        cellHeight: picker.cellH
        currentIndex: 0
        clip: true
        cacheBuffer: picker.cellH
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: whScrollAnim.stop()
        // Fetch the next page already two rows before the end
        onContentYChanged: {
            if (count > 0 && contentY + height >= originY + contentHeight - 2 * picker.cellH)
                WallhavenState.fetch(false);

        }
        // Also by keyboard: selection in the last row -> load more
        onCurrentIndexChanged: {
            if (count > 0 && currentIndex >= count - picker.visibleCols * 2)
                WallhavenState.fetch(false);

        }

        NumberAnimation {
            id: whScrollAnim

            target: whGrid
            property: "contentY"
            duration: 260
            easing.type: Easing.OutCubic
            onFinished: picker.selectAfterScroll(whGrid)
        }

        WheelHandler {
            id: whWheel

            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                return picker.wheelScroll(whGrid, whScrollAnim, event, whWheel);
            }
        }

        delegate: Item {
            id: whItem

            required property var model
            required property int index
            readonly property bool isCurrent: GridView.isCurrentItem
            readonly property bool isLoading: WallhavenState.downloading[model.wid] === true
            readonly property bool isSaved: WallhavenState.isDownloaded(model)
            property real enter: 1

            width: whGrid.cellWidth
            height: whGrid.cellHeight
            z: isCurrent ? 10 : 0
            scale: isCurrent ? 0.99 : 0.96
            opacity: enter
            // Only freshly loaded tiles fade in staggered; tiles created again when scrolling back
            // are there right away (otherwise every row flickers while scrolling)
            Component.onCompleted: {
                if (index >= WallhavenState.animFrom && Date.now() - WallhavenState.appendedAt < 1500) {
                    enter = 0;
                    whEnterAnim.start();
                }
            }

            SequentialAnimation {
                id: whEnterAnim

                PauseAnimation {
                    duration: Math.min(Math.max(0, whItem.index - WallhavenState.animFrom), 7) * 55 + 20
                }

                NumberAnimation {
                    target: whItem
                    property: "enter"
                    to: 1
                    duration: 460
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            Rectangle {
                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: Qt.lighter(WalColors.color0, 1.5)

                SoftShadow {
                    radius: 20
                    raised: whItem.isCurrent
                    spread: 3
                    offsetY: 1
                    opacityScale: 2.65
                }

            }

            ClippingRectangle {
                id: whClip

                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: "transparent"

                Image {
                    id: whImg

                    anchors.fill: parent
                    source: whItem.model.thumb
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 220
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                // Darken during the download, so the state is clear even without looking at the badge
                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: whItem.isLoading ? 0.45 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                        }

                    }

                }

                // Resolution at the bottom left
                Rectangle {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 12
                    width: resText.implicitWidth + 16
                    height: 24
                    radius: height / 2
                    color: WalColors.withAlpha(WalColors.color0, 0.7)
                    opacity: whItem.isCurrent ? 1 : 0.75

                    Text {
                        id: resText

                        anchors.centerIn: parent
                        text: whItem.model.resolution
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: WalColors.color7
                    }

                }

                // State at the top right: download arrow (on selection), loading, already in the folder
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 12
                    width: 34
                    height: 34
                    radius: height / 2
                    visible: opacity > 0.01
                    opacity: whItem.isSaved || whItem.isLoading || whItem.isCurrent ? 1 : 0
                    color: whItem.isSaved ? WalColors.color4 : WalColors.withAlpha(WalColors.color0, 0.75)

                    Text {
                        id: stateIcon

                        anchors.centerIn: parent
                        text: whItem.isSaved ? "󰄬" : (whItem.isLoading ? "󰔟" : "󰇚")
                        font.family: Theme.font
                        font.pixelSize: 17
                        color: whItem.isSaved ? Theme.onAccent : WalColors.color7

                        RotationAnimation on rotation {
                            running: whItem.isLoading
                            from: 0
                            to: 360
                            duration: 1400
                            loops: Animation.Infinite
                            onRunningChanged: {
                                if (!running)
                                    stateIcon.rotation = 0;

                            }
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 160
                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 200
                        }

                    }

                }

            }

            Rectangle {
                width: picker.imgW
                height: picker.imgH
                anchors.centerIn: parent
                radius: 20
                color: "transparent"
                border.width: 2
                border.color: Theme.selectionFrame
                opacity: whItem.isCurrent ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }

                }

            }

            MouseArea {
                id: whMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: (mouse) => {
                    const p = whMouse.mapToItem(null, mouse.x, mouse.y);
                    if (Math.abs(p.x - picker.lastMouseX) < 3 && Math.abs(p.y - picker.lastMouseY) < 3)
                        return ;

                    picker.lastMouseX = p.x;
                    picker.lastMouseY = p.y;
                    whGrid.currentIndex = whItem.index;
                }
                onClicked: {
                    whGrid.currentIndex = whItem.index;
                    picker.activateRemote(whItem.model);
                }
            }

            transform: Translate {
                y: (1 - whItem.enter) * 18 + (1 - picker.browseT) * 24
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
