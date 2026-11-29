import "../../../common"
import "../../../services"
import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): starry sky shader (shaders/galaxy.frag), panel border and the sparkle stars.
// State and logic stay in the core, reached via picker.
Item {
    id: backdrop

    required property var picker

    anchors.fill: parent

    // Plain starry sky (pickers/shaders/galaxy.frag): flat background, few stars with parallax,
    // a faint glow and a subtle dust swirl around the PC
    ShaderEffect {
        id: space

        property real time: picker.starTime
        property real scan: picker.radarK
        // Search beam: angle (radians, clockwise like root.sweepDeg), strength, radar ellipse
        property real sweep: picker.sweepDeg * Math.PI / 180
        property real sweepOn: picker.sweepBox.opacity
        property point scanAxes: Qt.point(picker.outerRx + 30, picker.outerRy + 30)
        property real power: picker.on ? 1 : 0
        property real cornerR: 28
        property real alpha: 0.97
        property size size: Qt.size(width, height)
        property point center: Qt.point(picker.radar.x + picker.cx, picker.radar.y + picker.cy)
        property point orbit: Qt.point(picker.outerRx, picker.outerRy)
        property color bg: WalColors.color0
        property color vivid: WalColors.vividAccent
        property color starColor: WalColors.color7
        // Parallax of the nearest star layer (pixels), against the mouse: the hole tilts toward the mouse,
        // the sky behind moves away. The far layer and the swirl only get part of it in the shader.
        property point pan: Qt.point(-picker.panX * picker.parallaxPx, -picker.panY * picker.parallaxPx * 0.75)

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../shaders/galaxy.frag.qsb")

        Behavior on power {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }

        }

    }

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: "transparent"
        border.width: 1
        border.color: WalColors.withAlpha(WalColors.color7, 0.1)
    }

    // Sparkle stars (places as a share of the panel, outside the tracks and controls). The frontmost
    // stars: parallax a bit stronger than the nearest layer in the shader. The place is rounded to whole pixels
    // (half pixels made the fine rays flicker on redraw); the parallax shifts the star as a
    // finished image (layer, softly filtered) - so it glides smoothly instead of jumping pixel by pixel.
    Repeater {
        model: [[0.07, 0.24, 6, 0], [0.915, 0.72, 7, 4.4], [0.94, 0.27, 4, 1.7]]

        Sparkle {
            required property var modelData

            x: Math.round(picker.panel.width * modelData[0] - width / 2)
            y: Math.round(picker.panel.height * modelData[1] - height / 2)
            layer.enabled: true
            layer.smooth: true
            transform: Translate {
                x: -picker.panX * picker.parallaxPx * 1.3
                y: -picker.panY * picker.parallaxPx * 0.75 * 1.3
            }
            size: modelData[2]
            color: Qt.lighter(WalColors.color7, 1.05)
            glowColor: WalColors.vividAccent
            // Each in its own rhythm, so they do not pulse together
            twinkle: 0.5 + 0.5 * Math.sin(picker.starTime * (0.5 + modelData[3] * 0.06) + modelData[3])
            opacity: picker.on ? 0.8 : 0.45
        }

    }
}
