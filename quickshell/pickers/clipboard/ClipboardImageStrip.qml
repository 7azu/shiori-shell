import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the clipboard picker (ClipboardPicker.qml in this folder): image strip (cards, wheel MouseArea as sibling of the ListView).
// State and logic stay in the core, reached via picker.
Item {
    id: imgSection

    required property var picker
    property alias stripView: strip
    property alias stripScrollAnimation: stripScroll

    x: -picker.bleed
    width: parent.width + 2 * picker.bleed
    height: picker.showImages ? 14 + picker.cardSize + 12 : 0
    opacity: picker.showImages ? 1 : 0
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
        spacing: 0
        clip: true
        currentIndex: picker.imageIndex
        cacheBuffer: 400
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: stripScroll.stop()

        // Sync instead of replace (key: cliphist id): while typing and with new
        // entries the existing cards stay, including their loaded image
        model: ScriptModel {
            values: picker.allImages
            objectProp: "id"
        }

        delegate: Item {
            id: card

            required property var modelData
            required property int index
            readonly property var entry: modelData
            readonly property bool selected: picker.zone === "images" && picker.imageIndex === index
            readonly property bool ready: ClipboardState.isReady(entry)
            readonly property bool dying: picker.dyingId === entry.id
            readonly property bool flashing: picker.flashId === entry.id
            // 0..1: copy flash. Fast on, soft off (before: gone after 0.9 s in 0.14 s).
            // Started imperatively: a Behavior with changing duration/curve still took the old one at start
            property real flashK: 0

            onFlashingChanged: {
                cardFlash.stop();
                cardFlash.to = flashing ? 1 : 0;
                cardFlash.duration = flashing ? 120 : 750;
                cardFlash.easing.type = flashing ? Easing.OutCubic : Easing.InOutSine;
                cardFlash.start();
            }

            NumberAnimation {
                id: cardFlash

                target: card
                property: "flashK"
            }
            property real enter: 1

            width: dying ? 0 : picker.cardStride
            height: strip.height
            opacity: enter
            clip: dying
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
                id: body

                anchors.verticalCenter: parent.verticalCenter
                width: picker.cardSize
                height: picker.cardSize
                opacity: card.dying ? 0 : 1
                scale: (card.selected ? 1.05 : 1) * (cardMouse.pressed ? 0.96 : 1)

                // Placeholder until image is loaded
                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: WalColors.withAlpha(WalColors.color7, 0.07)

                    SequentialAnimation on opacity {
                        running: !card.ready
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 0.45
                            duration: 800
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: 1
                            duration: 800
                            easing.type: Easing.InOutSine
                        }

                    }

                }

                Image {
                    id: thumb

                    anchors.fill: parent
                    visible: false
                    source: card.ready ? "file://" + card.entry.path : ""
                    asynchronous: true
                    cache: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(260, 260)
                }

                Rectangle {
                    id: thumbMask

                    anchors.fill: parent
                    radius: 18
                    visible: false
                }

                OpacityMask {
                    anchors.fill: parent
                    source: thumb
                    maskSource: thumbMask
                    opacity: thumb.status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        Smooth {
                            duration: 360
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

                // Meta pill (resolution · size)
                Rectangle {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 6
                    width: metaText.implicitWidth + 10
                    height: 15
                    radius: height / 2
                    color: WalColors.withAlpha(WalColors.color0, 0.4)
                    opacity: card.selected && card.entry.meta !== "" ? 1 : 0
                    visible: opacity > 0.01

                    Text {
                        id: metaText

                        anchors.centerIn: parent
                        text: card.entry.meta
                        font.family: picker.mono
                        font.pixelSize: 8
                        color: WalColors.withAlpha(WalColors.color7, 0.6)
                    }

                    Behavior on opacity {
                        Smooth {
                            duration: 180
                        }

                    }

                }

                // Copy confirmation: a dark tinted surface on which a sparkle fires (star birth
                // as when turning on an option in the Bluetooth picker, the shell's visual language). Dark instead of
                // accent, so the bright star is visible on bright images too
                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: Qt.tint(WalColors.withAlpha(WalColors.color0, 0.62), WalColors.withAlpha(WalColors.vividAccent, 0.18))
                    opacity: card.flashK
                    visible: opacity > 0.01

                    StarBurst {
                        anchors.centerIn: parent
                        size: 11
                        active: card.flashing
                    }

                }

                MouseArea {
                    id: cardMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onPositionChanged: (mouse) => {
                        return picker.hoverSelect(cardMouse, mouse, "images", card.index);
                    }
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton)
                            picker.requestDelete(card.entry);
                        else if (mouse.button === Qt.RightButton)
                            picker.copyItem(card.entry);
                        else
                            picker.openImage(card.entry);
                    }
                }

                // Pinned: a small pin at the top left, on a dark round so it shows on bright images
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 6
                    width: 20
                    height: 20
                    radius: 10
                    color: WalColors.withAlpha(WalColors.color0, 0.55)
                    opacity: card.entry.pinned === true && !card.selected ? 1 : 0
                    visible: opacity > 0.01

                    Text {
                        anchors.centerIn: parent
                        text: "󰐃"
                        font.family: picker.mono
                        font.pixelSize: 11
                        color: WalColors.color4
                    }

                    Behavior on opacity {
                        Smooth {
                            duration: 160
                        }

                    }

                }

                Row {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6
                    spacing: 4
                    opacity: card.selected && !card.flashing ? 1 : 0
                    visible: opacity > 0.01

                    IconButton {
                        glyph: "󰐃"
                        lit: card.entry.pinned === true
                        onClicked: ClipboardState.togglePin(card.entry)
                    }

                    IconButton {
                        glyph: "✕"
                        danger: true
                        onClicked: picker.requestDelete(card.entry)
                    }

                    Behavior on opacity {
                        Smooth {
                            duration: 160
                        }

                    }

                }

                transform: Translate {
                    y: (1 - card.enter) * 16
                }

                Behavior on scale {
                    Springy {
                    }

                }

                Behavior on opacity {
                    Smooth {
                        duration: 180
                    }

                }

            }

            Behavior on width {
                Smooth {
                    duration: 240
                }

            }

        }

    }

    // Wheel over the strip: own MouseArea above the ListView that only takes the wheel
    // (no keys, no hover -> clicks and hover go on to the cards below).
    // A WheelHandler in the ListView never arrived, a vertical wheel never moved the strip.
    // One scroll step = exactly one card, snapped to the card borders. Fine events
    // (high-resolution wheels, touchpad) are collected until a whole step is reached.
    MouseArea {
        property real pending: 0

        anchors.fill: strip
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            // Detect a touchpad by the scroll phase, not by pixelDelta or the device type: under
            // Wayland the mouse wheel also sends pixel values (-15 per notch) and Qt reports the mouse as
            // "TouchPad" (measured). Only real swiping has Begin/Update/End.
            const touchpad = wheel.phase !== Qt.NoScrollPhase;
            const v = touchpad ? wheel.pixelDelta : wheel.angleDelta;
            const d = Math.abs(v.x) > Math.abs(v.y) ? v.x : v.y;
            // One step = 120 (one notch) or 60 px of touchpad travel
            const unit = touchpad ? 60 : 120;
            if (d === 0)
                return;
            // Change of direction: discard what was collected
            if (pending !== 0 && Math.sign(pending) !== Math.sign(d))
                pending = 0;
            pending += d;
            const steps = Math.trunc(pending / unit);
            if (steps === 0)
                return;

            pending -= steps * unit;
            // Keep counting from the snapped target card (not from an intermediate position)
            const base = stripScroll.running ? stripScroll.to : strip.contentX;
            // To the next card border in scroll direction (steps > 0 = wheel up = to the left)
            const pos = (base + strip.leftMargin) / picker.cardStride;
            const first = steps < 0 ? Math.floor(pos + 0.02) : Math.ceil(pos - 0.02);
            picker.animateStripTo(-strip.leftMargin + (first - steps) * picker.cardStride);
            // Hover is the selection, but the cards only report hover on mouse movement:
            // select the card under the resting cursor once the scroll ends
            const target = stripScroll.running ? stripScroll.to : strip.contentX;
            const idx = strip.indexAt(wheel.x + target, wheel.y + strip.contentY);
            if (idx >= 0) {
                picker.zone = "images";
                picker.imageIndex = idx;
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

    NumberAnimation {
        id: stripScroll

        target: strip
        property: "contentX"
        duration: 340
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

}
