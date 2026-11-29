import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): server dots on the globe.
// State and logic stay in the core, reached via globe.
Repeater {
    required property var globe

    model: ScriptModel {
        values: globe.layout.dots.slice(0, globe.built)
    }

    delegate: Item {
        id: dot

        required property string modelData
        readonly property var node: globe.layout.map[modelData] ?? null
        readonly property vector3d pos: node ? globe.project(node.lat, node.lon) : Qt.vector3d(0, 0, 0)
        readonly property bool isSelected: globe.selectedName === modelData
        readonly property bool isActive: globe.activeName === modelData
        readonly property color tone: isActive ? Theme.good : WalColors.color4
        property real hot: isSelected ? 1 : 0

        x: globe.cx + pos.x
        y: globe.cy + pos.y
        z: isSelected ? 3 : (isActive ? 2 : 1)
        opacity: pos.z * Math.min(1, globe.appear * 2)
        visible: opacity > 0.01

        // The active connection sends out rings
        Repeater {
            model: dot.isActive ? 2 : 0

            Rectangle {
                id: ping

                required property int index

                anchors.centerIn: parent
                width: 12
                height: 12
                radius: height / 2
                color: "transparent"
                border.width: 1.5
                border.color: Theme.good
                opacity: 0

                SequentialAnimation {
                    running: dot.visible
                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: ping.index * 900
                    }

                    ParallelAnimation {
                        NumberAnimation {
                            target: ping
                            property: "scale"
                            from: 1
                            to: 4.2
                            duration: 1800
                            easing.type: Easing.OutCubic
                        }

                        NumberAnimation {
                            target: ping
                            property: "opacity"
                            from: 0.7
                            to: 0
                            duration: 1800
                            easing.type: Easing.OutCubic
                        }

                    }

                    PauseAnimation {
                        duration: (1 - ping.index) * 900
                    }

                }

            }

        }

        // Server as a ring with a bright core: stands out from the round city lights. The middle is
        // darkened, so no city lights shine through. Fixed size, the selection only raises
        // brightness and glow (the selection ring is drawn by the marker).
        Rectangle {
            anchors.centerIn: parent
            width: 22
            height: 22
            radius: height / 2
            color: WalColors.withAlpha(dot.isActive ? Theme.good : WalColors.vividAccent, 0.1 + 0.14 * dot.hot)
        }

        // Grows slightly on hover: via scale (transform), not via the width - so the middle stays
        // fixed and the fine ring does not tremble
        Rectangle {
            anchors.centerIn: parent
            width: 12
            height: 12
            radius: height / 2
            scale: 1 + 0.3 * dot.hot
            color: WalColors.withAlpha(WalColors.color0, 0.75)
            border.width: 1.6
            border.color: dot.isActive ? Theme.good : Qt.lighter(WalColors.vividAccent, 1.1 + 0.3 * dot.hot)
        }

        Rectangle {
            anchors.centerIn: parent
            width: 4
            height: 4
            radius: height / 2
            color: dot.isActive ? Qt.lighter(Theme.good, 1.3) : Qt.lighter(WalColors.color7, 1.1 + 0.15 * dot.hot)
        }

        MouseArea {
            id: dotMouse

            anchors.centerIn: parent
            width: 24
            height: 24
            enabled: dot.pos.z > 0.3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: {
                if (containsMouse)
                    globe.hoverDot = dot.modelData;
                else if (globe.hoverDot === dot.modelData)
                    globe.hoverDot = "";
            }
            // If the dot under the mouse disappears (filter), hoverDot must not get stuck
            Component.onDestruction: {
                if (globe.hoverDot === dot.modelData)
                    globe.hoverDot = "";
            }
            onPositionChanged: (mouse) => {
                if (globe.hoverMoved(dotMouse, mouse))
                    globe.select(dot.modelData, false);

            }
            onClicked: {
                globe.select(dot.modelData, false);
                globe.activated(dot.node);
            }
        }

        // Slight overshoot: the ring "pops" briefly on hover
        Behavior on hot {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutBack
                easing.overshoot: 1.6
            }

        }

    }

}
