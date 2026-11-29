import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the clipboard picker (ClipboardPicker.qml in this folder): header with the search field (key handling) and the All/Text/Images segmented control.
// State and logic stay in the core, reached via picker.
Item {
    id: header

    required property var picker
    property alias searchInputField: searchInput

    width: parent.width
    height: 44

    SearchField {
        id: searchInput

        anchors.left: parent.left
        anchors.right: segmented.left
        anchors.rightMargin: 12
        height: parent.height
        placeholder: "Search clipboard…"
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
                // tabs All/Text/Images, like Ctrl+Left/Right
                picker.cycleFilter(shift || key === Qt.Key_Backtab ? -1 : 1);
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
                    picker.cycleFilter(-1);
                    event.accepted = true;
                } else if (picker.zone === "images" && picker.showImages) {
                    picker.moveHorizontal(-1);
                    event.accepted = true;
                }
                break;
            case Qt.Key_Right:
                if (ctrl) {
                    picker.cycleFilter(1);
                    event.accepted = true;
                } else if (picker.zone === "images" && picker.showImages) {
                    picker.moveHorizontal(1);
                    event.accepted = true;
                }
                break;
            // Ctrl+H/L = left/right in the image strip (as in the Read tab of the language picker).
            // Local instead of in navKey: other pickers may use Ctrl+H/L differently
            case Qt.Key_H:
            case Qt.Key_L:
                if (ctrl) {
                    if (picker.zone === "images" && picker.showImages)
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
                    picker.deleteCurrent();
                    event.accepted = true;
                }
                break;
            case Qt.Key_P:
                if (ctrl) {
                    picker.pinCurrent();
                    event.accepted = true;
                }
                break;
            }
        }
    }

    // iOS-style segmented control with springy pill
    PillSegmented {
        id: segmented

        anchors.right: parent.right
        height: parent.height
        segW: 66
        current: picker.filter
        options: picker.filterModel
        onPicked: (key) => {
            picker.setFilter(key);
            searchInput.forceActiveFocus();
        }
    }

}
