import "../../services"
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets

// Part of the audio dropdown (core: AudioContent.qml, reached as `audio`):
// cover with the cava ring, progress arc on the rim (drag/wheel = seek), switch arrows
// and the playing times in the corners below the ring
Item {
    id: coverBlock

    required property var audio
    property alias coverMaskItem: coverMask

    width: audio.innerW
    height: coverArea.outerSize
    anchors.horizontalCenter: parent.horizontalCenter

    Item {
        id: coverArea

        readonly property real outerSize: audio.coverSize + 2 * (audio.barGap + audio.barMaxLen)

        width: outerSize
        height: outerSize
        anchors.centerIn: parent
        opacity: audio.slideFade
        transform: Translate {
            x: audio.slideX
        }

        Item {
            id: visualizerLayer

            anchors.fill: parent
            visible: AudioState.hasPlayer
            // Without layer + 4x MSAA: the bars smooth their edges themselves (antialiasing), so the ring
            // did not have to be rendered into an intermediate texture in every cava frame

            Repeater {
                model: audio.barCount

                delegate: Item {
                    // Mirrored: right half = bands 0..n, left half mirrored
                    readonly property real level: CavaService.levels[index < audio.cavaBars ? index : audio.barCount - 1 - index] ?? 0

                    x: coverArea.outerSize / 2
                    y: coverArea.outerSize / 2
                    width: 0
                    height: 0
                    rotation: 180 + (index + 0.5) * 360 / audio.barCount

                    Rectangle {
                        anchors.bottom: parent.top
                        anchors.bottomMargin: audio.coverSize / 2 + audio.barGap
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: audio.barWidth
                        // No animation needed: 60 fps frames, cava + monstercat do the smoothing (CavaService)
                        height: (audio.barMinLen + parent.level * (audio.barMaxLen - audio.barMinLen)) * audio.vizIn
                        radius: width / 2
                        antialiasing: true
                        color: Theme.accent
                        opacity: (0.4 + 0.6 * parent.level) * Math.min(1, audio.vizIn * 1.5)

                    }

                }

            }

        }

        Item {
            id: artContainer

            width: audio.coverSize
            height: audio.coverSize
            anchors.centerIn: parent

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: WalColors.color0
            }

            // Round cover (turns like a record). ClippingRectangle rounds with a shader;
            // OpacityMask needed two intermediate textures that were created anew on every rotation
            ClippingRectangle {
                id: coverMask

                anchors.centerIn: parent
                width: audio.coverSize * 0.9
                height: width
                radius: width / 2
                color: "transparent"
                visible: AudioState.coverSource !== "" && !AudioState.showWebsiteIcon

                Image {
                    anchors.fill: parent
                    source: AudioState.coverSource
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(200, 200)
                }

            }

            Image {
                anchors.centerIn: parent
                width: audio.coverSize * 0.5
                height: width
                source: AudioState.showWebsiteIcon ? AudioState.websiteIconSource : ""
                visible: AudioState.showWebsiteIcon && AudioState.websiteIconSource !== ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                sourceSize: Qt.size(96, 96)
            }

            Text {
                anchors.centerIn: parent
                visible: (AudioState.showWebsiteIcon && AudioState.websiteIconSource === "") || (!AudioState.showWebsiteIcon && AudioState.coverSource === "")
                text: "󰝚"
                color: Theme.accent
                font.family: Theme.font
                font.pixelSize: 28
            }

            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: height / 2
                color: WalColors.color0
                visible: AudioState.coverSource !== "" && !AudioState.showWebsiteIcon
            }

            // While seeking: darken the cover and show the target time big in the middle (does not turn along)
            Rectangle {
                anchors.centerIn: parent
                width: audio.coverSize * 0.9
                height: width
                radius: width / 2
                color: WalColors.withAlpha(WalColors.color0, 0.72)
                opacity: audio.scrubK
                visible: opacity > 0.01

                Column {
                    anchors.centerIn: parent
                    spacing: 1
                    scale: 0.9 + 0.1 * audio.scrubK

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: audio.fmtTime(audio.scrubFrac * AudioState.length)
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.features: Theme.tabular
                        font.pixelSize: Theme.sizeTitleLarge
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: audio.scrubbing ? "RELEASE TO SEEK" : "DRAG TO SEEK"
                        color: Theme.accent
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeMicro - 2
                        font.bold: true
                        font.letterSpacing: Theme.microSpacing
                    }

                }

            }

            // Progress as an arc on the record's rim, starting on top, clockwise
            Shape {
                anchors.fill: parent
                visible: AudioState.length > 0
                opacity: audio.stagger(1)
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.tint(Theme.accent, 0.2 + 0.1 * audio.scrubK)
                    strokeWidth: 2 + 1.5 * audio.scrubK

                    PathAngleArc {
                        centerX: audio.coverSize / 2
                        centerY: audio.coverSize / 2
                        radiusX: audio.rimRadius
                        radiusY: audio.rimRadius
                        startAngle: 0
                        sweepAngle: 360
                    }

                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.accent
                    strokeWidth: 3 + 1.5 * audio.scrubK
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: audio.coverSize / 2
                        centerY: audio.coverSize / 2
                        radiusX: audio.rimRadius
                        radiusY: audio.rimRadius
                        startAngle: -90
                        // Never fully 0: otherwise the round cap at the start disappears too
                        sweepAngle: Math.max(0.01, 360 * audio.arcFrac)
                    }

                }

            }

            // Position under the mouse (hover only): faint dot on the rim
            Item {
                anchors.centerIn: parent
                rotation: 360 * audio.scrubFrac
                visible: audio.scrubHover && !audio.scrubbing && AudioState.canSeek

                Rectangle {
                    x: -width / 2
                    y: -audio.rimRadius - height / 2
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.text
                    opacity: 0.55
                }

            }

            // Handle at the end of the arc, grows on hover/drag
            Item {
                anchors.centerIn: parent
                rotation: 360 * audio.arcFrac
                visible: AudioState.length > 0

                Rectangle {
                    x: -width / 2
                    y: -audio.rimRadius - height / 2
                    width: 11
                    height: 11
                    radius: width / 2
                    color: Theme.text
                    border.width: 2
                    border.color: Theme.accent
                    scale: audio.scrubK * (audio.scrubbing ? 1.2 : 1)

                    Behavior on scale {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutBack
                        }

                    }

                }

            }

            // Seeking: grab the rim and drag in a circle (the record turns along), mouse wheel = 5 s
            MouseArea {
                id: scrub

                readonly property real c: width / 2
                property real lastAngle: 0

                function dist(x, y) {
                    return Math.hypot(x - c, y - c);
                }

                // Angle in degrees, 0 = top, clockwise
                function angle(x, y) {
                    const a = Math.atan2(x - c, c - y) * 180 / Math.PI;
                    return a < 0 ? a + 360 : a;
                }

                function onRim(x, y) {
                    const d = dist(x, y);
                    return d >= audio.coverSize / 2 - 18 && d <= c;
                }

                anchors.centerIn: parent
                width: audio.coverSize + 16
                height: width
                enabled: AudioState.canSeek
                hoverEnabled: true
                cursorShape: audio.scrubHover || pressed ? Qt.PointingHandCursor : Qt.ArrowCursor
                onEnabledChanged: {
                    audio.scrubHover = false;
                    audio.scrubbing = false;
                }
                onExited: audio.scrubHover = false
                onPressed: (mouse) => {
                    if (!onRim(mouse.x, mouse.y)) {
                        mouse.accepted = false;
                        return ;
                    }
                    lastAngle = angle(mouse.x, mouse.y);
                    audio.scrubFrac = lastAngle / 360;
                    audio.holdFrac = -1;
                    audio.scrubbing = true;
                }
                onPositionChanged: (mouse) => {
                    const a = angle(mouse.x, mouse.y);
                    if (!pressed) {
                        audio.scrubHover = onRim(mouse.x, mouse.y);
                        if (audio.scrubHover)
                            audio.scrubFrac = a / 360;

                        return ;
                    }
                    // Turn the record along (shortest way over the 0 degree seam)
                    const delta = ((a - lastAngle + 540) % 360) - 180;
                    lastAngle = a;
                    coverMask.rotation = (coverMask.rotation + delta + 360) % 360;
                    // Do not jump from end to start over the seam on top: stay at the nearer end
                    let f = a / 360;
                    if (Math.abs(f - audio.scrubFrac) > 0.5)
                        f = audio.scrubFrac > 0.5 ? 1 : 0;

                    audio.scrubFrac = f;
                }
                onReleased: (mouse) => {
                    if (!audio.scrubbing)
                        return ;

                    audio.seekToFrac(audio.scrubFrac);
                    audio.scrubbing = false;
                    audio.scrubHover = onRim(mouse.x, mouse.y);
                }
                onCanceled: audio.scrubbing = false
                onWheel: (wheel) => {
                    if (dist(wheel.x, wheel.y) > c) {
                        wheel.accepted = false;
                        return ;
                    }
                    const step = (wheel.angleDelta.y > 0 ? 5 : -5) / AudioState.length;
                    audio.seekToFrac(audio.shownFrac + step);
                }
            }

        }

    }

    SwitchArrow {
        audio: coverBlock.audio
        dir: -1
        anchors.left: parent.left
        anchors.leftMargin: -6
        anchors.verticalCenter: parent.verticalCenter
    }

    SwitchArrow {
        audio: coverBlock.audio
        dir: 1
        anchors.right: parent.right
        anchors.rightMargin: -6
        anchors.verticalCenter: parent.verticalCenter
    }

    // Playing time in the free corners below the ring: elapsed on the left, length on the right (click: remaining time)
    Text {
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.bottom: parent.bottom
        visible: AudioState.positionKnown
        opacity: audio.stagger(1) * audio.slideFade
        text: audio.fmtTime(AudioState.length > 0 ? audio.shownFrac * AudioState.length : AudioState.position)
        color: audio.scrubbing ? Theme.accent : Theme.text
        font.family: Theme.fontUi
        font.features: Theme.tabular
        font.pixelSize: Theme.sizeBody
        font.bold: true

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.bottom: parent.bottom
        visible: AudioState.length > 0
        opacity: audio.stagger(1) * audio.slideFade
        text: audio.showRemaining ? "-" + audio.fmtTime(AudioState.length - audio.shownFrac * AudioState.length) : audio.fmtTime(AudioState.length)
        color: remainMouse.containsMouse ? Theme.text : Theme.textDim
        font.family: Theme.fontUi
        font.features: Theme.tabular
        font.pixelSize: Theme.sizeBody

        MouseArea {
            id: remainMouse

            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: audio.showRemaining = !audio.showRemaining
        }

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

    }

}
