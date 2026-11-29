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

// Part of the music picker (MusicPicker.qml in this folder): download view that replaces the grid (stage, stages, link queue).
// State and logic stay in the core, reached via picker.
Item {
    id: dlCard

    required property var picker

    readonly property string phase: MusicPickerState.dlPhase
    readonly property bool idle: phase === "idle"
    readonly property bool busy: phase === "busy"
    readonly property bool done: phase === "done"
    readonly property bool failed: phase === "error"
    readonly property string svc: picker.searchBar.svc
    readonly property string svcName: svc === "spotify" ? "Spotify" : (svc === "youtube" ? "YouTube Music" : (svc === "soundcloud" ? "SoundCloud" : ""))
    readonly property real prog: MusicPickerState.dlProgress
    readonly property int stage: MusicPickerState.dlStage
    readonly property color accent: failed ? WalColors.color1 : (done ? WalColors.color2 : WalColors.color4)
    readonly property var stageLabels: ["Search", "Download", "Convert", "Library"]
    readonly property bool hasCover: picker.resultPath !== "" && !!picker.coverCache[picker.resultPath]
    // 0..1: ring fill level (done = full)
    readonly property real ringTarget: done ? 1 : (prog >= 0 ? prog : 0)
    property real doneT: done ? 1 : 0
    property real flashT: 1

    anchors.top: picker.searchBar.bottom
    anchors.topMargin: 48
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(720, picker.gridArea.width)
    height: dlColumn.implicitHeight
    opacity: picker.addT * picker.tabIn
    visible: opacity > 0.01
    enabled: picker.addOpen
    onDoneChanged: {
        if (done)
            flashAnim.restart();

    }

    NumberAnimation {
        id: flashAnim

        target: dlCard
        property: "flashT"
        from: 0
        to: 1
        duration: 750
        easing.type: Easing.OutCubic
    }

    Column {
        id: dlColumn

        width: dlCard.width
        spacing: 14

        // ---- Stage: ring on the left, info on the right, equalizer subtly behind ----
        Rectangle {
            id: stage

            width: parent.width
            height: 176
            radius: 18
            color: WalColors.withAlpha(dlCard.accent, 0.05)
            border.width: 1
            border.color: WalColors.withAlpha(dlCard.accent, dlCard.busy ? 0.3 : 0.12)
            clip: true

            // Equalizer bars at the bottom: dance during download
            Row {
                id: eq

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                height: 70
                spacing: 4

                Repeater {
                    model: 36

                    delegate: Rectangle {
                        required property int index
                        // Pseudo-random but fixed properties per bar
                        readonly property real peak: 0.35 + 0.65 * ((index * 37 % 11) / 10)
                        readonly property int dur: 380 + (index * 53 % 7) * 70
                        property real level: 0

                        width: (eq.width - 35 * eq.spacing) / 36
                        anchors.bottom: parent.bottom
                        height: 4 + level * (eq.height - 8)
                        radius: width / 2
                        color: WalColors.withAlpha(dlCard.accent, 0.1 + 0.2 * level)

                        SequentialAnimation on level {
                            running: dlCard.busy && dlCard.visible
                            loops: Animation.Infinite
                            onRunningChanged: {
                                if (!running)
                                    level = 0;

                            }

                            NumberAnimation {
                                to: peak
                                duration: dur
                                easing.type: Easing.InOutSine
                            }

                            NumberAnimation {
                                to: 0.08
                                duration: dur
                                easing.type: Easing.InOutSine
                            }

                        }

                        Behavior on level {
                            enabled: !dlCard.busy

                            NumberAnimation {
                                duration: 400
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                }

            }

            // ---- Ring ----
            Item {
                id: ring

                readonly property real size: 124
                readonly property real thick: 6
                readonly property real r: size / 2 - thick / 2
                property real v: dlCard.ringTarget

                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.verticalCenter: parent.verticalCenter
                width: size
                height: size

                // Pulsing wave during download
                Rectangle {
                    id: pulse

                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: dlCard.accent
                    visible: dlCard.busy
                    opacity: 0

                    ParallelAnimation {
                        running: dlCard.busy && dlCard.visible
                        loops: Animation.Infinite

                        NumberAnimation {
                            target: pulse
                            property: "scale"
                            from: 1
                            to: 1.38
                            duration: 1500
                            easing.type: Easing.OutCubic
                        }

                        NumberAnimation {
                            target: pulse
                            property: "opacity"
                            from: 0.5
                            to: 0
                            duration: 1500
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                // One-shot flash on completion
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 3
                    border.color: WalColors.color2
                    opacity: (1 - dlCard.flashT) * 0.7
                    scale: 1 + 0.6 * dlCard.flashT
                    visible: dlCard.flashT < 1
                }

                // Track
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: WalColors.withAlpha(dlCard.accent, 0.06)
                    border.width: ring.thick
                    border.color: WalColors.withAlpha(WalColors.color7, 0.08)
                }

                // Determinate progress
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: dlCard.done || (dlCard.busy && dlCard.prog >= 0)

                    ShapePath {
                        strokeColor: dlCard.accent
                        strokeWidth: ring.thick
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: ring.size / 2
                            centerY: ring.size / 2
                            radiusX: ring.r
                            radiusY: ring.r
                            startAngle: -90
                            sweepAngle: Math.max(0.5, Math.min(359.9, 360 * ring.v))
                        }

                    }

                }

                // Indeterminate progress: rotating arc
                Item {
                    id: spinner

                    anchors.fill: parent
                    visible: dlCard.busy && dlCard.prog < 0

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: dlCard.accent
                            strokeWidth: ring.thick
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: ring.size / 2
                                centerY: ring.size / 2
                                radiusX: ring.r
                                radiusY: ring.r
                                startAngle: -90
                                sweepAngle: 110
                            }

                        }

                    }

                    NumberAnimation on rotation {
                        running: spinner.visible && dlCard.visible
                        from: 0
                        to: 360
                        duration: 1100
                        loops: Animation.Infinite
                    }

                }

                // Core: cover (done), percent (download) or icon
                Item {
                    id: core

                    anchors.centerIn: parent
                    width: ring.size - 26
                    height: width

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        opacity: dlCard.done && resultCover.status === Image.Ready ? dlCard.doneT : 0
                        scale: 0.7 + 0.3 * dlCard.doneT
                        visible: opacity > 0.01

                        Image {
                            id: resultCover

                            anchors.fill: parent
                            source: dlCard.hasCover ? "file://" + picker.coverCache[picker.resultPath] : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(160, 160)
                        }

                    }

                    // Icon / percent
                    Text {
                        id: coreText

                        readonly property bool showCheck: dlCard.done && resultCover.status !== Image.Ready

                        anchors.centerIn: parent
                        visible: !(dlCard.done && resultCover.status === Image.Ready)
                        // Done without a cover: instead of a check mark a sparkle fires at the bottom (coreStar, visual language)
                        text: dlCard.failed ? "󰀦" : (showCheck ? "" : (dlCard.busy && dlCard.prog >= 0 ? Math.round(dlCard.prog * 100) + "%" : "󰇚"))
                        font.family: Theme.font
                        font.pixelSize: (dlCard.busy && dlCard.prog >= 0) ? 26 : 40
                        font.bold: true
                        color: dlCard.accent
                        scale: showCheck ? 0.4 + 0.6 * dlCard.doneT : 1
                        opacity: dlCard.idle && dlCard.svc === "" ? 0.45 : 1

                        // Gentle floating when idle or searching
                        SequentialAnimation on anchors.verticalCenterOffset {
                            running: (dlCard.idle || (dlCard.busy && dlCard.prog < 0)) && dlCard.visible
                            loops: Animation.Infinite

                            NumberAnimation {
                                to: 4
                                duration: 900
                                easing.type: Easing.InOutSine
                            }

                            NumberAnimation {
                                to: -4
                                duration: 900
                                easing.type: Easing.InOutSine
                            }

                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }

                        }

                    }

                }

                // Done without a cover: star birth in the middle of the ring (instead of a check mark)
                StarBurst {
                    anchors.centerIn: parent
                    size: 15
                    color: dlCard.accent
                    glowColor: dlCard.accent
                    active: dlCard.done && resultCover.status !== Image.Ready
                    visible: active
                }

                // Checkmark badge when a cover is in the core
                Rectangle {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: 32
                    height: 32
                    radius: height / 2
                    color: WalColors.color2
                    border.width: 3
                    border.color: WalColors.color0
                    scale: (dlCard.done && resultCover.status === Image.Ready) ? dlCard.doneT : 0
                    visible: scale > 0.01

                    // Sparkle instead of a check mark (fires when the badge appears)
                    StarBurst {
                        anchors.centerIn: parent
                        size: 6
                        color: WalColors.color0
                        glowColor: WalColors.color0
                        active: dlCard.done && resultCover.status === Image.Ready
                    }

                }

                Behavior on v {
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutCubic
                    }

                }

            }

            Column {
                id: texts

                anchors.left: ring.right
                anchors.leftMargin: 26
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: 16
                    font.bold: true
                    color: dlCard.failed ? WalColors.color1 : WalColors.color7
                    text: dlCard.busy ? MusicPickerState.dlStatus : (dlCard.done ? (MusicPickerState.dlName || "Done") : (dlCard.failed ? "That didn't work" : (dlCard.svc === "" ? "Add a song" : dlCard.svcName + " song detected")))
                }

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: WalColors.withAlpha(WalColors.color7, 0.5)
                    text: dlCard.busy ? (dlCard.prog >= 0 ? Math.round(dlCard.prog * 100) + " % · saving as mp3" : "One moment …") : (dlCard.done ? "Added to library" : (dlCard.failed ? MusicPickerState.dlError : (dlCard.svc === "" ? "Paste a Spotify, SoundCloud or YouTube link above" : "Ready to download as mp3")))
                }

                Item {
                    width: 1
                    height: 10
                }

                // ---- Stage indicator ----
                Item {
                    id: stepper

                    readonly property real colW: width / 4

                    width: parent.width
                    height: 42
                    // When idle, faint as a preview of the steps (fills the area, nothing jumps at the start)
                    opacity: (dlCard.busy || dlCard.done) ? 1 : 0.4

                    // Connector line
                    Rectangle {
                        x: stepper.colW / 2
                        y: 6
                        width: stepper.width - stepper.colW
                        height: 2
                        radius: 1
                        color: WalColors.withAlpha(WalColors.color7, 0.1)
                    }

                    Rectangle {
                        x: stepper.colW / 2
                        y: 6
                        width: (stepper.width - stepper.colW) * Math.min(1, dlCard.stage / 3)
                        height: 2
                        radius: 1
                        color: dlCard.accent

                        Behavior on width {
                            NumberAnimation {
                                duration: 450
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                    Repeater {
                        model: 4

                        delegate: Item {
                            id: step

                            required property int index
                            readonly property bool complete: dlCard.stage > index || dlCard.done
                            readonly property bool current: dlCard.busy && dlCard.stage === index

                            x: index * stepper.colW
                            width: stepper.colW
                            height: stepper.height

                            Rectangle {
                                id: dot

                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 0
                                width: 14
                                height: 14
                                radius: height / 2
                                color: step.complete ? dlCard.accent : WalColors.color0
                                border.width: 2
                                border.color: (step.complete || step.current) ? dlCard.accent : WalColors.withAlpha(WalColors.color7, 0.2)
                                scale: step.current ? 1.2 : 1

                                Text {
                                    anchors.centerIn: parent
                                    visible: step.complete
                                    text: "󰄬"
                                    font.family: Theme.font
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: WalColors.color0
                                }

                                // Active stage pulses
                                SequentialAnimation on opacity {
                                    running: step.current && dlCard.visible
                                    loops: Animation.Infinite

                                    NumberAnimation {
                                        to: 0.45
                                        duration: 520
                                        easing.type: Easing.InOutSine
                                    }

                                    NumberAnimation {
                                        to: 1
                                        duration: 520
                                        easing.type: Easing.InOutSine
                                    }

                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 250
                                    }

                                }

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: 260
                                        easing.type: Easing.OutBack
                                        easing.overshoot: 2
                                    }

                                }

                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: dot.bottom
                                anchors.topMargin: 6
                                text: dlCard.stageLabels[step.index]
                                font.family: Theme.font
                                font.pixelSize: 10
                                font.bold: step.current
                                color: (step.complete || step.current) ? WalColors.color7 : WalColors.withAlpha(WalColors.color7, 0.35)
                            }

                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 250
                        }

                    }

                }

                // ---- Buttons ----
                Row {
                    id: buttons

                    spacing: 10

                    DlButton {
                        label: dlCard.done ? "Play" : (dlCard.failed ? "Retry" : "Download")
                        primary: true
                        accent: dlCard.accent
                        active: dlCard.done ? picker.resultPath !== "" : (dlCard.failed || dlCard.svc !== "")
                        visible: !dlCard.busy
                        onClicked: {
                            if (dlCard.done)
                                picker.playSong(picker.resultPath);
                            else
                                picker.submitLink();
                        }
                    }

                    DlButton {
                        label: dlCard.busy ? "In background" : (dlCard.done ? "Another" : "Back")
                        visible: !dlCard.idle
                        onClicked: {
                            if (dlCard.busy)
                                picker.closeAdd();
                            else if (dlCard.done)
                                picker.another(true);
                            else
                                picker.another(false);
                        }
                    }

                }

            }

            Behavior on border.color {
                ColorAnimation {
                    duration: 250
                }

            }

        }

        // ---- Queue: links that come after the running download ----
        Column {
            width: parent.width
            spacing: 6
            visible: MusicPickerState.dlQueue.length > 0

            Text {
                leftPadding: 6
                text: "UP NEXT  ·  " + MusicPickerState.dlQueue.length
                font.family: Theme.font
                font.pixelSize: Theme.sizeMicro
                font.bold: true
                font.letterSpacing: Theme.microSpacing
                color: WalColors.withAlpha(WalColors.color7, 0.45)
            }

            Repeater {
                model: MusicPickerState.dlQueue

                delegate: Rectangle {
                    id: qRow

                    required property string modelData
                    required property int index
                    readonly property string svc: MusicPickerState.serviceOf(modelData)

                    width: dlColumn.width
                    height: 40
                    radius: 14
                    color: WalColors.withAlpha(WalColors.color7, qHover.hovered ? 0.07 : 0.04)

                    HoverHandler {
                        id: qHover
                    }

                    Text {
                        id: qIcon

                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: qRow.svc === "spotify" ? "󰓇" : (qRow.svc === "youtube" ? "󰗃" : (qRow.svc === "soundcloud" ? "󰓀" : "󰌷"))
                        font.family: Theme.font
                        font.pixelSize: 15
                        color: WalColors.withAlpha(WalColors.color4, 0.8)
                    }

                    Text {
                        anchors.left: qIcon.right
                        anchors.leftMargin: 12
                        anchors.right: qRemove.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideMiddle
                        text: qRow.modelData.replace(/^https?:\/\/(www\.)?/, "")
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: WalColors.withAlpha(WalColors.color7, 0.65)
                    }

                    // Remove from the queue
                    Rectangle {
                        id: qRemove

                        anchors.right: parent.right
                        anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 22
                        radius: height / 2
                        color: WalColors.withAlpha(WalColors.color1, qRemoveMouse.containsMouse ? 0.3 : 0.1)
                        opacity: qHover.hovered ? 1 : 0

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 9
                            color: qRemoveMouse.containsMouse ? WalColors.color1 : WalColors.withAlpha(WalColors.color7, 0.6)
                        }

                        MouseArea {
                            id: qRemoveMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const q = MusicPickerState.dlQueue.slice();
                                q.splice(qRow.index, 1);
                                MusicPickerState.dlQueue = q;
                                picker.linkInput.forceActiveFocus();
                            }
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                            }

                        }

                    }

                }

            }

        }

    }

    // Glides in slightly from below when switching (like the wallhaven tiles)
    transform: Translate {
        y: (1 - picker.addT) * 24
    }

}
