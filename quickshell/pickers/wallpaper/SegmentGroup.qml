import "../../common"
import "../../services"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Segment group of the filter bar: pill with a symbol in front and the options after it.
// multi: false = one choice with a gliding marker (like tabs), true = several on/off
Rectangle {
    id: seg

    property string glyph: ""
    property var options: []
    property var active: [] // keys of the active options
    property bool multi: false
    readonly property int activeIndex: {
        for (let i = 0; i < options.length; ++i) {
            if (active.includes(options[i].key))
                return i;

        }
        return -1;
    }

    signal picked(var key)

    width: segRow.implicitWidth + 6
    height: 30
    radius: height / 2
    color: WalColors.withAlpha(WalColors.color7, 0.08)
    border.width: 1
    border.color: WalColors.withAlpha(WalColors.color2, 0.22)

    // Gliding marker (single choice only); the width follows, because the labels differ in length
    Rectangle {
        id: segMarker

        // count in the condition: itemAt reports no change, the binding has to run again
        // as soon as the Repeater has created its options
        readonly property Item target: seg.activeIndex >= 0 && segRepeater.count > seg.activeIndex ? segRepeater.itemAt(seg.activeIndex) : null
        // Only animate after the build, otherwise the marker glides in from the left when opening
        property bool ready: false

        Component.onCompleted: Qt.callLater(() => {
            ready = true;
        })

        visible: !seg.multi && target !== null
        x: target ? segRow.x + target.x : 0
        y: 3
        width: target ? target.width : 0
        height: seg.height - 6
        radius: height / 2
        color: Theme.accentSoft
        border.width: 1
        border.color: Theme.tint(Theme.accent, 0.3)

        Behavior on x {
            enabled: segMarker.ready

            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }

        }

        Behavior on width {
            enabled: segMarker.ready

            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }

        }

    }

    Row {
        id: segRow

        x: 3
        height: seg.height

        Text {
            width: 30
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: seg.glyph
            font.family: Theme.font
            font.pixelSize: 14
            color: WalColors.withAlpha(WalColors.color7, 0.45)
        }

        Repeater {
            id: segRepeater

            model: seg.options

            delegate: Item {
                id: opt

                required property var modelData
                readonly property bool on: seg.active.includes(modelData.key)

                width: optText.implicitWidth + 24
                height: seg.height

                // Multiple choice: every active option has its own marker
                Rectangle {
                    visible: seg.multi
                    anchors.fill: parent
                    anchors.topMargin: 3
                    anchors.bottomMargin: 3
                    anchors.leftMargin: 1
                    anchors.rightMargin: 1
                    radius: height / 2
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.tint(Theme.accent, 0.3)
                    opacity: opt.on ? 1 : 0
                    scale: opt.on ? 1 : 0.85

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 180
                        }

                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: 240
                            easing.type: Easing.OutBack
                        }

                    }

                }

                Text {
                    id: optText

                    anchors.centerIn: parent
                    text: opt.modelData.label
                    font.family: Theme.font
                    font.pixelSize: Theme.sizeBody
                    font.bold: opt.on
                    color: opt.on ? Theme.accent : (optMouse.containsMouse ? Theme.text : Theme.textDim)

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                MouseArea {
                    id: optMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(opt.modelData.key)
                }

            }

        }

    }

}
