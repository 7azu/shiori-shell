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

// Part of the music picker (MusicPicker.qml in this folder): queue panel that opens above the grid.
// State and logic stay in the core, reached via picker.
Item {
    id: queueReveal

    required property var picker
    property alias queuePanelItem: queuePanel
    property alias queueListView: queueList

    readonly property real room: Math.max(0, picker.height - y - Theme.px(52))
    // On small displays a usable part of the grid stays free below the queue.
    readonly property real maxPanelHeight: Math.max(0, room - Math.min(picker.cellH, Math.max(Theme.px(84), room - Theme.px(170))))

    anchors.horizontalCenter: picker.gridArea.horizontalCenter
    anchors.top: picker.searchBar.bottom
    anchors.topMargin: Theme.gap
    width: picker.gridArea.width - picker.cellW + picker.boxSize
    height: queuePanel.height * picker.queueT
    opacity: picker.queueT * picker.tabIn * (1 - picker.addT)
    visible: picker.queueOpen || opacity > 0.01
    enabled: picker.queueOpen
    clip: true

    Rectangle {
        id: queuePanel

        readonly property int inset: Math.min(Theme.px(12), Math.floor(width / 12))
        readonly property bool compact: width < Theme.px(560)
        readonly property bool hasNowPlaying: picker.nowPlaying !== ""
        readonly property int trackHeight: Theme.px(51)
        readonly property int scrollSpace: Theme.px(6)

        objectName: "musicQueuePanel"
        width: parent.width
        height: Math.min(queueContents.implicitHeight + 2 * inset, queueReveal.maxPanelHeight)
        radius: Theme.radiusL
        color: Qt.tint(WalColors.color0, Theme.card)
        border.color: Theme.tint(Theme.accent, 0.18)

        Behavior on height {
            enabled: picker.queueT > 0
            NumberAnimation {
                duration: Appearance.anim.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.standard
            }
        }

        // Empty areas in the panel also keep the picker open.
        MouseArea {
            anchors.fill: parent
        }

        GridLayout {
            id: queueContents

            anchors.fill: parent
            anchors.margins: queuePanel.inset
            columnSpacing: Theme.gapSmall
            rowSpacing: Theme.gapSmall

            Rectangle {
                id: nowCard

                Layout.row: 0
                Layout.column: 0
                Layout.fillWidth: queuePanel.compact
                Layout.fillHeight: !queuePanel.compact
                Layout.minimumWidth: 0
                Layout.minimumHeight: 0
                Layout.preferredWidth: Math.min(Theme.px(220), Math.floor(queuePanel.width * 0.27))
                Layout.preferredHeight: Theme.px(50)
                visible: queuePanel.hasNowPlaying
                clip: true
                radius: Theme.radiusM
                color: Theme.accentSoft
                border.color: Theme.stroke

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.gapSmall
                    spacing: Theme.gapSmall

                    CoverThumb {
                        Layout.preferredWidth: Theme.px(34)
                        Layout.preferredHeight: Theme.px(34)
                        visible: nowCard.width >= Theme.px(120)
                        corner: Theme.radiusS
                        source: picker.coverUrl(picker.nowPlaying)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(2)

                        Text {
                            Layout.fillWidth: true
                            text: "NOW PLAYING"
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeMicro
                            font.letterSpacing: Theme.microSpacing
                            font.bold: true
                            color: Theme.accent
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: picker.displayName(picker.nowPlaying)
                            textFormat: Text.PlainText
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeLead
                            font.weight: Font.DemiBold
                            color: Theme.text
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            maximumLineCount: queuePanel.compact ? 1 : 2
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.row: queuePanel.compact ? 1 : 0
                Layout.column: queuePanel.compact || !queuePanel.hasNowPlaying ? 0 : 1
                Layout.columnSpan: queuePanel.compact ? 2 : 1
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.minimumHeight: 0
                spacing: Theme.px(4)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(28)
                    spacing: Theme.px(4)

                    Text {
                        Layout.fillWidth: true
                        text: "UP NEXT"
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeMicro
                        font.letterSpacing: Theme.microSpacing
                        font.bold: true
                        color: Theme.accent
                        elide: Text.ElideRight
                    }

                    MiniButton {
                        label: "Clear"
                        description: "Clear queue"
                        visible: picker.queue.length > 0
                        implicitHeight: Theme.px(24)
                        onClicked: MusicPickerState.clearQueue()
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: picker.queue.length > 0 ? queuePanel.trackHeight + queuePanel.scrollSpace : Theme.px(36)
                    clip: true

                    Text {
                        anchors.fill: parent
                        visible: picker.queue.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap
                        text: "Empty"
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeLabel
                        color: Theme.textDim
                    }

                    ListView {
                        id: queueList

                        readonly property int slots: Math.max(1, Math.min(3, Math.floor((width + spacing) / (Theme.px(142) + spacing))))
                        readonly property real trackWidth: (width - (slots - 1) * spacing) / slots

                        function playNext(index) {
                            if (index > 0) {
                                MusicPickerState.queueNext(index);
                                currentIndex = 0;
                            }
                        }

                        objectName: "musicQueueList"
                        anchors.fill: parent
                        orientation: ListView.Horizontal
                        spacing: Theme.px(6)
                        model: ScriptModel {
                            values: queuePanel.visible ? picker.queue : []
                        }
                        boundsBehavior: Flickable.StopAtBounds
                        keyNavigationEnabled: false
                        clip: true

                        HoverHandler {
                            id: queueHover
                        }

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            enabled: queueList.count > queueList.slots
                            onWheel: (event) => {
                                const delta = event.angleDelta.y / 120 * (queueList.trackWidth + queueList.spacing);
                                const right = queueList.originX + queueList.contentWidth - queueList.width;
                                queueList.contentX = Math.max(queueList.originX, Math.min(right, queueList.contentX - delta));
                                event.accepted = true;
                            }
                        }

                        Keys.onPressed: (event) => {
                            const key = PickerManager.navKey(event);
                            switch (key) {
                            case Qt.Key_Left:
                            case Qt.Key_Up:
                                queueList.decrementCurrentIndex();
                                break;
                            case Qt.Key_Right:
                            case Qt.Key_Down:
                                queueList.incrementCurrentIndex();
                                break;
                            case Qt.Key_Return:
                            case Qt.Key_Enter:
                                if (event.modifiers & Qt.ControlModifier)
                                    queueList.playNext(queueList.currentIndex);
                                else
                                    MusicPickerState.playQueued(queueList.currentIndex);
                                break;
                            case Qt.Key_Delete:
                                MusicPickerState.removeFromQueue(queueList.currentIndex);
                                break;
                            case Qt.Key_Tab:
                            case Qt.Key_Backtab:
                                if (key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier))
                                    PickerManager.cycleBackward();
                                else
                                    PickerManager.cycle();
                                break;
                            default:
                                return;
                            }
                            event.accepted = true;
                        }

                        Controls.ScrollBar.horizontal: Controls.ScrollBar {
                            id: queueScroll

                            policy: queueList.count > queueList.slots ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
                            height: Theme.px(3)
                            padding: 0

                            contentItem: Rectangle {
                                implicitWidth: Theme.px(20)
                                radius: height / 2
                                color: queueScroll.active ? Theme.textDim : Theme.textFaint
                            }
                        }

                        delegate: Rectangle {
                            id: track

                            required property int index
                            required property string modelData
                            readonly property bool hot: ListView.isCurrentItem && (queueList.activeFocus || queueHover.hovered)
                            property real vinylT: hot ? 1 : 0

                            width: queueList.trackWidth
                            height: queuePanel.trackHeight
                            radius: Theme.radiusS
                            color: hot ? Theme.accentSoft : Theme.card
                            border.color: hot ? Theme.tint(Theme.accent, 0.35) : Theme.stroke

                            Accessible.role: Accessible.Button
                            Accessible.name: "Play " + picker.displayName(modelData)
                            Accessible.onPressAction: MusicPickerState.playQueued(index)

                            HoverHandler {
                                onHoveredChanged: {
                                    if (hovered)
                                        queueList.currentIndex = track.index;
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    queueList.currentIndex = track.index;
                                    queueList.forceActiveFocus();
                                    MusicPickerState.playQueued(track.index);
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.px(6)
                                spacing: Theme.px(4)

                                Item {
                                    id: trackArtwork

                                    Layout.preferredWidth: Theme.px(34)
                                    Layout.preferredHeight: Theme.px(28)
                                    visible: track.width >= Theme.px(120)

                                    Loader {
                                        active: trackArtwork.visible && track.vinylT > 0
                                        x: Theme.px(2) + track.vinylT * Theme.px(8)
                                        anchors.verticalCenter: parent.verticalCenter

                                        sourceComponent: VinylDisc {
                                            size: Theme.px(26)
                                            cover: trackCover.source
                                            spin: track.hot && picker.queueOpen
                                            spinDuration: 5000
                                        }
                                    }

                                    CoverThumb {
                                        id: trackCover

                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Theme.px(28)
                                        height: width
                                        corner: Theme.radiusXS
                                        source: picker.coverUrl(track.modelData)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: picker.displayName(track.modelData)
                                    textFormat: Text.PlainText
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeLabel
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }

                                MiniButton {
                                    label: "󰁝"
                                    description: "Play next"
                                    icon: true
                                    implicitHeight: Theme.px(22)
                                    visible: track.hot && track.index > 0
                                    onClicked: queueList.playNext(track.index)
                                }

                                MiniButton {
                                    label: "󰅖"
                                    description: "Remove from queue"
                                    icon: true
                                    danger: true
                                    implicitHeight: Theme.px(22)
                                    onClicked: MusicPickerState.removeFromQueue(track.index)
                                }
                            }

                            Behavior on vinylT {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.normal
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.curves.outQuint
                                }
                            }
                        }
                    }
                }
            }

            MiniButton {
                Layout.row: 0
                Layout.column: queuePanel.compact || !queuePanel.hasNowPlaying ? 1 : 2
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                label: "󰅖"
                description: "Close queue"
                icon: true
                onClicked: picker.closeQueue()
            }
        }
    }
}
