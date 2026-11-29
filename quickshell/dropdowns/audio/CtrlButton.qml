import "../../services"
import QtQuick

// Small round control button; available=false -> faint and without click, active -> accent color + dot
Item {
    id: cb

    property real size: 34
    property real glyphSize: 15
    property string glyph: ""
    property bool available: true
    property bool active: false

    signal clicked()

    width: size
    height: size
    opacity: available ? 1 : 0.3

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.accent
        opacity: cbMouse.containsMouse && cb.available ? 0.16 : 0
        scale: cbMouse.containsMouse ? 1 : 0.7

        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutBack
            }

        }

    }

    Text {
        anchors.centerIn: parent
        text: cb.glyph
        color: cb.active || (cbMouse.containsMouse && cb.available) ? Theme.accent : Theme.textDim
        font.family: Theme.font
        font.pixelSize: cb.glyphSize
        scale: cbMouse.pressed && cb.available ? 0.85 : 1

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutBack
            }

        }

    }

    // Active dot below the symbol
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        width: 4
        height: 4
        radius: 2
        color: Theme.accent
        scale: cb.active ? 1 : 0

        Behavior on scale {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBack
            }

        }

    }

    MouseArea {
        id: cbMouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: cb.available
        cursorShape: Qt.PointingHandCursor
        onClicked: cb.clicked()
    }

}
