import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the clipboard picker (ClipboardPicker.qml in this folder): text list (rows, selection pill, wheel MouseArea as sibling of the ListView).
// State and logic stay in the core, reached via picker.
Item {
    id: textSection

    required property var picker
    property alias textListView: textList
    property alias listScrollAnimation: listScroll

    width: parent.width
    height: picker.showTexts ? 14 + Math.min(picker.textTotal, picker.listMaxH) : 0
    opacity: picker.showTexts ? 1 : 0
    visible: height > 0.5
    clip: true

    ListView {
        id: textList

        y: 14
        width: parent.width
        height: Math.max(0, textSection.height - 14)
        spacing: picker.rowGap
        clip: true
        snapMode: ListView.SnapToItem
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: picker.textIndex
        cacheBuffer: 400
        highlightFollowsCurrentItem: false
        onMovementStarted: listScroll.stop()

        model: ScriptModel {
            values: picker.allTexts
            objectProp: "id"
        }

        // Single selection pill that slides to current row via spring.
        highlight: Rectangle {
            y: textList.originY + picker.textIndex * picker.rowStride
            width: textList.width
            height: picker.rowH
            radius: 16
            color: WalColors.withAlpha(WalColors.color4, 0.13)
            opacity: picker.zone === "text" ? 1 : 0

            Behavior on y {
                Springy {
                }

            }

            Behavior on opacity {
                Smooth {
                    duration: 160
                }

            }

        }

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property var entry: modelData
            readonly property bool selected: picker.zone === "text" && picker.textIndex === index
            readonly property bool dying: picker.dyingId === entry.id
            readonly property bool flashing: picker.flashId === entry.id
            // 0..1: copy flash. Fast on, soft off (before: gone after 0.9 s in 0.14 s).
            // Started imperatively: a Behavior with changing duration/curve still took the old one at start
            property real flashK: 0

            onFlashingChanged: {
                rowFlash.stop();
                rowFlash.to = flashing ? 1 : 0;
                rowFlash.duration = flashing ? 120 : 750;
                rowFlash.easing.type = flashing ? Easing.OutCubic : Easing.InOutSine;
                rowFlash.start();
            }

            NumberAnimation {
                id: rowFlash

                target: row
                property: "flashK"
            }
            property real enter: 1

            width: textList.width
            height: dying ? 0 : picker.rowH
            opacity: enter
            clip: dying
            Component.onCompleted: {
                if (picker.intro) {
                    enter = 0;
                    rowEnter.start();
                }
            }

            SequentialAnimation {
                id: rowEnter

                PauseAnimation {
                    duration: Math.min(Math.max(0, row.index), 9) * 30 + 60
                }

                NumberAnimation {
                    target: row
                    property: "enter"
                    to: 1
                    duration: 460
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            Item {
                id: rowBody

                width: parent.width
                height: picker.rowH
                opacity: row.dying ? 0 : 1
                scale: rowMouse.pressed ? 0.985 : 1

                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: WalColors.withAlpha(WalColors.color4, 0.3)
                    opacity: row.flashK
                    visible: opacity > 0.01

                }

                // Type badge: color swatch, link, or text
                Rectangle {
                    id: badge

                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 11
                    color: row.selected ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.07)

                    Rectangle {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        radius: 6
                        visible: row.entry.kind === "color"
                        color: row.entry.kind === "color" ? row.entry.label : "transparent"
                        border.width: 1
                        border.color: WalColors.withAlpha(WalColors.color7, 0.25)
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: row.entry.kind !== "color"
                        text: row.entry.kind === "url" ? "//" : "Aa"
                        font.family: picker.mono
                        font.pixelSize: 12
                        font.bold: true
                        color: row.selected ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.5)

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.durations.fast
                            }

                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                Text {
                    anchors.left: badge.right
                    anchors.leftMargin: 12
                    anchors.right: rightArea.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.entry.label
                    font.family: picker.mono
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    wrapMode: Text.NoWrap
                    color: row.selected ? WalColors.color7 : WalColors.withAlpha(WalColors.color7, 0.72)

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                MouseArea {
                    id: rowMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onPositionChanged: (mouse) => {
                        return picker.hoverSelect(rowMouse, mouse, "text", row.index);
                    }
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton)
                            picker.requestDelete(row.entry);
                        else
                            picker.copyItem(row.entry);
                    }
                }

                Row {
                    id: rightArea

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    // Copy confirmation: a small star fires before "Copied" (as with the images)
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        // fades with the flash
                        opacity: row.flashK
                        visible: opacity > 0.01
                        // Room for the horizontal ray of the star (reaches beyond its width)
                        spacing: 9

                        StarBurst {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 4.5
                            active: row.flashing
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Copied"
                            font.family: picker.mono
                            font.pixelSize: 11
                            font.bold: true
                            color: WalColors.color4
                        }

                    }

                    // Pinned: a small pin in the accent, always there; on the selected row
                    // it becomes the button that unpins
                    PinButton {
                        anchors.verticalCenter: parent.verticalCenter
                        pinned: row.entry.pinned === true
                        active: row.selected && !row.flashing
                        onClicked: ClipboardState.togglePin(row.entry)
                    }

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        glyph: "✕"
                        danger: true
                        opacity: row.selected && !row.flashing ? 1 : 0
                        visible: opacity > 0.01
                        onClicked: picker.requestDelete(row.entry)

                        Behavior on opacity {
                            Smooth {
                                duration: 160
                            }

                        }

                    }

                }

                transform: Translate {
                    y: (1 - row.enter) * 12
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

            Behavior on height {
                Smooth {
                    duration: 220
                }

            }

        }

    }

    // Wheel over the text list: one notch = exactly one row (like the image strip and the trash).
    // Before, a WheelHandler with PointerDevice.Mouse: it never arrives with some mice, then
    // the ListView scrolled itself with momentum (~73 px) and SnapToItem pulled it back to the
    // row afterwards (visible back and forth). Sibling instead of child of the
    // ListView: children of a Flickable end up in the contentItem and would scroll along.
    MouseArea {
        property real pending: 0

        anchors.fill: textList
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            // Detect a touchpad by the scroll phase: the mouse wheel also sends pixel values here
            const touchpad = wheel.phase !== Qt.NoScrollPhase;
            const d = touchpad ? wheel.pixelDelta.y : wheel.angleDelta.y;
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
            // Keep counting from the running target, not from an intermediate position
            const base = listScroll.running ? listScroll.to : textList.contentY;
            const firstRow = Math.round((base - textList.originY) / picker.rowStride);
            picker.animateListTo(textList.originY + (firstRow - steps) * picker.rowStride);
            // Hover is the selection: select the row under the resting cursor after the scroll
            const target = listScroll.running ? listScroll.to : textList.contentY;
            const idx = textList.indexAt(wheel.x, wheel.y + target);
            if (idx >= 0) {
                picker.zone = "text";
                picker.textIndex = idx;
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
        id: listScroll

        target: textList
        property: "contentY"
        duration: Appearance.anim.durations.normal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

}
