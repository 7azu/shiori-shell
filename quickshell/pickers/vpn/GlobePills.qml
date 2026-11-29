import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): server pills left/right with their lines to the dots.
// State and logic stay in the core, reached via globe.
Repeater {
    required property var globe

    model: ScriptModel {
        values: globe.layout.pills.slice(0, globe.built)
    }

    delegate: Item {
        id: call

        required property string modelData
        readonly property var node: globe.layout.map[modelData] ?? null
        readonly property bool ok: node !== null && node.side !== 0
        readonly property int side: ok ? node.side : -1
        readonly property bool isSelected: globe.selectedName === modelData
        readonly property bool isActive: globe.activeName === modelData
        readonly property bool hasDot: ok && node.geo
        readonly property bool switching: VpnPickerState.busy && (VpnPickerState.pendingFrom === modelData || VpnPickerState.pendingTo === modelData)
        readonly property vector3d pos: hasDot ? globe.project(node.lat, node.lon) : Qt.vector3d(0, 0, 0)
        readonly property real targetDy: ok ? globe.rowY(node.row, node.rows) : 0
        // The row glides to its new place when filtering (not when created)
        property real dy: targetDy
        property bool ready: false
        // Anchor point of the line at the pill (inner edge, middle)
        readonly property real ax: globe.cx + side * globe.arcX(dy)
        readonly property real dockY: globe.cy + dy
        readonly property bool dockColumn: ok && globe.dockEntry !== null
            && globe.dockEntry.side === side
        readonly property real dockDistance: dockColumn ? node.row - globe.dockEntry.row : 0
        // Constant target value on the whole row; neighbors grow along softly.
        readonly property real dockWeight: dockColumn ? Math.exp(-dockDistance * dockDistance / 0.98) : 0
        property real magnify: dockWeight
        property real dockShift: dockColumn ? Math.sign(dockDistance) * 2 * (1 - dockWeight) : 0
        readonly property real ay: dockY + dockShift

        Behavior on magnify {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
        Behavior on dockShift {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
        readonly property real px: globe.cx + pos.x
        // Line start: on the left the content (flag, name, check mark) ends before the edge of the invisible pill,
        // there the line begins, otherwise it would hang in the void with a gap. With a selection background (hot)
        // the start glides to the edge of the background. On the right the flag sits at the edge, there it stays ax.
        readonly property real contentEdge: side < 0
            ? ax - globe.pillW + (activeMark.active || activeMark.busy ? activeMark.x + activeMark.width : label.x + label.width) + 6
            : ax
        readonly property real lineX: contentEdge + (ax - contentEdge) * hot
        readonly property real py: globe.cy + pos.y
        property real hot: isSelected ? 1 : 0
        property real press: pillMouse.pressed ? 1 : 0
        // Pills glide in one after another from outside (from top to bottom), each softly on its own
        readonly property real shownRaw: Math.max(0, Math.min(1, (globe.introT - 0.1 - (ok ? node.row : 0) * 0.022) / 0.26))
        readonly property real shown: shownRaw * shownRaw * (3 - 2 * shownRaw)
        // Lines only when the camera has almost arrived: before, their ends would sweep over
        // the globe with the approach
        readonly property real lineRaw: Math.max(0, Math.min(1, (globe.introT - 0.66) / 0.3))
        readonly property real lineShown: lineRaw * lineRaw * (3 - 2 * lineRaw)
        // A line only for the selection (= hover) and the active connection: all 22 at once ran together
        // into a net over central Europe, the important line got lost in it
        property real lineK: isSelected || isActive || switching ? 1 : 0
        // Flag and extra line full only on selection/connection; otherwise the flag desaturated, the line gone
        property real focusK: isSelected || isActive || switching ? 1 : 0

        Behavior on lineK {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        Behavior on focusK {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        anchors.fill: parent
        visible: ok
        z: isSelected ? 2 : 1
        Component.onCompleted: ready = true

        Shape {
            anchors.fill: parent
            visible: call.hasDot && call.lineK > 0.001
            // Behind the horizon: no line (otherwise they all run together at the edge)
            opacity: call.lineShown * call.pos.z * call.lineK
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 1.2 + 0.8 * call.hot
                strokeColor: call.isActive ? WalColors.withAlpha(Theme.good, 0.45 + 0.45 * call.hot) : Qt.tint(WalColors.withAlpha(WalColors.color7, 0.24), WalColors.withAlpha(WalColors.color4, call.hot))
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: call.lineX
                startY: call.ay

                PathCubic {
                    x: call.px
                    y: call.py
                    control1X: call.lineX - call.side * Math.abs(call.px - call.lineX) * 0.5
                    control1Y: call.ay
                    control2X: call.px + call.side * Math.abs(call.px - call.lineX) * 0.3
                    control2Y: call.py
                }

            }

        }

        // No effect geometry per country when opening. Only the new target
        // loads the tail; after the last pulse it is released again.
        Loader {
            id: connectionEnergy
            readonly property bool requested: VpnPickerState.busy && VpnPickerState.pendingTo === call.modelData
            readonly property real arrival: item ? item.arrival : 0
            readonly property real arrivalProgress: item ? item.arrivalProgress : 0
            readonly property color tone: call.isActive && !call.switching ? Theme.good : WalColors.color4
            property bool retained: false
            function releaseWhenFinished() {
                if (!requested && (!item || !item.playing))
                    retained = false;
            }
            onRequestedChanged: {
                if (requested)
                    retained = true;
                else
                    Qt.callLater(releaseWhenFinished);
            }
            onLoaded: retained = true
            onVisibleChanged: {
                if (!visible)
                    retained = false;
            }
            anchors.fill: parent
            visible: call.hasDot && call.pos.z > 0.01 && call.lineShown > 0.01
            active: visible && (requested || retained)
            opacity: call.lineShown * call.pos.z
            Connections {
                target: connectionEnergy.item
                function onPlayingChanged() {
                    Qt.callLater(connectionEnergy.releaseWhenFinished);
                }
            }
            sourceComponent: ConnectionEnergy {
                busy: connectionEnergy.requested
                allowed: !VpnPickerState.busy || VpnPickerState.pendingTo === call.modelData
                tone: connectionEnergy.tone
                // From the location on the globe to the line connection at the tile.
                startPoint: Qt.point(call.px, call.py)
                control1: Qt.point(call.px + call.side * Math.abs(call.px - call.lineX) * 0.3, call.py)
                control2: Qt.point(call.lineX - call.side * Math.abs(call.px - call.lineX) * 0.5, call.ay)
                endPoint: Qt.point(call.lineX, call.ay)
            }
        }

        Rectangle {
            id: pill

            x: call.side < 0 ? call.ax - width : call.ax
            y: call.ay - height / 2
            width: globe.pillW
            height: globe.pillH
            radius: height / 2
            // No frame, no box: outlined buttons looked glued onto space (like the Bluetooth devices
            // before). Only the selection gets a touch of background; the connection shows text + check mark
            color: WalColors.withAlpha(WalColors.color4, 0.13 * call.hot)
            opacity: call.shown * (call.hasDot && call.pos.z <= 0 ? 0.55 + 0.45 * call.hot : 1)
            scale: 1 + 0.045 * call.magnify - 0.012 * call.press
            transformOrigin: call.side < 0 ? Item.Right : Item.Left

            transform: Translate {
                x: call.side * (1 - call.shown) * 22
            }

            Loader {
                anchors.fill: parent
                active: connectionEnergy.item !== null
                sourceComponent: Item {
                    // The arrival only plays on the new target: a bright edge pulse
                    // and a wider, short shine from the connection to the outer edge.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -7 * connectionEnergy.arrivalProgress
                        radius: pill.radius + 7 * connectionEnergy.arrivalProgress
                        color: "transparent"
                        border.width: 1.5
                        border.color: connectionEnergy.tone
                        opacity: connectionEnergy.arrival * 0.85
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: pill.radius
                        color: "transparent"
                        border.width: 2
                        border.color: Qt.lighter(connectionEnergy.tone, 1.35)
                        opacity: connectionEnergy.arrival * 0.75
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: pill.radius
                        color: "transparent"
                        visible: connectionEnergy.arrival > 0.001
                        Rectangle {
                            width: 85
                            height: parent.height
                            x: call.side > 0
                                ? -width + (parent.width + width) * connectionEnergy.arrivalProgress
                                : parent.width - (parent.width + width) * connectionEnergy.arrivalProgress
                            opacity: connectionEnergy.arrival * 0.28
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 0.5; color: Qt.lighter(connectionEnergy.tone, 1.4) }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                    }
                }
            }

            // Round flag (drawn twice as big and scaled down: smooth rounding)
            Item {
                id: flag

                anchors.left: parent.left
                anchors.leftMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                layer.enabled: true
                layer.smooth: true
                layer.mipmap: true
                layer.textureSize: Qt.size(width * 2, height * 2)
                // Colorful flags were the only saturated thing in the scene: gray when idle (half desaturated they looked
                // dirty brown), on selection/connection the color fades in
                layer.effect: MultiEffect {
                    saturation: -(1 - call.focusK)
                }
                opacity: 0.6 + 0.4 * call.focusK

                ClippingRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: WalColors.withAlpha(WalColors.color7, 0.1)

                    Image {
                        id: flagImg

                        anchors.fill: parent
                        source: call.ok && call.node.code !== "" ? "../../resources/flags/" + call.node.code + ".svg" : ""
                        sourceSize: Qt.size(70, 52)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: flagImg.status !== Image.Ready
                        text: call.ok && call.node.code !== "" ? call.node.code.toUpperCase() : globe.icShield
                        font.family: Theme.font
                        font.pixelSize: 10
                        font.bold: true
                        color: WalColors.color4
                    }

                }

            }

            // As wide as the text (at most up to the room for the check mark): without a frame a check mark at the
            // outer edge would have floated lost in the void, now it stands right after the name
            Column {
                id: label

                anchors.left: flag.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(Math.max(nameText.implicitWidth, subText.implicitWidth), pill.width - 7 - flag.width - 10 - activeMark.width - 8 - 9)
                spacing: 0

                Text {
                    id: nameText

                    width: parent.width
                    text: call.ok ? call.node.label : ""
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: WalColors.withAlpha(WalColors.color7, 0.8 + 0.2 * call.hot)
                    elide: Text.ElideRight
                }

                Text {
                    id: subText

                    width: parent.width
                    // Only on selection/connection (vpn-xx in every row said nothing new); opens softly,
                    // the name glides up from the middle meanwhile
                    height: implicitHeight * call.focusK
                    opacity: call.focusK
                    visible: call.focusK > 0.01
                    // Active + selected pill: click/Enter disconnects -> show that too
                    // During the switch (the picker stays open) the pill shows what is happening right now
                    text: call.switching ? (call.modelData === VpnPickerState.pendingTo ? "Connecting…" : "Disconnecting…") : (call.isActive ? (call.isSelected ? "Disconnect" : "Connected") : call.modelData)
                    font.family: Theme.fontUi
                    font.pixelSize: 10
                    color: call.switching ? WalColors.color4 : (call.isActive ? (call.isSelected ? Theme.bad : Theme.good) : WalColors.withAlpha(WalColors.color7, 0.42))
                    elide: Text.ElideRight
                }

            }

            VpnConnectionIndicator {
                id: activeMark
                anchors.left: label.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                active: call.isActive
                busy: call.switching
                pulseEnabled: !call.hasDot || call.pos.z <= 0.01
            }

        }

        // Fixed hit zone, independent of the subtle enlargement.
        MouseArea {
            id: pillMouse
            x: call.side < 0 ? call.ax - width : call.ax
            y: call.dockY - height / 2
            width: globe.pillW
            height: globe.pillH
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                globe.select(call.modelData, false);
                globe.activated(call.node);
            }
        }

        Behavior on dy {
            enabled: call.ready

            NumberAnimation {
                duration: 360
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.outQuint
            }

        }

        // Short color reaction matching the direct dock movement.
        Behavior on hot {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Behavior on press {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }

    }

}
