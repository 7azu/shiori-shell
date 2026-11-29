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

// Part of the music picker (MusicPicker.qml in this folder): search bar with the picker switcher; in download mode the link field.
// State and logic stay in the core, reached via picker.
Rectangle {
    id: searchBar

    required property var picker
    property alias searchInputField: searchInput
    property alias linkInputField: linkInput

    readonly property string svc: MusicPickerState.serviceOf(linkInput.text)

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

    Item {
        id: searchLayer

        anchors.fill: parent

        // Magnifier or link; with a recognized link the icon of the service in the accent color
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            text: !picker.addOpen ? "󰍉" : (searchBar.svc === "spotify" ? "󰓇" : (searchBar.svc === "youtube" ? "󰗃" : (searchBar.svc === "soundcloud" ? "󰓀" : "󰌷")))
            font.family: Theme.font
            font.pixelSize: 18
            color: picker.addOpen && searchBar.svc !== "" ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.5)

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.durations.fast
                }

            }

        }

        TextInput {
            id: searchInput

            visible: !picker.addOpen
            enabled: !picker.addOpen
            anchors.fill: parent
            anchors.leftMargin: 54
            anchors.rightMargin: 156
            verticalAlignment: Text.AlignVCenter
            font.family: Theme.font
            font.pixelSize: 16
            color: WalColors.color7
            text: PickerManager.searchText
            onTextChanged: {
                // If a Spotify/SoundCloud/YouTube link is pasted: move to the download view
                if (MusicPickerState.serviceOf(text) !== "") {
                    const link = text.trim();
                    text = "";
                    picker.openAdd(link);
                    return ;
                }
                PickerManager.searchText = text;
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
                if (key >= Qt.Key_Left && key <= Qt.Key_Down)
                    picker.scrollAnim.stop();

                switch (key) {
                case Qt.Key_Down:
                    picker.grid.moveCurrentIndexDown();
                    event.accepted = true;
                    break;
                case Qt.Key_Up:
                    picker.grid.moveCurrentIndexUp();
                    event.accepted = true;
                    break;
                case Qt.Key_Left:
                    picker.grid.moveCurrentIndexLeft();
                    event.accepted = true;
                    break;
                case Qt.Key_Right:
                    picker.grid.moveCurrentIndexRight();
                    event.accepted = true;
                    break;
                }
            }
        }

        // Download mode: the same field takes the link (Enter = download, if one is running = queue)
        TextInput {
            id: linkInput

            visible: picker.addOpen
            enabled: picker.addOpen
            // Up to the picker icons, not below them (links are long and scroll to the end)
            anchors.left: parent.left
            anchors.right: pickerSwitcher.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 54
            anchors.rightMargin: 8
            verticalAlignment: Text.AlignVCenter
            font.family: Theme.font
            font.pixelSize: 16
            color: WalColors.color7
            selectionColor: WalColors.withAlpha(WalColors.color4, 0.4)
            clip: true
            selectByMouse: true
            onTextEdited: {
                if (MusicPickerState.dlPhase !== "busy")
                    MusicPickerState.dlAck();

            }
            Keys.onPressed: (event) => {
                // Tab switches the picker here too (as in the search)
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                    if (event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier))
                        PickerManager.cycleBackward();
                    else
                        PickerManager.cycle();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    picker.submitLink();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    picker.closeAdd();
                    event.accepted = true;
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 54
            anchors.right: parent.right
            anchors.rightMargin: 156
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: picker.addOpen ? "Paste a song link" : "Search"
            color: WalColors.withAlpha(WalColors.color7, 0.35)
            font.family: Theme.font
            font.pixelSize: 14
            visible: picker.addOpen ? linkInput.text === "" : searchInput.text === ""
        }

        PickerSwitcher {
            id: pickerSwitcher

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            focusTarget: picker.addOpen ? linkInput : searchInput
        }

    }

}
