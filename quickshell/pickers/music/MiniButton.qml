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

Rectangle {
    id: mb

    required property string label
    required property string description
    property bool icon: false
    property bool danger: false

    signal clicked()

    implicitWidth: icon ? implicitHeight : buttonLabel.implicitWidth + Theme.px(20)
    implicitHeight: Theme.px(28)
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: buttonMouse.containsMouse ? (danger ? Theme.tint(Theme.bad, 0.14) : Theme.glassHover) : Theme.card
    Accessible.role: Accessible.Button
    Accessible.name: description
    Accessible.onPressAction: clicked()

    Text {
        id: buttonLabel

        anchors.centerIn: parent
        text: mb.label
        font.family: mb.icon ? Theme.font : Theme.fontUi
        font.pixelSize: mb.icon ? Theme.sizeLarge : Theme.sizeLabel
        color: buttonMouse.containsMouse && mb.danger ? Theme.bad : Theme.text
    }

    MouseArea {
        id: buttonMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mb.clicked()
    }

    Controls.ToolTip.text: description
    Controls.ToolTip.delay: Appearance.anim.durations.slow
    Controls.ToolTip.visible: buttonMouse.containsMouse && !buttonMouse.pressed

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.durations.fast
        }
    }
}
