import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): satellite with a short tail on the orbit.
// State and logic stay in the core, reached via globe.
Item {
    required property var globe

    readonly property bool live: globe.activeName !== ""
    readonly property color tone: live ? Qt.lighter(WalColors.vividAccent, 1.2) : WalColors.withAlpha(WalColors.color7, 0.7)

    anchors.fill: parent
    z: globe.satFront ? 0.6 : -0.5
    opacity: globe.appear

    Repeater {
        model: 7

        Rectangle {
            required property int index
            readonly property point p: globe.orbitPt(globe.satT - (index + 1) * 0.035)

            x: p.x - 1.5
            y: p.y - 1.5
            width: 3
            height: 3
            radius: 1.5
            color: parent.tone
            opacity: 0.6 * (1 - index / 7)
        }

    }

    Sparkle {
        readonly property point p: globe.orbitPt(globe.satT)

        x: Math.round(p.x - width / 2)
        y: Math.round(p.y - height / 2)
        size: 5
        color: parent.tone
        glowColor: parent.live ? WalColors.vividAccent : WalColors.color7
        twinkle: 0.5 + 0.5 * Math.sin(globe.starTime * 2.2)
    }

}
