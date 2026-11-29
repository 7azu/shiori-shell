import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the clipboard picker (ClipboardPicker.qml in this folder): footer (pin count, Clear history with confirm timer).
// State and logic stay in the core, reached via picker.
Item {
    id: footer

    required property var picker

    width: parent.width
    height: 14 + 18

    // How many are pinned, and the keys for it
    Text {
        anchors.left: parent.left
        y: 14
        height: 18
        verticalAlignment: Text.AlignVCenter
        text: ClipboardState.pins.length > 0 ? "󰐃  " + ClipboardState.pins.length + " pinned  ·  Ctrl+P" : "Ctrl+P pins an entry"
        font.family: picker.mono
        font.pixelSize: 10
        color: WalColors.withAlpha(WalColors.color7, 0.32)
    }

    Text {
        id: wipeLabel

        anchors.right: parent.right
        y: 14
        height: 18
        verticalAlignment: Text.AlignVCenter
        text: picker.confirmWipe ? (ClipboardState.pins.length > 0 ? "Click again · pinned stay" : "Click again to clear") : "Clear history"
        font.family: picker.mono
        font.pixelSize: 10
        color: picker.confirmWipe ? WalColors.color1 : WalColors.withAlpha(WalColors.color7, wipeArea.containsMouse ? 0.75 : 0.32)

        MouseArea {
            id: wipeArea

            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (picker.confirmWipe) {
                    ClipboardState.wipe();
                    picker.confirmWipe = false;
                    wipeTimer.stop();
                } else {
                    picker.confirmWipe = true;
                    wipeTimer.restart();
                }
                picker.searchInput.forceActiveFocus();
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 160
            }

        }

    }

    Timer {
        id: wipeTimer

        interval: 2600
        onTriggered: picker.confirmWipe = false
    }

}
