import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): options row at the bottom (the picker's OptionChips).
// State and logic stay in the core, reached via picker.
Item {
    id: footer

    required property var picker
    property alias optionsData: optionsRow.data

    x: picker.pad
    y: picker.panel.height - picker.pad - height
    width: picker.innerWidth
    height: 26

    Row {
        id: optionsRow

        // Options without pills (OptionChip): air in between replaces the borders
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16
    }

}
