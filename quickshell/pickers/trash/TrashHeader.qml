import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

// Part of the trash picker (TrashPicker.qml in this folder): header with the search field (all key handling) and the All/Files/Folders segmented control.
// State and logic stay in the core, reached via picker.
Item {
    required property var picker
    property alias searchInputField: searchInput

    width: parent.width
    height: 44

    SearchField {
        id: searchInput

        anchors.left: parent.left
        anchors.right: filterControl.left
        anchors.rightMargin: 12
        height: parent.height
        placeholder: "Search trash…"
        text: PickerManager.searchText
        onTextChanged: PickerManager.searchText = text
        onKeyPressed: (event) => {
            // Ctrl+J/K = arrow down/up, the same in all pickers (PickerManager.navKey)
            const key = PickerManager.navKey(event);
            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0 && key === event.key;
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
            event.accepted = true;
            if (key === Qt.Key_Escape) {
                if (text !== "")
                    text = "";
                else
                    PickerManager.close();
            } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
                // Standalone picker (not in the tab bundle): Tab switches its own
                // tabs All/Files/Folders, like Ctrl+Left/Right
                picker.setFilter(picker.cycle(["all", "files", "folders"], picker.filter, shift || key === Qt.Key_Backtab ? -1 : 1));
            } else if (key === Qt.Key_Down) {
                picker.move(1);
            } else if (key === Qt.Key_Up) {
                picker.move(-1);
            } else if (ctrl && key === Qt.Key_Left) {
                picker.setFilter(picker.cycle(["all", "files", "folders"], picker.filter, -1));
            } else if (ctrl && key === Qt.Key_Right) {
                picker.setFilter(picker.cycle(["all", "files", "folders"], picker.filter, 1));
            } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
                picker.restore(picker.selectedEntry);
            } else if (ctrl && key === Qt.Key_D) {
                picker.requestDelete(picker.selectedEntry);
            } else if (ctrl && key === Qt.Key_S) {
                picker.setSort(picker.cycle(["date", "name", "size", "type"], picker.sortKey, 1));
            } else if (ctrl && key === Qt.Key_R) {
                picker.setSort(picker.sortKey);
            } else if (ctrl && key === Qt.Key_E) {
                picker.requestEmpty();
            } else {
                event.accepted = false;
            }
        }
    }

    PillSegmented {
        id: filterControl

        anchors.right: parent.right
        height: parent.height
        segW: 66
        current: picker.filter
        options: [{
            "key": "all",
            "label": "All"
        }, {
            "key": "files",
            "label": "Files"
        }, {
            "key": "folders",
            "label": "Folders"
        }]
        onPicked: (key) => {
            picker.setFilter(key);
            searchInput.forceActiveFocus();
        }
    }

}
