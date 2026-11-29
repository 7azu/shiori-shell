import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Part of the task manager (AppPicker.qml in this folder): the app/process list (rows, selection pill, wheel).
// State and logic stay in the core, reached via picker.
Item {
    id: listSection

    required property var picker
    property alias listView: list

    width: parent.width
    height: picker.showList ? 14 + Math.min(picker.listTotal, picker.listMaxH) : 0
    opacity: picker.showList ? 1 : 0
    visible: height > 0.5
    clip: true

    ListView {
        id: list

        y: 14
        width: parent.width
        height: Math.max(0, listSection.height - 14)
        spacing: picker.rowGap
        clip: true
        snapMode: ListView.SnapToItem
        boundsBehavior: Flickable.StopAtBounds
        model: picker.listApps
        currentIndex: picker.listIndex
        cacheBuffer: 400
        highlightFollowsCurrentItem: false
        onMovementStarted: picker.listScroll.stop()

        // Single selection pill that slides to current row via spring.
        highlight: Rectangle {
            y: list.originY + picker.listIndex * picker.rowStride
            width: list.width
            height: picker.rowH
            radius: 16
            color: WalColors.withAlpha(WalColors.color4, 0.13)
            opacity: picker.zone === "list" ? 1 : 0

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
            readonly property var app: modelData
            readonly property bool selected: picker.zone === "list" && picker.listIndex === index
            readonly property bool dying: picker.dyingId === app.id
            readonly property bool isActive: app.t ? app.t.activated : false
            readonly property bool canClose: !picker.control.isProtected(app)
            readonly property real mem: picker.memOf(app.memKey, picker.memMap)
            readonly property real memRatio: Math.min(1, mem / picker.maxMem)
            readonly property bool cpuView: picker.sortMode === "cpu"
            readonly property real cpu: picker.memOf(app.memKey, picker.cpuMap)
            readonly property real barRatio: cpuView ? Math.min(1, cpu / picker.maxCpu) : memRatio
            property real enter: 1

            width: list.width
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

                // App badge with icon + "active window" dot
                Rectangle {
                    id: badge

                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 11
                    color: row.selected ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.07)

                    Image {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        visible: row.app.icon !== ""
                        source: row.app.icon
                        sourceSize.width: 48
                        sourceSize.height: 48
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: row.app.icon === ""
                        text: row.app.name.length > 0 ? row.app.name.charAt(0).toUpperCase() : "?"
                        font.family: picker.mono
                        font.pixelSize: 14
                        font.bold: true
                        color: row.selected ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.55)
                    }

                    Rectangle {
                        x: parent.width - width + 2
                        y: parent.height - height + 2
                        width: 10
                        height: 10
                        radius: height / 2
                        color: WalColors.color4
                        border.width: 2
                        border.color: WalColors.color0
                        visible: row.isActive
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                // Name + window title (for background processes: number of processes)
                Column {
                    anchors.left: badge.right
                    anchors.leftMargin: 12
                    anchors.right: rightArea.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: row.app.name
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: picker.mono
                        font.pixelSize: 13
                        font.bold: true
                        color: (row.selected || row.isActive) ? WalColors.color7 : WalColors.withAlpha(WalColors.color7, 0.72)

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.durations.fast
                            }

                        }

                    }

                    Text {
                        width: parent.width
                        text: row.app.isWindow ? row.app.title : picker.control.groupLabel(row.app)
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: picker.mono
                        font.pixelSize: 10
                        color: WalColors.withAlpha(WalColors.color7, 0.45)
                    }

                }

                // CPU/RAM bars (RAM relative to the biggest app in the list, CPU at least 10 %)
                Rectangle {
                    x: 12 + 34 + 12
                    y: picker.rowH - 7
                    width: Math.max(2, (rowBody.width - 12 - 34 - 12 - 12) * row.barRatio)
                    height: 2
                    radius: 1
                    color: row.cpuView ? picker.fmt.cpuBarColor(row.cpu) : picker.fmt.memBarColor(row.mem)
                    visible: row.cpuView ? row.cpu >= 0.05 : row.mem > 0

                    Behavior on width {
                        Smooth {
                            duration: Appearance.anim.durations.slow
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
                        return picker.hoverSelect(rowMouse, mouse, "list", row.index);
                    }
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton) {
                            picker.requestClose(row.app, false);
                        } else if (row.app.isWindow) {
                            picker.control.focusWindow(row.app.t);
                            PickerManager.close();
                        }
                    }
                }

                Row {
                    id: rightArea

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    // Workspace chip (background processes: "background")
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: 18
                        width: wsChipText.implicitWidth + 14
                        radius: height / 2
                        color: WalColors.withAlpha(WalColors.color7, 0.07)

                        Text {
                            id: wsChipText

                            anchors.centerIn: parent
                            text: !row.app.isWindow ? "background" : ((row.app.ws > 0 ? "WS " + row.app.ws : (row.app.ws === 0 ? "WS ?" : "special")) + (row.app.floating ? " · float" : ""))
                            font.family: picker.mono
                            font.pixelSize: 9
                            color: WalColors.withAlpha(WalColors.color7, 0.55)
                        }

                    }

                    // CPU (in the CPU tab) or memory; before the second measurement there are no CPU values yet
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 58
                        horizontalAlignment: Text.AlignRight
                        text: row.cpuView ? (picker.cpuReady ? picker.fmt.fmtCpu(row.cpu) : "–") : (row.mem > 0 ? picker.fmt.fmtMem(row.mem) : "–")
                        font.family: picker.mono
                        font.pixelSize: 11
                        color: row.cpuView ? picker.fmt.cpuColor(row.cpu) : picker.fmt.memColor(row.mem)

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }

                        }

                    }

                    // Always keeps its place in the row, only fades: hidden (visible: false) the Row closed
                    // the gap, so the text jumped aside under the pointer and back, row after row while
                    // scrolling (hover is the selection)
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        glyph: "✕"
                        danger: true
                        opacity: (row.selected && row.canClose) ? 1 : 0
                        enabled: row.selected && row.canClose
                        onClicked: picker.requestClose(row.app, shiftHeld)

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

    // Wheel: one notch = exactly one row (like the clipboard picker). Before, a WheelHandler
    // with PointerDevice.Mouse in the ListView: the wheel never arrived there, the ListView scrolled
    // itself with momentum and SnapToItem pulled it back afterwards (visible overshoot).
    // Sibling instead of child: children of a Flickable end up in the contentItem.
    MouseArea {
        property real pending: 0

        anchors.fill: list
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            // Touchpad by scroll phase: the mouse wheel also sends pixel values under Wayland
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
            const base = picker.listScroll.running ? picker.listScroll.to : list.contentY;
            const firstRow = Math.round((base - list.originY) / picker.rowStride);
            picker.animateListTo(list.originY + (firstRow - steps) * picker.rowStride);
            // Hover is the selection, but the rows only report hover on mouse movement:
            // select the row that will be under the resting cursor once the scroll ends
            const target = picker.listScroll.running ? picker.listScroll.to : list.contentY;
            const pos = wheel.y + target - list.originY;
            const idx = Math.floor(pos / picker.rowStride);
            if (idx >= 0 && idx < picker.listApps.length && pos - idx * picker.rowStride < picker.rowH) {
                picker.zone = "list";
                picker.selectList(idx);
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
