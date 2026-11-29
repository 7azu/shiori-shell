import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Small button for the download card
Rectangle {
    id: btn

    property string label: ""
    property bool primary: false
    property bool active: true
    property color accent: WalColors.color4

    signal clicked()

    implicitWidth: btnText.implicitWidth + 44
    implicitHeight: 38
    radius: height / 2
    opacity: active ? 1 : 0.4
    color: primary ? (btnMouse.containsMouse ? accent : WalColors.withAlpha(accent, 0.85)) : (btnMouse.containsMouse ? WalColors.withAlpha(WalColors.color7, 0.16) : WalColors.withAlpha(WalColors.color7, 0.08))
    border.width: primary ? 0 : 1
    border.color: WalColors.withAlpha(WalColors.color7, 0.15)
    scale: btnMouse.pressed ? 0.94 : (btnMouse.containsMouse && active ? 1.05 : 1)

    Text {
        id: btnText

        anchors.centerIn: parent
        text: btn.label
        font.family: Theme.font
        font.pixelSize: 13
        font.bold: true
        color: btn.primary ? WalColors.color0 : WalColors.color7
    }

    MouseArea {
        id: btnMouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.active
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutBack
            easing.overshoot: 1.6
        }

    }

    Behavior on color {
        ColorAnimation {
            duration: 120
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.durations.fast
        }

    }

}
