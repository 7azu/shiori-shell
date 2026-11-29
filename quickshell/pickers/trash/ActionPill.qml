import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

Rectangle {
    id: pill

    property string glyph: ""
    property string label: ""
    property bool showLabel: false
    property bool danger: false
    property bool armed: false
    readonly property color accent: danger ? Theme.bad : WalColors.color4

    signal clicked()

    implicitWidth: pillRow.implicitWidth + 18
    width: implicitWidth
    height: 28
    radius: height / 2
    clip: true
    color: armed || pillArea.containsMouse ? WalColors.withAlpha(accent, 0.9) : WalColors.withAlpha(WalColors.color7, 0.09)
    scale: pillArea.pressed ? 0.92 : 1

    Row {
        id: pillRow

        anchors.centerIn: parent
        spacing: pill.showLabel ? 6 : 0

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.glyph
            font.family: Theme.font
            font.pixelSize: 12
            color: pill.armed || pillArea.containsMouse ? WalColors.color0 : WalColors.withAlpha(WalColors.color7, 0.7)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: pill.showLabel
            text: pill.label
            font.family: Theme.font
            font.pixelSize: 11
            color: pill.armed || pillArea.containsMouse ? WalColors.color0 : WalColors.withAlpha(WalColors.color7, 0.7)
        }

    }

    MouseArea {
        id: pillArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }

    Behavior on width {
        Springy {
        }

    }

    Behavior on scale {
        Springy {
        }

    }

    Behavior on color {
        ColorAnimation {
            duration: 130
        }

    }

}
