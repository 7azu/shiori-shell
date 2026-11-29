import "../../../common"
import "../../../services"
import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): the PC in the middle of the radar: black hole shader (shaders/blackhole.frag),
// ping ring, curved host name and the click/hover area. Lives inside RadarField.
// State and logic stay in the core, reached via picker.
Item {
    id: pc

    required property var picker
    property alias holeItem: hole
    property alias pcPingAnimation: pcPingAnim

    x: picker.cx - picker.pcR
    y: picker.cy - picker.pcR
    width: 2 * picker.pcR
    height: 2 * picker.pcR
    // Hover is shown by the shader (orbit ring, comet); here only a touch of size
    // Only hover enlarges slightly; no press effect on click (a click no longer starts anything)
    scale: (pcArea.containsMouse ? 1.02 : 1) + picker.pcBoost

    // Black hole with an accretion disk (pickers/shaders/blackhole.frag), ported from the Obsidian plugin
    // (real ray tracing). Bigger than the PC: the disc sticks out far to the sides,
    // the shadow fills the PC circle.
    ShaderEffect {
        id: hole

        // Own clock: runs faster on hover. Accumulated instead of time * speed, otherwise the
        // disc jumped to a completely different angle on a speed change.
        // Clocks for the shader quantized to 30 frames/s: the layer around it only redraws when
        // a value changes -> the expensive ray tracing runs half as often (you do not see it)
        property real clock: 0
        // Also with the radio off: the extinguished disc keeps turning, only slowly
        readonly property real starQ: Math.floor(picker.starTime * 30) / 30
        property real time: Math.floor(clock * 30) / 30
        property real hoverK: pcArea.containsMouse ? 1 : 0
        // Scan: the disc turns faster and wobbles around the hole (precession of the normal),
        // meanwhile the comet circles on the orbit ring. scanK fades in and out softly.
        property real scanK: picker.sweeping ? 1 : 0
        // Quantized to 30 frames/s like the clocks (scanQ, precess: only set in the rhythm of stepAcc)
        property real scanQ: 0
        property real precess: restAngle
        property real stepAcc: 0
        readonly property real restAngle: Math.atan2(0.03, -0.17)
        readonly property real tumble: 0.24
        // Shader value "hover" = orbit ring + comet + some brightness: mouse or scan
        property real hover: Math.max(hoverK, 0.8 * scanQ)
        // Brightness and tilt move slowly around their rest values; in the scan the tilt goes
        // around once (seen from below the image of the disc bends over the shadow).
        property real pulse: 0.5 + 0.5 * Math.sin(starQ * 1.05)
        readonly property real restX: -0.17 + 0.025 * Math.sin(starQ * 0.52)
        readonly property real restZ: 0.03 + 0.018 * Math.cos(starQ * 0.52)
        // Pan with the mouse (root.panX/panY, taken over in the 30 fps rhythm like the clocks): sideways the
        // disc tips (normal in x), mouse on top = steeper view from above, bottom = flatter (edge on)
        property real panQX: 0
        property real panQY: 0
        property vector4d nrm: Qt.vector4d(restX + (tumble * Math.cos(precess) - restX) * scanQ + 0.16 * panQX, 1, restZ + (tumble * Math.sin(precess) - restZ) * scanQ, 0)
        // Image section (half width in Schwarzschild radii) and view height above the disc
        property real view: 13.2
        property real elev: 0.16 - panQY * (panQY < 0 ? 0.11 : 0.07)
        // Shadow radius in pixels: fills about the PC circle
        readonly property real shadowPx: picker.pcR * 0.68
        property real power: picker.on ? 1 : 0
        // On/off animation of the disc (shader value ignite = position of the front): turning on ignites it
        // from the inside out, turning off cools it from the outside in. Longer than power,
        // so you see the front travel; one curve for both directions (binding the easing to the state
        // started the animation with the old curve).
        property real ignite: picker.on ? 1 : 0
        // Connected: calm glow. Search: the hole pulses as a transmitter in the rhythm of busyWave
        // (not via a Behavior - that restarted on every frame and lagged behind).
        property real connGlow: picker.anyConnected ? 1 : 0
        property real glow: Math.max(connGlow, picker.sweepBox.opacity * (0.4 + 0.8 * picker.busyWave))
        property color accent: WalColors.vividAccent
        property color hot: Qt.lighter(WalColors.color7, 1.08)
        property color shade: Qt.tint("#09090c", WalColors.withAlpha(WalColors.color0, 0.08))

        anchors.centerIn: parent
        // Apparent shadow radius = 2.598 rs (capture impact parameter)
        width: Math.round(2 * shadowPx * view / 2.598)
        height: width
        fragmentShader: Qt.resolvedUrl("../../shaders/blackhole.frag.qsb")
        // Render into a texture with EXACTLY double resolution and scale down softly: at factor 2
        // bilinear filtering averages exactly 2x2 texels per pixel. At 1.5 it picked out single
        // texels, the photon ring of ~1 texel became dashed; with 80 % and
        // upscaling everything looked pixelated. Mipmaps only made it blurry. Measured
        // (RX 9070, 60 instead of 30 frames/s): GPU load 30 % (80 %) -> 34 % (2x, 2 rays per pixel),
        // idle 21-23 %. The layer only redraws 30 times per second.
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.round(width * 2), Math.round(height * 2))

        Behavior on power {
            NumberAnimation {
                duration: 700
                easing.type: Easing.OutCubic
            }

        }

        Behavior on ignite {
            NumberAnimation {
                duration: 1400
                easing.bezierCurve: Appearance.anim.curves.inOutSoft
            }

        }

        FrameAnimation {
            running: picker.animating
            onTriggered: {
                // extinguished (power 0) a quarter of the speed
                hole.clock += frameTime * 1.6 * (0.25 + 0.75 * hole.power) * (1 + 1.8 * hole.hoverK + 1.4 * hole.scanK);
                // Follow the pan softly (independent of the frame rate: 1 - e^(-t/tau), tau ~0.2 s;
                // with 0.35 s the sky felt laggy/sluggish when moving)
                const panK = 1 - Math.exp(-frameTime * 5);
                picker.panX += (picker.panTX - picker.panX) * panK;
                picker.panY += (picker.panTY - picker.panY) * panK;
                hole.stepAcc += frameTime;
                if (hole.stepAcc < 1 / 30)
                    return;

                hole.panQX = picker.panX;
                hole.panQY = picker.panY;

                // One round in ~11 s; without a scan the angle waits at rest, so the next
                // scan starts from the rest tilt without a jump
                if (hole.scanK > 0)
                    hole.precess += hole.stepAcc * 0.55 * hole.scanK;
                else
                    hole.precess = hole.restAngle;
                hole.scanQ = hole.scanK;
                hole.stepAcc = 0;
            }
        }

        Behavior on hoverK {
            NumberAnimation {
                duration: 450
                easing.type: Easing.OutCubic
            }

        }

        Behavior on scanK {
            NumberAnimation {
                duration: 1600
                easing.type: Easing.InOutSine
            }

        }

        Behavior on connGlow {
            NumberAnimation {
                duration: 500
            }

        }

    }

    // Ping on connecting (triggered by LinkLine)
    Rectangle {
        id: pcPing

        property real t: 1

        anchors.centerIn: parent
        width: parent.width * (1 + 0.6 * t)
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: WalColors.withAlpha(WalColors.color4, 0.6 * (1 - t))

        NumberAnimation on t {
            id: pcPingAnim

            running: false
            from: 0
            to: 1
            duration: 700
            easing.type: Easing.OutCubic
        }

    }

    Item {
        id: pcCaption

        readonly property var glyphs: {
            const chars = Array.from(picker.pcLabel.toUpperCase());
            return chars.length > 28 ? chars.slice(0, 27).concat("…") : chars;
        }
        property real tracking: captionMetrics.font.pixelSize * (pcArea.containsMouse ? 0.5 : 0.42)
        readonly property real advance: captionMetrics.advanceWidth + tracking
        readonly property real arcRadius: Math.max(picker.pcR * 2.35, advance * glyphs.length)
        property color ink: pcArea.containsMouse && picker.on
            ? WalColors.withAlpha("#fffaf2", 0.95)
            : WalColors.withAlpha("#fff4e8", picker.on ? 0.66 : 0.4)

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 8
        width: 2 * arcRadius
        height: captionMetrics.boundingRect.height
        Accessible.role: Accessible.StaticText
        Accessible.name: picker.pcLabel

        TextMetrics {
            id: captionMetrics

            text: "M"
            font.family: picker.mono
            font.pixelSize: Theme.sizeSmall
            font.weight: Font.Medium
        }

        Behavior on ink {
            ColorAnimation {
                duration: 300
            }
        }

        Behavior on tracking {
            Smooth {
                duration: 400
            }
        }

        Repeater {
            model: pcCaption.glyphs

            Text {
                required property int index
                required property string modelData
                readonly property real angle: (index - (pcCaption.glyphs.length - 1) / 2)
                    * pcCaption.advance / pcCaption.arcRadius

                x: pcCaption.width / 2 + pcCaption.arcRadius * Math.sin(angle) - width / 2
                y: pcCaption.arcRadius * (Math.cos(angle) - 1)
                transformOrigin: Item.Bottom
                rotation: -angle * 180 / Math.PI
                text: modelData
                font: captionMetrics.font
                color: pcCaption.ink
                style: Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.55)
                Accessible.ignored: true
            }
        }
    }

    // Click on the PC: only when off = turn on. Only the scan button (or S/space) starts a scan;
    // before, a click on the hole started the scan, that was unwanted. Hover stays (the hole reacts to the mouse).
    MouseArea {
        id: pcArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: picker.on ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: {
            if (!picker.on)
                picker.powerOn();
            picker.focusSearch();
        }
    }

}
