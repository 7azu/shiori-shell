import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Part of the task manager (AppPicker.qml in this folder): empty state (nothing running / nothing found).
// State and logic stay in the core, reached via picker.
Item {
    id: emptyState

    required property var picker

    width: parent.width
    height: picker.isEmpty ? 150 : 0
    opacity: picker.isEmpty ? 1 : 0
    visible: height > 0.5
    clip: true

    Column {
        anchors.centerIn: parent
        spacing: 10

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "◌"
            font.pixelSize: 36
            color: WalColors.withAlpha(WalColors.color7, 0.2)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: PickerManager.searchText === "" ? "Nothing running" : "Nothing found"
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
