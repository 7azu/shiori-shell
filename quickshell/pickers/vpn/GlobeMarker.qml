import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): selection ring + name on the globe.
// State and logic stay in the core, reached via globe.
Item {
    id: marker

    required property var globe

    readonly property var node: globe.selectedEntry
    readonly property bool shown: node !== null && node.geo
    readonly property vector3d pos: shown ? globe.project(node.lat, node.lon) : Qt.vector3d(0, 0, 0)
    readonly property color tone: shown && node.name === globe.activeName ? Theme.good : WalColors.color7
    property real pop: 1

    x: globe.cx + pos.x
    y: globe.cy + pos.y
    visible: shown && pos.z > 0.01
    opacity: pos.z * Math.min(1, globe.appear * 2)

    Connections {
        function onSelectedNameChanged() {
            popAnim.restart();
        }

        target: globe
    }

    NumberAnimation {
        id: popAnim

        target: marker
        property: "pop"
        from: 0
        to: 1
        duration: 200
        easing.type: Easing.OutCubic
    }

    Rectangle {
        anchors.centerIn: parent
        width: 22
        height: 22
        radius: height / 2
        color: "transparent"
        border.width: 1.5
        border.color: marker.tone
        scale: 1.7 - 0.7 * marker.pop
        opacity: marker.pop
    }

    Text {
        x: -width / 2
        y: -32 + 4 * (1 - marker.pop)
        text: marker.shown ? marker.node.label : ""
        font.family: Theme.fontUi
        font.pixelSize: 12
        font.weight: Font.DemiBold
        color: marker.tone
        style: Text.Outline
        styleColor: WalColors.withAlpha(WalColors.color0, 0.9)
        opacity: marker.pop
    }

}
