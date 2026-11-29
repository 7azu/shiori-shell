import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the trash picker (TrashPicker.qml in this folder): footer (status message, Empty trash button with confirm countdown).
// State and logic stay in the core, reached via picker.
Item {
    required property var picker
    property alias footerTrashCan: footerCan
    property alias emptyCountdownAnimation: emptyCountdown

    width: parent.width
    height: 12 + 32

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.right: emptyButton.left
        anchors.rightMargin: 12
        y: 12
        height: 32
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideMiddle
        text: TrashState.message
        font.family: picker.mono
        font.pixelSize: 10
        color: TrashState.messageIsError ? Theme.bad : WalColors.color4

        Behavior on color {
            ColorAnimation {
                duration: 200
            }

        }

    }

    Rectangle {
        id: emptyButton

        readonly property bool enabledNow: TrashState.entries.length > 0 && !TrashState.emptying

        anchors.right: parent.right
        y: 12
        width: emptyRow.implicitWidth + 26
        height: 32
        radius: height / 2
        clip: true
        color: picker.confirmEmpty ? WalColors.withAlpha(Theme.bad, 0.14) : WalColors.withAlpha(WalColors.color7, emptyArea.containsMouse && enabledNow ? 0.12 : 0.06)
        opacity: enabledNow || TrashState.emptying ? 1 : 0.45
        scale: emptyArea.pressed && enabledNow ? 0.95 : 1

        // When the confirmation runs out, the bar melts: so you see how long it still holds
        Rectangle {
            id: countdownBar

            property real fill: 1

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * fill
            radius: parent.radius
            color: WalColors.withAlpha(Theme.bad, 0.28)
            visible: picker.confirmEmpty
        }

        Row {
            id: emptyRow

            anchors.centerIn: parent
            spacing: 8

            TrashCan {
                id: footerCan

                anchors.verticalCenter: parent.verticalCenter
                size: 16
                tint: picker.confirmEmpty ? Theme.bad : WalColors.withAlpha(WalColors.color7, 0.7)
                lid: TrashState.emptying || picker.confirmEmpty ? 34 : (emptyArea.containsMouse && emptyButton.enabledNow ? 22 : 0)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: TrashState.emptying ? "Emptying…" : (picker.confirmEmpty ? "Click again to empty" : "Empty trash")
                font.family: picker.mono
                font.pixelSize: 11
                color: picker.confirmEmpty ? Theme.bad : WalColors.withAlpha(WalColors.color7, 0.7)

                Behavior on color {
                    ColorAnimation {
                        duration: 160
                    }

                }

            }

        }

        MouseArea {
            id: emptyArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: emptyButton.enabledNow ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                picker.requestEmpty();
                picker.searchInput.forceActiveFocus();
            }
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
                duration: 160
            }

        }

    }

    NumberAnimation {
        id: emptyCountdown

        target: countdownBar
        property: "fill"
        from: 1
        to: 0
        duration: 3000
        onFinished: picker.confirmEmpty = false
    }

}
