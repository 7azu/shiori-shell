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

// Part of the music picker (MusicPicker.qml in this folder): round queue button next to the search (count, pulse when a song lands).
// State and logic stay in the core, reached via picker.
Rectangle {
    id: queueTrigger

    required property var picker
    property alias queueIconItem: queueIcon
    property alias queuePulseAnim: queuePulse

    property real landingScale: 1

    objectName: "musicQueueTrigger"
    anchors.right: picker.searchBar.left
    anchors.rightMargin: Theme.gapSmall
    anchors.verticalCenter: picker.searchBar.verticalCenter
    width: queueTriggerContent.implicitWidth + Theme.px(24)
    height: Theme.px(38)
    radius: height / 2
    color: picker.queueOpen ? Theme.accentSoft : (queueTriggerMouse.containsMouse ? Theme.cardHover : Theme.card)
    border.color: picker.queueOpen ? Theme.tint(Theme.accent, 0.48) : Theme.stroke
    opacity: picker.tabIn * (1 - picker.addT)
    visible: opacity > 0.01
    enabled: picker.canToggleQueue
    scale: queueTrigger.landingScale * (queueTriggerMouse.pressed ? 0.95 : 1)
    Accessible.role: Accessible.Button
    Accessible.name: (picker.queueOpen ? "Close queue" : "Open queue") + ", " + picker.queue.length + " songs"
    Accessible.onPressAction: picker.toggleQueueView()

    Row {
        id: queueTriggerContent

        anchors.centerIn: parent
        spacing: Theme.px(7)

        Text {
            id: queueIcon

            anchors.verticalCenter: parent.verticalCenter
            text: "󰲸"
            font.family: Theme.font
            font.pixelSize: Theme.px(17)
            color: picker.queueOpen || picker.queue.length > 0 ? Theme.accent : Theme.text
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: picker.searchBar.x >= Theme.px(142)
            text: "Queue"
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeLarge
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: picker.queue.length > 0
            text: picker.queue.length
            font.family: Theme.fontUi
            font.features: Theme.tabular
            font.pixelSize: Theme.sizeLabel
            color: Theme.accent
        }
    }

    MouseArea {
        id: queueTriggerMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: picker.toggleQueueView()
    }

    Controls.ToolTip.text: picker.queueOpen ? "Close queue (Alt+Q)" : "Open queue (Alt+Q)"
    Controls.ToolTip.delay: Appearance.anim.durations.slow
    Controls.ToolTip.visible: queueTriggerMouse.containsMouse && !queueTriggerMouse.pressed

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.durations.fast
        }
    }

    SequentialAnimation {
        id: queuePulse

        NumberAnimation {
            target: queueTrigger
            property: "landingScale"
            to: 1.10
            duration: Appearance.anim.durations.fast / 2
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: queueTrigger
            property: "landingScale"
            to: 1
            duration: Appearance.anim.durations.fast
            easing.type: Easing.OutCubic
        }
    }
}
