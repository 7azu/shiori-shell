import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): drag to rotate, hover/click on countries, double click resets.
// State and logic stay in the core, reached via globe.
MouseArea {
    id: dragArea

    required property var globe

    property real lastX: 0
    property real lastY: 0
    property real lastT: 0
    // Distance since pressing: whoever drags (rotates) does not trigger a click on release
    property real moved: 0

    x: globe.cx - globe.radius
    y: globe.cy - globe.radius
    width: globe.radius * 2
    height: width
    hoverEnabled: true
    cursorShape: pressed ? Qt.ClosedHandCursor : (globe.hoverCountryServer !== "" ? Qt.PointingHandCursor : Qt.OpenHandCursor)
    onExited: globe.hoverCountryServer = ""
    // A click on a country with a server connects (like a click on the dot)
    onClicked: {
        if (moved > 5 || globe.hoverCountryServer === "")
            return ;

        globe.select(globe.hoverCountryServer, false);
        globe.activated(globe.selectedEntry);
    }
    onPressed: (mouse) => {
        moved = 0;
        if (Math.hypot(mouse.x - globe.radius, mouse.y - globe.radius) > globe.radius) {
            mouse.accepted = false;
            return ;
        }
        globe.flyAnim.stop();
        globe.inertia.stop();
        globe.inertia.vx = 0;
        globe.inertia.vy = 0;
        lastX = mouse.x;
        lastY = mouse.y;
        lastT = Date.now();
    }
    onPositionChanged: (mouse) => {
        if (!pressed) {
            // Hover on countries: if a country with a server is under the pointer, it is selected
            const id = globe.countryAtScreen(mouse.x - globe.radius, mouse.y - globe.radius);
            const name = globe.countryServer[id] || "";
            globe.hoverCountryServer = name;
            if (name !== "" && name !== globe.selectedName && globe.hoverMoved(dragArea, mouse))
                globe.select(name, false);

            return ;
        }
        const dx = mouse.x - lastX;
        moved += Math.hypot(dx, mouse.y - lastY);
        const dy = mouse.y - lastY;
        const now = Date.now();
        const dt = Math.max(1, now - lastT) / 1000;
        globe.panBy(dx, dy);
        globe.inertia.vx = 0.55 * globe.inertia.vx + 0.45 * dx / dt;
        globe.inertia.vy = 0.55 * globe.inertia.vy + 0.45 * dy / dt;
        lastX = mouse.x;
        lastY = mouse.y;
        lastT = now;
    }
    onReleased: {
        // Held still briefly before releasing: no momentum
        if (Date.now() - lastT < 70 && Math.hypot(globe.inertia.vx, globe.inertia.vy) > 80)
            globe.inertia.start();

    }
    onDoubleClicked: globe.resetView()
}
