import "../../services"
import QtQuick
import QtQuick.Shapes

// Part of the volume slider popup (VolumeSliderPopup.qml in this folder):
// the per-app mixer (header, stream list with ring icon and equalizer slider per app,
// empty hint), only visible when expanded.
// State and logic stay in the core, reached via win.
Item {
    id: mixer

    required property var win

    width: parent.width
    height: win.mixerHeight
    clip: true
    visible: height > 0.5

    Item {
        id: mixerContent

        width: parent.width
        height: win.mixerContentHeight
        anchors.bottom: parent.bottom
        opacity: Math.max(0, Math.min(1, (win.expandT - 0.2) / 0.8))

        Item {
            id: mixerHeader

            width: parent.width
            height: win.headerHeight

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 3
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    height: 12
                    radius: 2
                    color: WalColors.color4
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "MIXER"
                    color: WalColors.withAlpha(WalColors.color7, 0.5)
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                    font.letterSpacing: 1.6
                    font.bold: true
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: countText.implicitWidth + 12
                    height: 16
                    radius: height / 2
                    color: WalColors.withAlpha(WalColors.color4, 0.16)

                    Text {
                        id: countText

                        anchors.centerIn: parent
                        text: win.streamCount
                        color: WalColors.color4
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall
                        font.features: Theme.tabular
                        font.bold: true
                    }

                }

            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 3
                text: "scroll = ±5%"
                color: WalColors.withAlpha(WalColors.color7, 0.22)
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeMicro
            }

        }

        ListView {
            id: streamList

            anchors.top: mixerHeader.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: win.listHeight
            clip: true
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            model: win.streamListModel

            add: Transition {
                ParallelAnimation {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 260
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation {
                        property: "scale"
                        from: 0.9
                        to: 1
                        duration: 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.1
                    }

                }

            }

            remove: Transition {
                ParallelAnimation {
                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: 180
                        easing.type: Easing.InCubic
                    }

                    NumberAnimation {
                        property: "scale"
                        to: 0.9
                        duration: 180
                        easing.type: Easing.InCubic
                    }

                }

            }

            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: 260
                    easing.type: Easing.OutCubic
                }

            }

            delegate: Item {
                id: row

                required property int index
                required property string skey
                required property string name
                required property string subtitle
                required property string icon
                required property real volume
                required property bool muted
                readonly property int barCount: 30
                property real localV: volume
                readonly property real shownV: sliderMouse.pressed ? localV : volume
                readonly property bool hot: cardHover.hovered || sliderMouse.pressed
                readonly property color accent: muted ? WalColors.color1 : WalColors.color4

                width: ListView.view ? ListView.view.width : 0
                height: win.rowHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 2
                    anchors.bottomMargin: 2
                    radius: 18
                    color: WalColors.withAlpha(WalColors.color7, row.hot ? 0.055 : 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                HoverHandler {
                    id: cardHover
                }

                // ---- Ring-Icon ----
                Item {
                    id: ring

                    readonly property real size: 44
                    readonly property real thick: 3
                    readonly property real r: size / 2 - thick / 2
                    readonly property real tipRad: (-90 + 360 * row.shownV) * Math.PI / 180

                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: size
                    height: size
                    scale: ringMouse.pressed ? 0.94 : (ringMouse.containsMouse ? 1.06 : 1)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: ring.thick
                        border.color: WalColors.withAlpha(WalColors.color7, 0.08)
                    }

                    Shape {
                        anchors.fill: parent
                        antialiasing: true
                        layer.enabled: true
                        layer.samples: 4

                        ShapePath {
                            strokeColor: row.muted ? WalColors.withAlpha(WalColors.color1, 0.45) : row.accent
                            strokeWidth: ring.thick
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: ring.size / 2
                                centerY: ring.size / 2
                                radiusX: ring.r
                                radiusY: ring.r
                                startAngle: -90
                                sweepAngle: Math.max(0.001, 360 * row.shownV)
                            }

                        }

                    }

                    Rectangle {
                        visible: row.shownV > 0.02 && row.shownV < 0.995 && !row.muted
                        width: 7
                        height: 7
                        radius: height / 2
                        color: row.accent
                        border.width: 1.5
                        border.color: WalColors.withAlpha(WalColors.color0, 0.9)
                        x: ring.size / 2 + ring.r * Math.cos(ring.tipRad) - width / 2
                        y: ring.size / 2 + ring.r * Math.sin(ring.tipRad) - height / 2
                    }

                    Rectangle {
                        id: tile

                        anchors.centerIn: parent
                        width: ring.size - 14
                        height: width
                        radius: width / 2
                        color: WalColors.withAlpha(row.accent, 0.12)
                        opacity: row.muted ? 0.45 : 1

                        Image {
                            id: appIcon

                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: row.icon
                            sourceSize: Qt.size(64, 64)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            // Synchronous: the icons are small (64 px) and mostly come from the cache. Asynchronously
                            // the letter stood there for one frame first and the icon popped up later
                            asynchronous: false
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: appIcon.status !== Image.Ready
                            text: row.name.length > 0 ? row.name.charAt(0).toUpperCase() : "♪"
                            color: row.accent
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeLarge
                            font.bold: true
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                            }

                        }

                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: -3
                        anchors.bottomMargin: -3
                        width: 18
                        height: 18
                        radius: height / 2
                        color: row.muted ? WalColors.color1 : WalColors.color0
                        border.width: 1
                        border.color: row.muted ? WalColors.color1 : WalColors.withAlpha(WalColors.color7, 0.25)
                        opacity: (row.muted || ringMouse.containsMouse) ? 1 : 0
                        scale: (row.muted || ringMouse.containsMouse) ? 1 : 0.6
                        visible: opacity > 0.01

                        Text {
                            anchors.centerIn: parent
                            text: row.muted ? "󰖁" : (row.shownV < 0.5 ? "󰕿" : "󰕾")
                            color: row.muted ? WalColors.color0 : WalColors.color7
                            font.family: Theme.font
                            font.pixelSize: 10
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 160
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 220
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.5
                            }

                        }

                    }

                    MouseArea {
                        id: ringMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            // Group key instead of a single stream ID
                            VolumeSliderState.toggleStreamMute(row.skey);
                            VolumeSliderState.restartAutoClose();
                        }
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.3
                        }

                    }

                }

                // ---- Name + Equalizer-Slider ----
                Item {
                    id: info

                    anchors.left: ring.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    height: 38
                    opacity: row.muted ? 0.55 : 1

                    Item {
                        id: titleRow

                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 16

                        Text {
                            id: pctText

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.round(row.shownV * 100) + "%"
                            color: row.accent
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            font.features: Theme.tabular
                            font.bold: true
                        }

                        Text {
                            id: nameText

                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, titleRow.width * 0.55)
                            text: row.name
                            color: WalColors.color7
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeLabel
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            anchors.left: nameText.right
                            anchors.leftMargin: 8
                            anchors.right: pctText.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text !== ""
                            text: row.subtitle
                            color: WalColors.withAlpha(WalColors.color7, 0.35)
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeMicro
                            elide: Text.ElideRight
                        }

                    }

                    Item {
                        id: sl

                        readonly property real gap: 3
                        readonly property real barW: Math.max(1, (width - gap * (row.barCount - 1)) / row.barCount)
                        property int hoverIdx: -1

                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 18

                        Repeater {
                            model: row.barCount

                            delegate: Rectangle {
                                id: bar

                                required property int index
                                readonly property real t: index / (row.barCount - 1)
                                readonly property bool filled: (index + 0.5) / row.barCount <= row.shownV + 0.0001
                                readonly property bool edge: filled && (index + 1.5) / row.barCount > row.shownV
                                readonly property bool preview: !filled && sl.hoverIdx >= index

                                anchors.bottom: parent.bottom
                                x: index * (sl.barW + sl.gap)
                                width: sl.barW
                                height: 5 + 11 * t + (edge ? 2 : 0)
                                radius: width / 2
                                color: edge ? WalColors.color7 : row.accent
                                opacity: filled ? (edge ? 1 : 0.5 + 0.5 * t) : (preview ? 0.3 : 0.12)
                            }

                        }

                        MouseArea {
                            id: sliderMouse

                            function update(me) {
                                const v = Math.max(0, Math.min(me.x / width, 1));
                                row.localV = v;
                                // Group key instead of a stream ID
                                VolumeSliderState.setStreamVolume(row.skey, v);
                                VolumeSliderState.restartAutoClose();
                            }

                            anchors.fill: parent
                            anchors.topMargin: -6
                            anchors.bottomMargin: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (mouse) => {
                                // Group key for the drag protection
                                VolumeSliderState.draggingGroupKey = row.skey;
                                update(mouse);
                            }
                            onPositionChanged: (mouse) => {
                                sl.hoverIdx = Math.max(0, Math.min(row.barCount - 1, Math.floor(mouse.x / width * row.barCount)));
                                if (pressed)
                                    update(mouse);

                            }
                            onExited: sl.hoverIdx = -1
                            onReleased: {
                                if (VolumeSliderState.draggingGroupKey === row.skey)
                                    VolumeSliderState.draggingGroupKey = "";

                            }
                            onCanceled: {
                                if (VolumeSliderState.draggingGroupKey === row.skey)
                                    VolumeSliderState.draggingGroupKey = "";

                            }
                            onWheel: (wheel) => {
                                const d = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                VolumeSliderState.setStreamVolume(row.skey, Math.max(0, Math.min(1, row.volume + d)));
                                VolumeSliderState.restartAutoClose();
                            }
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                        }

                    }

                }

            }

        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: mixerHeader.bottom
            anchors.topMargin: 8
            spacing: 6
            opacity: win.streamCount === 0 ? 1 : 0
            visible: opacity > 0.01

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰝟"
                color: WalColors.withAlpha(WalColors.color7, 0.18)
                font.family: Theme.font
                font.pixelSize: 24
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nothing is playing"
                color: WalColors.withAlpha(WalColors.color7, 0.35)
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }

            }

        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            height: 1
            color: WalColors.withAlpha(WalColors.color7, 0.08)
        }

    }

}
