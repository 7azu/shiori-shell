import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the trash picker (TrashPicker.qml in this folder): list of trashed entries (rows, selection pill, transitions, wheel MouseArea as sibling of the ListView).
// State and logic stay in the core, reached via picker.
Item {
    id: listSection

    required property var picker
    property alias listView: list
    property alias listScrollAnimation: listScroll

    readonly property bool hasRows: picker.visibleEntries.length > 0 || picker.holdList

    width: parent.width
    height: hasRows ? 12 + Math.min((picker.holdList ? picker.heldRows : picker.visibleEntries.length) * picker.rowStride - picker.rowGap, picker.listMaxH) : 0
    visible: height > 0.5
    clip: true

    ListView {
        id: list

        y: 12
        width: parent.width
        height: Math.max(0, parent.height - 12)
        cacheBuffer: 400
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: listScroll.stop()

        Rectangle {
            parent: list.contentItem
            z: -1
            y: picker.currentIndex * picker.rowStride
            width: list.width
            height: picker.rowH
            radius: 16
            color: WalColors.withAlpha(picker.confirmId !== "" ? Theme.bad : WalColors.color4, 0.13)
            opacity: picker.visibleEntries.length > 0 ? 1 : 0

            Behavior on y {
                Springy {
                }

            }

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }

            }

            Behavior on opacity {
                Smooth {
                    duration: 160
                }

            }

        }

        model: ScriptModel {
            values: picker.visibleEntries
            objectProp: "id"
        }

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property var entry: modelData
            readonly property bool selected: picker.selectedId === entry.id && leaving === 0
            readonly property bool confirming: picker.confirmId === entry.id
            property real enter: 1
            property real leaving: 0

            width: list.width
            height: picker.rowStride

            Item {
                width: parent.width
                height: picker.rowH
                opacity: row.enter * (1 - row.leaving)
                scale: rowMouse.pressed ? 0.985 : 1 - 0.04 * row.leaving

                // A touch when leaving: accent color for restored, red for deleted. Subtle (before
                // 40 % and a full flash, that felt glaring); comes right away and goes with the row
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: WalColors.withAlpha(picker.removeKind === "restore" ? WalColors.color4 : Theme.bad, 0.2)
                    opacity: picker.removeKind === "filter" ? 0 : Math.min(1, row.leaving * 4)
                }

                Rectangle {
                    id: badge

                    anchors.left: parent.left
                    anchors.leftMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    width: 38
                    height: 38
                    radius: 12
                    color: row.selected ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.07)

                    Text {
                        anchors.centerIn: parent
                        text: picker.glyphFor(row.entry.kind)
                        font.family: picker.mono
                        font.pixelSize: 16
                        color: row.selected ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.55)

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.durations.fast
                            }

                        }

                    }

                    Loader {
                        anchors.fill: parent
                        active: row.entry.kind === "image" && row.entry.ext !== "svg"

                        sourceComponent: Item {
                            Image {
                                id: thumb

                                anchors.fill: parent
                                visible: false
                                source: "file://" + TrashState.filesDir + "/" + row.entry.id
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(76, 76)
                            }

                            Rectangle {
                                id: thumbMask

                                anchors.fill: parent
                                radius: 12
                                visible: false
                            }

                            OpacityMask {
                                anchors.fill: parent
                                source: thumb
                                maskSource: thumbMask
                                opacity: thumb.status === Image.Ready ? 1 : 0

                                Behavior on opacity {
                                    Smooth {
                                        duration: 320
                                    }

                                }

                            }

                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                Column {
                    anchors.left: badge.right
                    anchors.leftMargin: 12
                    anchors.right: rightArea.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: row.entry.name
                        font.family: picker.mono
                        font.pixelSize: 13
                        elide: Text.ElideMiddle
                        color: row.selected ? WalColors.color7 : WalColors.withAlpha(WalColors.color7, 0.78)

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.durations.fast
                            }

                        }

                    }

                    Text {
                        width: parent.width
                        text: row.entry.place + (row.entry.isDir ? "  ·  " + row.entry.count + (row.entry.count === 1 ? " file" : " files") : "")
                        font.family: picker.mono
                        font.pixelSize: 10
                        elide: Text.ElideLeft
                        color: WalColors.withAlpha(WalColors.color7, 0.38)
                    }

                }

                MouseArea {
                    id: rowMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: (mouse) => {
                        picker.hoverSelect(rowMouse, mouse, row.index);
                    }
                    onClicked: {
                        picker.select(row.index);
                        picker.searchInput.forceActiveFocus();
                    }
                }

                // Size and age make way for the actions as soon as the row is selected
                Item {
                    id: rightArea

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: row.confirming ? 186 : 118
                    height: 30

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        opacity: row.selected ? 0 : 1
                        visible: opacity > 0.01

                        Text {
                            text: picker.formatSize(row.entry.size)
                            font.family: picker.mono
                            font.pixelSize: 11
                            color: WalColors.withAlpha(WalColors.color7, 0.55)
                        }

                        Text {
                            width: 26
                            horizontalAlignment: Text.AlignRight
                            text: picker.formatAge(row.entry.ts)
                            font.family: picker.mono
                            font.pixelSize: 11
                            color: WalColors.withAlpha(WalColors.color7, 0.32)
                        }

                        transform: Translate {
                            x: row.selected ? -8 : 0

                            Behavior on x {
                                Smooth {
                                    duration: 200
                                }

                            }

                        }

                        Behavior on opacity {
                            Smooth {
                                duration: 140
                            }

                        }

                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        opacity: row.selected ? 1 : 0
                        visible: opacity > 0.01

                        ActionPill {
                            glyph: ""
                            label: "Restore"
                            showLabel: !row.confirming
                            visible: row.entry.origin !== ""
                            onClicked: picker.restore(row.entry)
                        }

                        ActionPill {
                            glyph: ""
                            label: "Delete forever"
                            showLabel: row.confirming
                            danger: true
                            armed: row.confirming
                            onClicked: picker.requestDelete(row.entry)
                        }

                        transform: Translate {
                            x: row.selected ? 0 : 10

                            Behavior on x {
                                Springy {
                                }

                            }

                        }

                        Behavior on opacity {
                            Smooth {
                                duration: 160
                            }

                        }

                    }

                    Behavior on width {
                        Springy {
                        }

                    }

                }

                transform: Translate {
                    x: row.leaving * (picker.removeKind === "restore" ? 56 : picker.removeKind === "delete" ? -56 : 0)
                    y: (1 - row.enter) * 14 + row.leaving * (picker.removeKind === "empty" ? 44 : picker.removeKind === "restore" ? -10 : 0)
                }

                Behavior on scale {
                    Springy {
                    }

                }

            }

        }

        populate: Transition {
            id: populateTransition

            SequentialAnimation {
                PropertyAction {
                    property: "enter"
                    value: 0
                }

                PauseAnimation {
                    duration: Math.min(Math.max(0, populateTransition.ViewTransition.index), 9) * 30 + 60
                }

                NumberAnimation {
                    property: "enter"
                    to: 1
                    duration: 460
                    easing.bezierCurve: picker.bezierOut
                }

            }

        }

        add: Transition {
            id: addTransition

            SequentialAnimation {
                PropertyAction {
                    property: "enter"
                    value: 0
                }

                PauseAnimation {
                    duration: picker.intro ? Math.min(Math.max(0, addTransition.ViewTransition.index), 9) * 30 + 60 : 0
                }

                NumberAnimation {
                    property: "enter"
                    to: 1
                    duration: 320
                    easing.bezierCurve: picker.bezierOut
                }

            }

        }

        remove: Transition {
            id: removeTransition

            SequentialAnimation {
                // When emptying, one row after the other falls into the bin from top to bottom
                PauseAnimation {
                    duration: picker.removeKind === "empty" ? Math.min(Math.max(0, removeTransition.ViewTransition.index - list.indexAt(0, list.contentY)), 8) * 42 : 0
                }

                // Swipe away: accelerating out (delete/restore), otherwise soft
                NumberAnimation {
                    property: "leaving"
                    to: 1
                    duration: picker.removeKind === "filter" ? 140 : picker.removeKind === "empty" ? 340 : 240
                    easing.bezierCurve: picker.removeKind === "delete" || picker.removeKind === "restore" ? Appearance.anim.curves.accelerate : [0.4, 0, 0.6, 1, 1, 1]
                }

            }

        }

        move: GlideTransition {
        }

        moveDisplaced: GlideTransition {
        }

        // The gap only closes when the row is almost gone: before, the next row moved up
        // right away and lay over the still visible one (texts on top of each other)
        removeDisplaced: GlideTransition {
            delay: picker.removeKind === "delete" || picker.removeKind === "restore" ? 220 : 0
        }

        addDisplaced: GlideTransition {
        }

        displaced: GlideTransition {
        }

    }

    // Mouse wheel: one notch = exactly one row (like the clipboard's image strip). Own
    // MouseArea that only takes the wheel, so clicks and hover arrive at the rows; a
    // WheelHandler with PointerDevice.Mouse never arrives with some mice. Touchpad: 60 px of travel = one
    // row, fine movement is collected.
    MouseArea {
        property real pending: 0

        anchors.fill: list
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
            // Wheel up (steps > 0) = list up
            picker.scrollRows(-steps);
            // Hover is the selection: select the row under the resting cursor after the scroll
            const target = listScroll.running ? listScroll.to : list.contentY;
            const idx = list.indexAt(wheel.x, wheel.y + target);
            if (idx >= 0)
                picker.select(idx);

        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        // Only as high as the empty margin below the text of the last row, otherwise it looks
        // cut off again
        height: 16
        opacity: list.contentY + list.height < picker.visibleEntries.length * picker.rowStride - picker.rowGap - 4 ? 1 : 0

        gradient: Gradient {
            GradientStop {
                position: 0
                color: WalColors.withAlpha(WalColors.color0, 0)
            }

            GradientStop {
                position: 1
                color: WalColors.withAlpha(WalColors.color0, 0.9)
            }

        }

        Behavior on opacity {
            Smooth {
                duration: 200
            }

        }

    }

    Behavior on height {
        Smooth {
        }

    }

    NumberAnimation {
        id: listScroll

        target: list
        property: "contentY"
        duration: Appearance.anim.durations.normal
        easing.bezierCurve: picker.bezierOut
    }

}
