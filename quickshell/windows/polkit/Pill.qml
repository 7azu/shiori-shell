import "../../common"
import "../../services"
import QtQuick

// Building block of the polkit dialog (PolkitDialog.qml in this folder): its buttons.
// A rounded button: filled = the main action in the accent. Under the pointer it grows a little,
// a soft sheen runs across it and its arrow leans forward.
Item {
    id: pill

    property string text: ""
    property string glyph: ""
    property bool filled: false
    property bool busy: false
    property real sheen: 0
    // false while the card is away or opens: a new label then has its width at once instead of growing
    // into it (the label changes before the opening starts)
    property bool animate: true

    signal clicked()

    width: row.implicitWidth + Theme.px(40)
    height: Theme.px(38)
    scale: mouse.pressed ? 0.95 : (mouse.containsMouse ? 1.04 : 1)
    onBusyChanged: {
        if (busy)
            sheenAnim.stop();

    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: pill.filled ? Theme.accent : (mouse.containsMouse ? Theme.cardHover : Theme.card)
        border.width: pill.filled ? 0 : 1
        border.color: mouse.containsMouse ? Theme.tint(Theme.text, 0.16) : Theme.stroke
        clip: true

        // The sheen: a light band that crosses once when the pointer arrives
        Rectangle {
            visible: pill.filled
            x: -width + (parent.width + width) * pill.sheen
            width: parent.height * 1.2
            height: parent.height
            opacity: Math.sin(Math.PI * pill.sheen) * 0.5
            rotation: 18

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.5
                    color: Qt.rgba(1, 1, 1, 0.55)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }

            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 160
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: 160
            }

        }

    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Theme.px(8)

        // A circling dot while polkit checks
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.px(10)
            height: Theme.px(10)
            visible: pill.busy

            Rectangle {
                x: parent.width / 2 - width / 2
                width: Theme.px(3)
                height: width
                radius: width / 2
                color: pill.filled ? Theme.onAccent : Theme.text
            }

            NumberAnimation on rotation {
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
                running: pill.busy
            }

        }

        CrossText {
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            text: pill.text
            color: pill.filled ? Theme.onAccent : Theme.text
            font.pixelSize: Theme.sizeLabel
            font.weight: Font.Medium
        }

        Text {
            id: arrow

            anchors.verticalCenter: parent.verticalCenter
            visible: pill.glyph !== "" && !pill.busy
            text: pill.glyph
            color: pill.filled ? Theme.onAccent : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.px(14)

            transform: Translate {
                x: mouse.containsMouse ? Theme.px(3) : 0

                Behavior on x {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }

                }

            }

        }

    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
        onContainsMouseChanged: {
            if (containsMouse && pill.filled && !pill.busy)
                sheenAnim.restart();

        }
    }

    NumberAnimation {
        id: sheenAnim

        target: pill
        property: "sheen"
        from: 0
        to: 1
        duration: 650
        easing.type: Easing.InOutCubic
    }

    Behavior on scale {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }

    }

    Behavior on width {
        enabled: pill.animate

        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }

    }

}
