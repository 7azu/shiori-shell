import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): connection arc from your own location to the connected server.
// State and logic stay in the core, reached via globe.
Item {
    id: arc

    required property var globe

    readonly property color tone: Qt.tint(Qt.lighter(WalColors.color7, 1.1), Qt.rgba(Theme.good.r, Theme.good.g, Theme.good.b, 0.55))

    anchors.fill: parent
    opacity: globe.activeName !== "" && globe.arcPts.length > 0 ? globe.appear : 0
    visible: opacity > 0.01

    Repeater {
        model: globe.arcPts.length

        Rectangle {
            id: arcDot

            required property int index
            readonly property var pt: globe.arcPts[index] ?? ({ "x": 0, "y": 0, "t": 0, "vis": 0 })
            readonly property real head: Math.exp(-Math.pow((pt.t - globe.arcPulse) / 0.07, 2))

            x: globe.cx + pt.x - width / 2
            y: globe.cy + pt.y - height / 2
            width: 3
            height: 3
            radius: 1.5
            color: arc.tone
            opacity: pt.vis * (0.5 + 0.5 * head)
        }

    }

    // Own location: small dot with a softly breathing ring
    Item {
        readonly property vector3d p: globe.homeLL ? globe.project(globe.homeLL[0], globe.homeLL[1]) : Qt.vector3d(0, 0, 0)

        x: globe.cx + p.x
        y: globe.cy + p.y
        opacity: p.z

        Rectangle {
            x: -3
            y: -3
            width: 6
            height: 6
            radius: 3
            color: arc.tone
        }

        Rectangle {
            x: -7
            y: -7
            width: 14
            height: 14
            radius: 7
            color: "transparent"
            border.width: 1
            border.color: arc.tone
            opacity: 0.25 + 0.35 * (0.5 + 0.5 * Math.sin(globe.starTime * 1.6))
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: 400
        }

    }

}
