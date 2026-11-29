import "../../../services"
import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): keyboard control (the focus lies here while no input of the request is open).
// State and logic stay in the core, reached via picker.
Item {
    id: keys

    required property var picker

    focus: true
    Keys.onPressed: (event) => {
        // Ctrl+J/K = arrow down/up, the same in all pickers (PickerManager.navKey)
        const key = PickerManager.navKey(event);
        if (picker.extraKey(key, event)) {
            event.accepted = true;
            return ;
        }
        switch (key) {
        case Qt.Key_Escape:
            if (picker.prompt)
                picker.cancelPrompt();
            else if (picker.selectedKey !== "")
                picker.select("");
            else if (picker.mode === "scan")
                picker.setMode("devices");
            else
                PickerManager.close();
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
            picker.moveSelection(1);
            break;
        case Qt.Key_Left:
        case Qt.Key_Up:
            picker.moveSelection(-1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (picker.selectedItem)
                picker.activate(picker.selectedItem);
            break;
        case Qt.Key_S:
            picker.toggleMode();
            break;
        case Qt.Key_Space:
            // In scan mode: restart / stop the search
            if (picker.mode === "scan")
                picker.toggleScan();
            else
                picker.setMode("scan");
            break;
        case Qt.Key_P:
            picker.togglePower();
            break;
        case Qt.Key_Delete:
            picker.forgetSelected();
            break;
        default:
            return ;
        }
        event.accepted = true;
    }
}
