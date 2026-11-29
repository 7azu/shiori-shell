import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): three fixed sparkle stars around the planet.
// State and logic stay in the core, reached via globe.
Repeater {
    required property var globe

    // [x, y] relative to the planet center in radii, size, phase
    model: [[-1.75, -0.95, 6, 0], [1.62, -1.02, 4.5, 2.1], [1.38, 1.12, 5, 4.3]]

    Sparkle {
        required property var modelData

        x: Math.round(globe.cx + globe.radius * modelData[0] - width / 2)
        y: Math.round(globe.cy + globe.radius * modelData[1] - height / 2)
        z: -1
        // Front stars: parallax a bit stronger; shifted as a finished image (softly filtered),
        // so they glide smoothly and the fine rays do not flicker
        layer.enabled: true
        layer.smooth: true
        transform: Translate {
            x: -globe.panX * globe.parallaxPx * 1.3
            y: -globe.panY * globe.parallaxPx * 1.3
        }
        size: modelData[2]
        color: Qt.lighter(WalColors.color7, 1.05)
        glowColor: WalColors.vividAccent
        twinkle: 0.5 + 0.5 * Math.sin(globe.starTime * (0.5 + modelData[3] * 0.06) + modelData[3])
        opacity: 0.75 * globe.appear
    }

}
