import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): stars + dark halo behind the planet (shaders/space.frag).
// State and logic stay in the core, reached via globe.
ShaderEffect {
    required property var globe

    // Stars move away from the mouse (the near layer fully, the far one at 45 % in the shader)
    property point pan: Qt.point(-globe.panX * globe.parallaxPx, -globe.panY * globe.parallaxPx)
    property real time: globe.starTime
    property real radius: globe.radius
    property point size: Qt.point(width, height)
    property point center: Qt.point(globe.cx, globe.cy)
    property color bg: WalColors.color0
    property color vivid: WalColors.vividAccent
    property color starColor: WalColors.color7

    anchors.fill: parent
    z: -2
    opacity: Math.min(1, globe.appear * 1.5)
    fragmentShader: Qt.resolvedUrl("../shaders/space.frag.qsb")
}
