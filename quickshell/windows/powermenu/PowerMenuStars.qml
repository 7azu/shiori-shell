import "../../common"
import QtQuick

// Part of the power menu (PowerMenu.qml in this folder): the starry sky behind clock and tiles, with
// parallax to the mouse; state stays in the core, reached via menu.
// Particles: every star flies its own slow path and fades in and out (a sky drifting as one rigid
// sheet looked stiff), parallax to the mouse. Gone when locking like the glow: the lock screen background
// (lockBg) brings its own calm stars, the handover stays pixel identical.
StarField {
    id: menuStars

    required property var menu

    // Mouse relative to the middle (-1..1), followed softly (otherwise the stars jump with every mouse event)
    property real tx: 0
    property real ty: 0
    property real px: 0
    property real py: 0

    anchors.fill: parent
    opacity: 1 - menu.lockBg.opacity
    visible: opacity > 0.01
    // Kept very minimal: thinned out three times (cellScale 1.3 -> 2 -> 3, then only about half of
    // those), fine soft dots instead of bigger stars with a bright core, no shooting stars
    cellScale: 3
    starSize: 1.2
    strength: 1.2
    density: 0.55
    // Mean flight: slowly upward, slightly to the left; each particle scatters around it
    particles: true
    drift: Qt.point(-1.5, -5)
    pan: Qt.point(-px * 10, -py * 7)
    sparkles: [[0.08, 0.17, 6, 0], [0.9, 0.85, 6, 4.4]]

    HoverHandler {
        onPointChanged: {
            if (!hovered)
                return;
            menuStars.tx = Math.max(-1, Math.min(1, (point.position.x - menuStars.width / 2) / (menuStars.width / 2)));
            menuStars.ty = Math.max(-1, Math.min(1, (point.position.y - menuStars.height / 2) / (menuStars.height / 2)));
        }
    }

    FrameAnimation {
        running: menuStars.visible && Math.abs(menuStars.tx - menuStars.px) + Math.abs(menuStars.ty - menuStars.py) > 0.0005
        onTriggered: {
            const k = 1 - Math.exp(-frameTime * 4);
            menuStars.px += (menuStars.tx - menuStars.px) * k;
            menuStars.py += (menuStars.ty - menuStars.py) * k;
        }
    }
}
