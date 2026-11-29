import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): non-visual helpers: sun timer, camera flight +
// momentum, fade-in clocks, parallax follow, selection crossfade,
// data files (location, time zone, country ids/grid) and the shader textures.
// State and logic stay in the core, reached via globe.
Item {
    id: runtime

    required property var globe
    property alias flyObject: fly
    property alias flyAnimation: flyAnim
    property alias appearAnimation: appearAnim
    property alias introAnimation: introAnim
    property alias inertiaAnimation: inertia
    property alias selFadeAnimation: selFade
    property alias selWaveAnimation: selWave
    property alias countryImageItem: countryImage
    property alias mapImageItem: mapImage

    Timer {
        interval: 60000
        running: globe.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: globe.updateSun()
    }

    QtObject {
        id: fly

        property real fromLon: 0
        property real fromLat: 0
        property real dLon: 0
        property real dLat: 0
        property real dip: 0
        // Zoom kink at the start (target change in mid-flight), fades out over the flight
        property real dip0: 0
        property real t: 1

        onTChanged: {
            if (!flyAnim.running)
                return ;

            globe.lonC = globe.wrapLon(fromLon + dLon * t);
            globe.latC = fromLat + dLat * t;
            globe.zoomDip = Math.sin(Math.PI * t) * dip + dip0 * (1 - t);
        }
    }

    NumberAnimation {
        id: flyAnim

        target: fly
        property: "t"
        to: 1
        duration: 800
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.inOutSoft
        onStopped: globe.zoomDip = 0
    }

    NumberAnimation {
        id: appearAnim

        target: globe
        property: "appear"
        from: 0
        to: 1
        duration: 1000
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

    NumberAnimation {
        id: introAnim

        target: globe
        property: "introT"
        from: 0
        to: 1
        duration: 1100
    }

    // After releasing the globe keeps turning with momentum and slows down
    FrameAnimation {
        id: inertia

        property real vx: 0
        property real vy: 0

        onTriggered: {
            globe.panBy(vx * frameTime, vy * frameTime);
            const k = Math.exp(-frameTime * 4.5);
            vx *= k;
            vy *= k;
            if (Math.hypot(vx, vy) < 10)
                stop();

        }
    }

    FrameAnimation {
        running: globe.built < Math.max(globe.layout.pills.length, globe.layout.dots.length)
        onTriggered: globe.built += Math.max(2, Math.ceil(frameTime * 600))
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell-local/location.json"
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text());
                if (typeof j.lat === "number" && typeof j.lon === "number")
                    globe.homeFile = [j.lat, j.lon];

            } catch (e) {
            }
        }
    }

    Process {
        running: true
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]

        stdout: StdioCollector {
            onStreamFinished: globe.timezone = text.trim()
        }

    }

    // Only follow while target and state differ (otherwise the animation stands)
    FrameAnimation {
        running: globe.visible && Math.abs(globe.panTX - globe.panX) + Math.abs(globe.panTY - globe.panY) > 0.0005
        onTriggered: {
            const k = 1 - Math.exp(-frameTime * 5);
            globe.panX += (globe.panTX - globe.panX) * k;
            globe.panY += (globe.panTY - globe.panY) * k;
        }
    }

    NumberAnimation {
        id: selFade

        target: globe
        property: "selK"
        from: 0
        to: 1
        duration: 380
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: selWave

        target: globe
        property: "waveT"
        from: 0
        to: 1
        duration: 1600
        easing.type: Easing.InOutSine
    }

    FileView {
        path: String(Qt.resolvedUrl("../../resources/globe/countries.json")).replace("file://", "")
        onLoaded: {
            try {
                globe.countryIds = JSON.parse(text());
            } catch (e) {
                globe.countryIds = {};
            }
        }
    }

    FileView {
        path: String(Qt.resolvedUrl("../../resources/globe/countries-grid.json")).replace("file://", "")
        onLoaded: {
            try {
                globe.gridRaw = JSON.parse(text());
            } catch (e) {
                globe.gridRaw = null;
            }
        }
    }

    // Country map for the shader: numbers must stay exact -> no smoothing, no mipmap
    Image {
        id: countryImage

        source: "../../resources/globe/countries.png"
        visible: false
        smooth: false
        mipmap: false
        asynchronous: true
    }

    // Map for the shader (invisible, only serves as a texture)
    Image {
        id: mapImage

        source: "../../resources/globe/earth.png"
        visible: false
        mipmap: true
        smooth: true
        asynchronous: true
    }
}
