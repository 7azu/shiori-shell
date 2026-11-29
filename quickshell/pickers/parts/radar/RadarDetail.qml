import "../../../services"
import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): detail line of the selected entry (or the service message).
// State and logic stay in the core, reached via picker.
Rectangle {
    id: detail

    required property var picker
    property alias actionsData: actions.data

    readonly property var n: picker.selectedItem

    x: picker.pad
    y: picker.radar.y + picker.radar.height + 4
    width: picker.innerWidth
    height: 60
    radius: 20
    color: WalColors.withAlpha(WalColors.color7, n ? 0.06 : (picker.notice !== "" ? 0.035 : 0))

    Behavior on color {
        ColorAnimation {
            duration: 160
        }

    }

    // Nothing selected: message or hint
    Text {
        anchors.centerIn: parent
        width: parent.width - 40
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        visible: !detail.n
        text: picker.notice
        font.family: picker.mono
        font.pixelSize: 11
        color: picker.notice !== "" ? (picker.noticeIsError ? Theme.bad : WalColors.color4) : WalColors.withAlpha(WalColors.color7, 0.38)
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        visible: detail.n !== null

        Rectangle {
            id: detailIcon

            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: height / 2
            color: detail.n && picker.isConnected(detail.n) ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.07)

            Text {
                anchors.centerIn: parent
                text: picker.glyphOf(detail.n)
                font.family: picker.mono
                font.pixelSize: 18
                color: detail.n && picker.isConnected(detail.n) ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.75)
            }

        }

        Column {
            anchors.left: detailIcon.right
            anchors.leftMargin: 12
            anchors.right: actions.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: picker.nameOf(detail.n)
                font.family: picker.mono
                font.pixelSize: 13
                font.bold: true
                color: WalColors.color7
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: {
                    const n = detail.n;
                    if (!n)
                        return "";

                    if (picker.notice !== "")
                        return picker.notice;

                    return picker.detailInfo(n);
                }
                font.family: picker.mono
                font.pixelSize: 10
                color: picker.notice !== "" ? (picker.noticeIsError ? Theme.bad : WalColors.color4) : WalColors.withAlpha(WalColors.color7, 0.45)
            }

        }

        Row {
            id: actions

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }

    }

}
