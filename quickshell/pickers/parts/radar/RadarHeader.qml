import "../../../common"
import "../../../services"
import QtQuick

// Part of the radar picker (pickers/parts/RadarPicker.qml): header with badge, title/subtitle, scan button and on/off switch.
// State and logic stay in the core, reached via picker.
Item {
    id: header

    required property var picker

    x: picker.pad
    y: picker.pad
    width: picker.innerWidth
    height: 44

    Rectangle {
        id: badge

        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: height / 2
        color: picker.on ? WalColors.withAlpha(WalColors.color4, 0.16) : WalColors.withAlpha(WalColors.color7, 0.06)

        Text {
            anchors.centerIn: parent
            text: picker.headerGlyph
            font.family: picker.mono
            font.pixelSize: 20
            color: picker.on ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.4)
        }

        Behavior on color {
            ColorAnimation {
                duration: 200
            }

        }

    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 12
        anchors.right: headerButtons.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: picker.title
            font.family: picker.mono
            font.pixelSize: 15
            font.bold: true
            color: WalColors.color7
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: picker.subtitle
            font.family: picker.mono
            font.pixelSize: 10
            color: WalColors.withAlpha(WalColors.color7, 0.45)
        }

    }

    Row {
        id: headerButtons

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // Scan mode on/off
        Rectangle {
            id: scanBtn

            readonly property bool active: picker.mode === "scan"

            anchors.verticalCenter: parent.verticalCenter
            width: scanRow.implicitWidth + 28
            height: 36
            radius: height / 2
            color: active ? WalColors.withAlpha(WalColors.color4, scanArea.containsMouse ? 0.3 : 0.2) : WalColors.withAlpha(WalColors.color7, scanArea.containsMouse ? 0.11 : 0.06)
            opacity: picker.on ? 1 : 0.4
            scale: scanArea.pressed ? 0.95 : 1

            Row {
                id: scanRow

                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: String.fromCodePoint(scanBtn.active ? 0xf004d : 0xf0437)
                    font.family: picker.mono
                    font.pixelSize: 15
                    color: scanBtn.active ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.7)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: scanBtn.active ? "Done" : "Scan"
                    font.family: picker.mono
                    font.pixelSize: 12
                    font.bold: scanBtn.active
                    color: scanBtn.active ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.75)
                }

            }

            MouseArea {
                id: scanArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    picker.toggleMode();
                    picker.focusSearch();
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }

            }

            Behavior on width {
                Springy {
                }

            }

            Behavior on scale {
                Springy {
                }

            }

        }

        // On/off switch
        Rectangle {
            id: powerSwitch

            anchors.verticalCenter: parent.verticalCenter
            width: 50
            height: 28
            radius: height / 2
            color: picker.on ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, powerArea.containsMouse ? 0.16 : 0.1)
            opacity: picker.available ? 1 : 0.4

            Rectangle {
                x: picker.on ? parent.width - width - 4 : 4
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                radius: height / 2
                color: picker.on ? WalColors.color0 : WalColors.withAlpha(WalColors.color7, 0.6)

                Text {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xf0425)
                    font.family: picker.mono
                    font.pixelSize: 11
                    color: picker.on ? WalColors.color4 : WalColors.color0
                }

                Behavior on x {
                    Springy {
                    }

                }

            }

            MouseArea {
                id: powerArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    picker.togglePower();
                    picker.focusSearch();
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }

            }

        }

    }

}
