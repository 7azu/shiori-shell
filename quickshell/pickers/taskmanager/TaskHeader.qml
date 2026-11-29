import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Part of the task manager (AppPicker.qml in this folder): header: search field (keyboard handling) + sort control.
// State and logic stay in the core, reached via picker.
Item {
    id: header

    required property var picker
    property alias searchField: searchInput

    width: parent.width
    height: 44

    SearchField {
        id: searchInput

        anchors.left: parent.left
        anchors.right: segmented.left
        anchors.rightMargin: 12
        height: parent.height
        placeholder: "Search apps…"
        text: PickerManager.searchText
        onTextChanged: PickerManager.searchText = text
        onKeyPressed: (event) => {
            // Ctrl+J/K = arrow down/up, the same in all pickers (PickerManager.navKey)
            const key = PickerManager.navKey(event);
            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0 && key === event.key;
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
            switch (key) {
            case Qt.Key_Escape:
                if (text !== "")
                    text = "";
                else
                    PickerManager.close();
                event.accepted = true;
                break;
            case Qt.Key_Tab:
            case Qt.Key_Backtab:
                // Standalone picker (not in the tab bundle): Tab switches its own
                // tabs Recent/CPU/RAM, like Ctrl+Left/Right
                picker.cycleSort(shift || key === Qt.Key_Backtab ? -1 : 1);
                event.accepted = true;
                break;
            case Qt.Key_Down:
                picker.moveVertical(1);
                event.accepted = true;
                break;
            case Qt.Key_Up:
                picker.moveVertical(-1);
                event.accepted = true;
                break;
            case Qt.Key_Left:
                if (ctrl) {
                    picker.cycleSort(-1);
                    event.accepted = true;
                } else if (picker.zone === "strip" && picker.showStrip) {
                    picker.moveHorizontal(-1);
                    event.accepted = true;
                }
                break;
            case Qt.Key_Right:
                if (ctrl) {
                    picker.cycleSort(1);
                    event.accepted = true;
                } else if (picker.zone === "strip" && picker.showStrip) {
                    picker.moveHorizontal(1);
                    event.accepted = true;
                }
                break;
            // Ctrl+H/L = left/right in the workspace strip (as in the clipboard image strip).
            // Local instead of in navKey: other pickers may use Ctrl+H/L differently
            case Qt.Key_H:
            case Qt.Key_L:
                if (ctrl) {
                    if (picker.zone === "strip" && picker.showStrip)
                        picker.moveHorizontal(key === Qt.Key_L ? 1 : -1);

                    event.accepted = true;
                }
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                picker.activateCurrent(shift);
                event.accepted = true;
                break;
            case Qt.Key_D:
                if (ctrl) {
                    picker.closeCurrent(shift);
                    event.accepted = true;
                }
                break;
            }
        }
    }

    // iOS-style segmented control with springy pill (sorting)
    PillSegmented {
        id: segmented

        anchors.right: parent.right
        height: parent.height
        segW: 66
        current: picker.sortMode
        options: picker.sortModel
        onPicked: (key) => {
            picker.setSort(key);
            searchInput.forceActiveFocus();
        }
    }

}
