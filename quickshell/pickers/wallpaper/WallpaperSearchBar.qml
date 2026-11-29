import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the wallpaper picker (WallpaperPicker.qml in this folder): search bar with the picker switcher.
// State and logic stay in the core, reached via picker.
Rectangle {
    id: searchBar

    required property var picker
    property alias searchInputField: searchInput

    visible: picker.tabActive
    width: Math.min(picker.width * 0.4, 400)
    height: 56
    radius: height / 2
    anchors.top: parent.top
    anchors.topMargin: Math.max(picker.height * 0.08, 48)
    anchors.horizontalCenter: parent.horizontalCenter
    color: WalColors.withAlpha(WalColors.color7, 0.12)
    border.width: 2
    // Always in the accent color (not depending on focus): otherwise the border flashes briefly on a tab switch
    border.color: WalColors.withAlpha(WalColors.color4, 0.6)

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        font.family: Theme.font
        font.pixelSize: 18
        color: WalColors.withAlpha(WalColors.color7, 0.5)
    }

    TextInput {
        id: searchInput

        anchors.fill: parent
        anchors.leftMargin: 54
        anchors.rightMargin: 156
        verticalAlignment: Text.AlignVCenter
        font.family: Theme.font
        font.pixelSize: 16
        color: WalColors.color7
        text: PickerManager.searchText
        onTextChanged: {
            PickerManager.searchText = text;
            WallhavenState.setQuery(text);
        }
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: (event) => {
            // Ctrl+J/K = arrow down/up, the same in all pickers (PickerManager.navKey)
            const key = PickerManager.navKey(event);
            if (key === Qt.Key_Tab) {
                if (event.modifiers & Qt.ShiftModifier)
                    PickerManager.cycleBackward();
                else
                    PickerManager.cycle();
                event.accepted = true;
                return ;
            }
            // Arrow keys: stop a running mouse wheel animation, so it does not work against them
            if (key >= Qt.Key_Left && key <= Qt.Key_Down) {
                picker.scrollAnim.stop();
                picker.whScrollAnim.stop();
            }
            // Delete (to the trash, press twice): Del only with an empty search,
            // otherwise Del deletes characters; Ctrl+D always works
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (!picker.browsing && ((key === Qt.Key_Delete && text === "") || (key === Qt.Key_D && ctrl))) {
                picker.deleteAt(picker.grid.currentIndex);
                event.accepted = true;
                return ;
            }
            switch (key) {
            case Qt.Key_Down:
                picker.activeGrid.moveCurrentIndexDown();
                event.accepted = true;
                break;
            case Qt.Key_Up:
                picker.activeGrid.moveCurrentIndexUp();
                event.accepted = true;
                break;
            case Qt.Key_Left:
                picker.activeGrid.moveCurrentIndexLeft();
                event.accepted = true;
                break;
            case Qt.Key_Right:
                picker.activeGrid.moveCurrentIndexRight();
                event.accepted = true;
                break;
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 54
        anchors.verticalCenter: parent.verticalCenter
        text: picker.browsing ? "Search wallhaven.cc" : "Search"
        color: WalColors.withAlpha(WalColors.color7, 0.35)
        font.family: Theme.font
        font.pixelSize: 14
        visible: searchInput.text === ""
    }

    PickerSwitcher {
        id: pickerSwitcher

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        focusTarget: searchInput
    }

    Behavior on border.color {
        ColorAnimation {
            duration: 120
        }

    }

}
