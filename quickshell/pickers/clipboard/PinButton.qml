import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// The pin of a text row: a quiet accent pin when pinned; on the selected row a round button that
// pins or unpins. A new pin pops in with a little overshoot.
Item {
    id: pinBtn

    property bool pinned: false
    property bool active: false
    property real pop: pinned ? 1 : 0

    signal clicked()

    width: active || pinned ? 20 : 0
    height: 20
    visible: active || pinned || pop > 0.01

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: pinArea.containsMouse ? WalColors.withAlpha(WalColors.color4, 0.9) : (pinBtn.pinned ? WalColors.withAlpha(WalColors.color4, 0.18) : WalColors.withAlpha(WalColors.color0, 0.4))
        opacity: pinBtn.active ? 1 : 0

        Behavior on opacity {
            Smooth {
                duration: 160
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }

        }

    }

    Text {
        anchors.centerIn: parent
        text: "󰐃"
        font.family: Theme.font
        font.pixelSize: 11
        color: pinArea.containsMouse ? WalColors.color0 : (pinBtn.pinned ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.55))
        opacity: pinBtn.active || pinBtn.pinned ? 1 : 0
        scale: pinBtn.pinned ? 0.85 + 0.15 * pinBtn.pop : 1
        rotation: pinBtn.pinned ? 0 : 35

        Behavior on rotation {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutBack
            }

        }

        Behavior on opacity {
            Smooth {
                duration: 160
            }

        }

    }

    MouseArea {
        id: pinArea

        anchors.fill: parent
        enabled: pinBtn.active
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pinBtn.clicked()
    }

    Behavior on pop {
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutBack
            easing.overshoot: 3
        }

    }

    Behavior on width {
        Smooth {
            duration: 160
        }

    }

}
