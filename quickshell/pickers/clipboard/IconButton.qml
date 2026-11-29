import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

Rectangle {
    id: btn

    property string glyph: ""
    property bool danger: false
    // On (a pinned entry's pin): accent instead of dim
    property bool lit: false
    property real size: 20

    signal clicked()

    width: size
    height: size
    radius: size / 2
    color: btnArea.containsMouse ? WalColors.withAlpha(danger ? WalColors.color1 : WalColors.color4, 0.9) : (lit ? WalColors.withAlpha(WalColors.color4, 0.3) : WalColors.withAlpha(WalColors.color0, 0.4))
    scale: btnArea.pressed ? 0.9 : 1

    Text {
        anchors.centerIn: parent
        text: btn.glyph
        font.family: Theme.font
        font.pixelSize: btn.size * 0.42
        color: btnArea.containsMouse ? WalColors.color0 : (btn.lit ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.55))
    }

    MouseArea {
        id: btnArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    Behavior on scale {
        Springy {
        }

    }

    Behavior on color {
        ColorAnimation {
            duration: 120
        }

    }

}
