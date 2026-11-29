import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the trash picker (TrashPicker.qml in this folder): empty state (floating bin, "Trash is empty" / "Nothing found").
// State and logic stay in the core, reached via picker.
Item {
    required property var picker

    width: parent.width
    height: picker.isEmpty ? 190 : 0
    opacity: picker.isEmpty ? 1 : 0
    visible: height > 0.5
    clip: true

    Column {
        anchors.centerIn: parent
        spacing: 16

        TrashCan {
            id: bigCan

            anchors.horizontalCenter: parent.horizontalCenter
            size: 54
            tint: WalColors.withAlpha(WalColors.color7, 0.28)
            lid: TrashState.emptying ? 34 : 0

            SequentialAnimation on floatY {
                running: picker.isEmpty && picker.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: -4
                    duration: 1700
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    to: 0
                    duration: 1700
                    easing.type: Easing.InOutSine
                }

            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: TrashState.emptying ? "Emptying…" : (TrashState.entries.length === 0 ? "Trash is empty" : "Nothing found")
            font.family: picker.mono
            font.pixelSize: 12
            color: WalColors.withAlpha(WalColors.color7, 0.38)
        }

    }

    Behavior on height {
        Smooth {
        }

    }

    Behavior on opacity {
        Smooth {
            duration: 220
        }

    }

}
