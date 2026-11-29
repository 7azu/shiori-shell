import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Part of the task manager (AppPicker.qml in this folder): workspace card strip (cards, wheel).
// State and logic stay in the core, reached via picker.
Item {
    id: stripSection

    required property var picker
    property alias stripView: strip

    x: -picker.bleed
    width: parent.width + 2 * picker.bleed
    height: picker.showStrip ? 14 + picker.cardSize + 12 : 0
    opacity: picker.showStrip ? 1 : 0
    visible: height > 0.5
    clip: true

    ListView {
        id: strip

        y: 14
        width: parent.width
        height: picker.cardSize + 12
        orientation: ListView.Horizontal
        leftMargin: picker.bleed
        rightMargin: picker.bleed
        spacing: picker.cardGap
        clip: true
        model: picker.wsCards
        // The hover selection must not move the card row.
        currentIndex: -1
        cacheBuffer: 400
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: picker.stripScroll.stop()

        delegate: Item {
            id: card

            required property var modelData
            required property int index
            readonly property var ws: modelData
            readonly property bool selected: picker.zone === "strip" && picker.stripIndex === index
            readonly property bool filtered: picker.effWs === ws.id
            readonly property bool here: picker.focusedWsId === ws.id
            property real enter: 1

            width: picker.cardSize
            height: strip.height
            opacity: enter
            Component.onCompleted: {
                if (picker.intro) {
                    enter = 0;
                    enterAnim.start();
                }
            }

            SequentialAnimation {
                id: enterAnim

                PauseAnimation {
                    duration: Math.min(Math.max(0, card.index), 8) * 35 + 60
                }

                NumberAnimation {
                    target: card
                    property: "enter"
                    to: 1
                    duration: 480
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            Item {
                id: cardBody

                anchors.verticalCenter: parent.verticalCenter
                width: picker.cardSize
                height: picker.cardSize
                scale: (card.selected ? 1.05 : 1) * (cardMouse.pressed ? 0.96 : 1)

                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: card.filtered ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.07)
                    border.width: card.filtered ? 1.5 : 0
                    border.color: WalColors.withAlpha(WalColors.color4, 0.6)

                    Behavior on color {
                        ColorAnimation {
                            duration: 180
                        }

                    }

                }

                Text {
                    x: 15
                    y: 11
                    text: "WORKSPACE"
                    font.family: picker.mono
                    font.pixelSize: 8
                    font.letterSpacing: 1.2
                    color: WalColors.withAlpha(WalColors.color7, 0.38)
                }

                Text {
                    x: 14
                    y: 22
                    text: card.ws.label
                    font.family: picker.mono
                    font.pixelSize: 32
                    font.bold: true
                    color: (card.filtered || card.here) ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.85)

                    Behavior on color {
                        ColorAnimation {
                            duration: 180
                        }

                    }

                }

                Text {
                    x: 15
                    y: 62
                    text: card.ws.apps.length + (card.ws.apps.length === 1 ? " app" : " apps")
                    font.family: picker.mono
                    font.pixelSize: 10
                    color: WalColors.withAlpha(WalColors.color7, 0.45)
                }

                // App icons of this workspace
                Row {
                    x: 14
                    y: parent.height - 14 - 26
                    spacing: 6

                    Repeater {
                        model: card.ws.apps.length > 3 ? 2 : Math.min(3, card.ws.apps.length)

                        delegate: Item {
                            required property int index
                            readonly property string src: card.ws.apps[index] ? card.ws.apps[index].icon : ""
                            readonly property string nm: card.ws.apps[index] ? card.ws.apps[index].name : "?"

                            width: 26
                            height: 26

                            Image {
                                anchors.fill: parent
                                visible: parent.src !== ""
                                source: parent.src
                                sourceSize.width: 52
                                sourceSize.height: 52
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: parent.src === ""
                                radius: 8
                                color: WalColors.withAlpha(WalColors.color7, 0.1)

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.parent.nm.length > 0 ? parent.parent.nm.charAt(0).toUpperCase() : "?"
                                    font.family: picker.mono
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: WalColors.withAlpha(WalColors.color7, 0.6)
                                }

                            }

                        }

                    }

                    Rectangle {
                        visible: card.ws.apps.length > 3
                        width: 26
                        height: 26
                        radius: 8
                        color: WalColors.withAlpha(WalColors.color7, 0.1)

                        Text {
                            anchors.centerIn: parent
                            text: "+" + (card.ws.apps.length - 2)
                            font.family: picker.mono
                            font.pixelSize: 10
                            font.bold: true
                            color: WalColors.withAlpha(WalColors.color7, 0.65)
                        }

                    }

                }

                // Marker: you are on this workspace right now
                Rectangle {
                    x: parent.width - 8 - 14
                    y: 14
                    width: 8
                    height: 8
                    radius: height / 2
                    color: WalColors.color4
                    visible: card.here

                    SequentialAnimation on opacity {
                        running: card.here
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 0.35
                            duration: 1100
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: 1
                            duration: 1100
                            easing.type: Easing.InOutSine
                        }

                    }

                }

                // Selection ring
                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: "transparent"
                    border.width: 2
                    border.color: WalColors.color4
                    opacity: card.selected ? 1 : 0

                    Behavior on opacity {
                        Smooth {
                            duration: 180
                        }

                    }

                }

                MouseArea {
                    id: cardMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPositionChanged: (mouse) => {
                        return picker.hoverSelect(cardMouse, mouse, "strip", card.index);
                    }
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton)
                            picker.control.goToWorkspace(card.ws);
                        else
                            picker.toggleWs(card.ws);
                    }
                }

                Behavior on scale {
                    Springy {
                    }

                }

            }

        }

    }

    // Wheel over the strip: one notch = one card (like the clipboard strip). A WheelHandler in the
    // ListView never arrived with this mouse wheel. Sibling: children of a Flickable scroll along.
    MouseArea {
        property real pending: 0

        anchors.fill: strip
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            const touchpad = wheel.phase !== Qt.NoScrollPhase;
            const v = touchpad ? wheel.pixelDelta : wheel.angleDelta;
            const d = Math.abs(v.x) > Math.abs(v.y) ? v.x : v.y;
            const unit = touchpad ? 60 : 120;
            if (d === 0)
                return ;

            if (pending !== 0 && Math.sign(pending) !== Math.sign(d))
                pending = 0;

            pending += d;
            const steps = Math.trunc(pending / unit);
            if (steps === 0)
                return ;

            pending -= steps * unit;
            const base = picker.stripScroll.running ? picker.stripScroll.to : strip.contentX;
            picker.animateStripTo(base - steps * picker.cardStride);
            // Hover is the selection: select the card under the resting cursor after the scroll
            const target = picker.stripScroll.running ? picker.stripScroll.to : strip.contentX;
            const idx = strip.indexAt(wheel.x + target, wheel.y + strip.contentY);
            if (idx >= 0) {
                picker.zone = "strip";
                picker.stripIndex = idx;
            }
        }
    }

    Behavior on height {
        Smooth {
        }

    }

    Behavior on opacity {
        Smooth {
            duration: 220
        }

    }

}
