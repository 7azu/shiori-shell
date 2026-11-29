import "../../common"
import "../../services"
import "../parts"
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Io

// Part of the VPN globe (pickers/VpnGlobe.qml): status line below the globe.
// State and logic stay in the core, reached via globe.
Column {
    required property var globe

    visible: globe.showStatus
    anchors.horizontalCenter: parent.horizontalCenter
    y: globe.cy + globe.radius + 26
    spacing: 8
    opacity: Math.max(0, globe.appear * 2 - 1)

    Rectangle {
        readonly property var active: VpnPickerState.connections.find((c) => {
            return c.name === globe.activeName;
        })

        anchors.horizontalCenter: parent.horizontalCenter
        width: statusRow.implicitWidth + 26
        height: 28
        radius: height / 2
        color: WalColors.withAlpha(active ? Theme.good : Theme.bad, 0.1)
        border.width: 1
        border.color: WalColors.withAlpha(active ? Theme.good : Theme.bad, 0.4)

        Row {
            id: statusRow

            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: parent.parent.active ? globe.icShield : globe.icShieldOff
                font.family: Theme.font
                font.pixelSize: 13
                color: parent.parent.active ? Theme.good : Theme.bad
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: VpnPickerState.busy ? "Switching…" : (parent.parent.active ? "Connected · " + parent.parent.active.label : "Exposed")
                font.family: Theme.fontUi
                font.pixelSize: 12
                font.weight: Font.Medium
                color: parent.parent.active ? Theme.good : Theme.bad
            }

        }

    }

}
