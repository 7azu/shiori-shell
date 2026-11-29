import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): the shader planet (shaders/globe.frag).
// State and logic stay in the core, reached via globe.
ShaderEffect {
    id: sphere

    required property var globe

    // Disc = 78 % of the item, the rest is room for the glow around the edge
    readonly property real disc: 0.78
    property var map: globe.mapImage
    property var countries: globe.countryImage
    property color goodColor: Theme.good
    property real selId: globe.shownSel
    property real prevSelId: globe.prevSel
    property real selK: globe.selK
    property real waveT: globe.waveT
    property vector4d selPos: globe.selPos
    property real activeId: globe.activeCountry
    readonly property var sc: globe.serverCountries
    property vector4d srv0: Qt.vector4d(sc[0], sc[1], sc[2], sc[3])
    property vector4d srv1: Qt.vector4d(sc[4], sc[5], sc[6], sc[7])
    property vector4d srv2: Qt.vector4d(sc[8], sc[9], sc[10], sc[11])
    property vector4d srv3: Qt.vector4d(sc[12], sc[13], sc[14], sc[15])
    property vector4d srv4: Qt.vector4d(sc[16], sc[17], sc[18], sc[19])
    property vector4d srv5: Qt.vector4d(sc[20], sc[21], sc[22], sc[23])
    property real lon0: globe.lonV * globe.rad
    property real lat0: globe.latV * globe.rad
    property real dist: globe.dist
    property real px: 1 / globe.radius
    property real time: 0
    property color lineColor: WalColors.color7
    property color accentColor: WalColors.color4
    property color bodyColor: WalColors.withAlpha(WalColors.color0, 0.62)
    // Hue of the tint of surface and atmosphere (fades along on a wallpaper change)
    property color tintColor: WalColors.vividAccent
    // Sun direction in the shader's coordinate system (longitude relative to the view center)
    property vector4d sunDir: {
        const p = globe.sunLat * globe.rad;
        const l = (globe.sunLon - globe.lonV) * globe.rad;
        return Qt.vector4d(Math.cos(p) * Math.sin(l), Math.sin(p), Math.cos(p) * Math.cos(l), 0);
    }

    x: globe.cx - width / 2
    y: globe.cy - height / 2
    width: globe.radius * 2 / disc
    height: width
    visible: globe.mapImage.status === Image.Ready && globe.countryImage.status === Image.Ready
    opacity: Math.min(1, globe.appear * 2.5)
    scale: 0.9 + 0.1 * globe.appear
    fragmentShader: Qt.resolvedUrl("../shaders/globe.frag.qsb")

    NumberAnimation on time {
        from: 0
        to: 3600
        duration: 3.6e+06
        loops: Animation.Infinite
        running: globe.visible
    }

}
