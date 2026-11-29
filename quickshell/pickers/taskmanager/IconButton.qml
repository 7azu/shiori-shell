import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Small round icon button of the task manager list (close ✕); shiftHeld = Shift was held on the click.
Rectangle {
    id: btn

    property string glyph: ""
    property bool danger: false
    property real size: 20
    property bool shiftHeld: false

    signal clicked()

    width: size
    height: size
    radius: size / 2
    color: btnArea.containsMouse ? WalColors.withAlpha(danger ? WalColors.color1 : WalColors.color4, 0.9) : WalColors.withAlpha(WalColors.color0, 0.4)
    scale: btnArea.pressed ? 0.9 : 1

    Text {
        anchors.centerIn: parent
        text: btn.glyph
        font.family: Theme.font
        font.pixelSize: btn.size * 0.42
        color: btnArea.containsMouse ? WalColors.color0 : WalColors.withAlpha(WalColors.color7, 0.55)
    }

    MouseArea {
        id: btnArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            btn.shiftHeld = (mouse.modifiers & Qt.ShiftModifier) !== 0;
            btn.clicked();
        }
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
