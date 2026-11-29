import "../../../common"
import "../../../services"
import QtQuick
import QtQuick.Shapes

// Part of the radar picker (pickers/parts/RadarPicker.qml): the radar field: tracks, range rings, shock wave, search ripples, connection lines,
// the PC (RadarHole), nodes and the request card.
// State and logic stay in the core, reached via picker.
Item {
    id: radar

    required property var picker
    property alias pcItem: pcPart
    property alias sweepBoxItem: sweepBox
    property alias radarGridItem: radarGrid
    property alias promptColData: promptCol.data

    x: picker.pad
    y: picker.header.y + picker.header.height + 4
    width: picker.innerWidth
    height: picker.panel.height - y - picker.detail.height - picker.footer.height - picker.pad - 8

    // Tracks (device mode): two fine lines. When switching to the scan they spiral into the PC.
    Item {
        anchors.fill: parent
        opacity: (picker.on ? 1 : 0.35) * picker.orbitK
        visible: picker.orbitK > 0.001
        transform: [
            Rotation {
                origin.x: picker.cx
                origin.y: picker.cy
                angle: -60 * (1 - picker.orbitK)
            },
            Scale {
                origin.x: picker.cx
                origin.y: picker.cy
                xScale: 0.12 + 0.88 * picker.easeOut(picker.orbitK)
                yScale: xScale
            }
        ]

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: WalColors.withAlpha(WalColors.color7, 0.06)
                strokeWidth: 1
                fillColor: "transparent"
                startX: picker.cx + picker.outerRx
                startY: picker.cy

                PathAngleArc {
                    centerX: picker.cx
                    centerY: picker.cy
                    radiusX: picker.outerRx
                    radiusY: picker.outerRy
                    startAngle: 0
                    sweepAngle: 360
                }

            }

            ShapePath {
                strokeColor: WalColors.withAlpha(WalColors.vividAccent, picker.anyConnected ? 0.16 : 0.07)
                strokeWidth: 1
                fillColor: "transparent"
                startX: picker.cx + picker.innerRx
                startY: picker.cy

                PathAngleArc {
                    centerX: picker.cx
                    centerY: picker.cy
                    radiusX: picker.innerRx
                    radiusY: picker.innerRy
                    startAngle: 0
                    sweepAngle: 360
                }

            }

        }

    }

    // Scan mode: finely dotted rings like orbits that unfold one after another from the PC.
    // The beam itself is drawn by the background shader (it lights up the stars it brushes).
    Shape {
        id: radarGrid

        readonly property real rx: picker.outerRx + 30
        readonly property real ry: picker.outerRy + 30

        function ringK(i) {
            return picker.easeOut(picker.clamp01(picker.radarK * 1.7 - i * 0.35));
        }

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: picker.radarK > 0.001

        RangeRing {
            picker: radar.picker
            size: 0.36
            k: radarGrid.ringK(0)
        }

        RangeRing {
            picker: radar.picker
            size: 0.68
            k: radarGrid.ringK(1)
        }

        RangeRing {
            picker: radar.picker
            size: 1
            k: radarGrid.ringK(2)
            strong: true
        }

    }

    // Shock wave on a mode change
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: picker.shock < 0.999

        ShapePath {
            id: shockPath

            readonly property real f: picker.pcR / (picker.outerRx + 50) + (1 - picker.pcR / (picker.outerRx + 50)) * picker.shock

            strokeColor: WalColors.withAlpha(Qt.lighter(WalColors.color4, 1.2), 0.75 * (1 - picker.shock))
            strokeWidth: 1 + 4 * (1 - picker.shock)
            fillColor: WalColors.withAlpha(WalColors.color4, 0.05 * (1 - picker.shock))
            startX: picker.cx + (picker.outerRx + 50) * f
            startY: picker.cy

            PathAngleArc {
                centerX: picker.cx
                centerY: picker.cy
                radiusX: (picker.outerRx + 50) * shockPath.f
                radiusY: (picker.outerRy + 40) * shockPath.f
                startAngle: 0
                sweepAngle: 360
            }

        }

    }

    // Search: gravitational waves running out from the black hole (squashed onto the radar ellipse).
    // The beam lies in the background shader; root.sweepDeg tells the shader and the finds where it is right now.
    Item {
        id: sweepBox

        // The beam fades out when the search is over (the radar stays)
        property real live: picker.sweeping ? 1 : 0

        x: picker.cx - width / 2
        y: picker.cy - height / 2
        width: 2 * (picker.outerRx + 30)
        height: width
        opacity: live * picker.radarK
        visible: opacity > 0.01

        Behavior on live {
            Smooth {
                duration: Appearance.anim.durations.slow
            }

        }

        transform: Scale {
            origin.x: sweepBox.width / 2
            origin.y: sweepBox.height / 2
            yScale: (picker.outerRy + 30) / (picker.outerRx + 30)
        }

        Repeater {
            model: 3

            Rectangle {
                required property int index
                readonly property real t: (picker.rippleT + index / 3) % 1

                anchors.centerIn: parent
                width: (picker.pcR + t * (sweepBox.width / 2 - picker.pcR)) * 2
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: WalColors.withAlpha(WalColors.vividAccent, 0.22 * (1 - t) * Math.min(1, t * 6))
            }

        }

    }


    // Connection lines (below the nodes)
    Repeater {
        model: picker.nodeModel
        delegate: picker.linkDelegate
    }

    // The PC in the middle
    RadarHole {
        id: pcPart
        picker: radar.picker
    }

    // Nodes
    Repeater {
        id: nodes

        model: picker.nodeModel
        delegate: picker.nodeDelegate
    }

    Text {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        text: "+" + picker.layout.overflow + " more"
        font.family: picker.mono
        font.pixelSize: 10
        color: WalColors.withAlpha(WalColors.color7, 0.38)
        visible: picker.layout.overflow > 0
    }

    // Request of the service (Wi-Fi password, Bluetooth pairing). The content comes from the picker (promptContent)
    Rectangle {
        id: promptCard

        readonly property bool open: picker.prompt !== null

        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 6 + (open ? 0 : 16)
        width: Math.min(parent.width - 40, 440)
        height: promptCol.implicitHeight + 28
        radius: 20
        color: WalColors.withAlpha(WalColors.color0, 0.98)
        border.width: 1.5
        border.color: WalColors.withAlpha(picker.promptAccent, 0.5)
        opacity: open ? 1 : 0
        visible: opacity > 0.01

        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: promptCol

            x: 18
            y: 14
            width: parent.width - 36
            spacing: 10
        }

        Behavior on opacity {
            Smooth {
                duration: 220
            }

        }

        Behavior on y {
            Smooth {
            }

        }

    }

}
