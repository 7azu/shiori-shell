import "../../services"
import QtQuick

// Part of the power menu (PowerMenu.qml in this folder): the clock column (time, date, greeting);
// state stays in the core, reached via menu.
Column {
    id: clock

    required property var menu

    property real slide: 0

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: menu.dock.top
    anchors.bottomMargin: 72 - slide
    opacity: 1 - slide / 24
    spacing: 6

    // Fonts as in the calendar: clock in Fraunces (display cut, without the wonky forms, slightly soft),
    // everything functional in the grotesque. At 96 px a bit lighter than the calendar clock (340)
    Row {
        id: clockRow

        readonly property var serifAxes: ({
            "opsz": 144,
            "WONK": 0,
            "SOFT": 50,
            "wght": 300
        })

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Text {
            id: hourText

            text: menu.hoursText
            font.family: Theme.fontDisplay
            font.pixelSize: 96
            font.weight: 300
            font.variableAxes: clockRow.serifAxes
            font.features: {
                "tnum": 1,
                "lnum": 1
            }
            color: WalColors.color7
        }

        Text {
            anchors.baseline: hourText.baseline
            text: ":"
            font.family: Theme.fontDisplay
            font.pixelSize: 96
            font.weight: 300
            font.variableAxes: clockRow.serifAxes
            color: WalColors.color4

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: menu.open

                PauseAnimation {
                    duration: 500
                }

                NumberAnimation {
                    to: 0.25
                    duration: 160
                    easing.type: Easing.InOutQuad
                }

                PauseAnimation {
                    duration: 340
                }

                NumberAnimation {
                    to: 1
                    duration: 160
                    easing.type: Easing.InOutQuad
                }

            }

        }

        Text {
            anchors.baseline: hourText.baseline
            text: menu.minutesText
            font.family: Theme.fontDisplay
            font.pixelSize: 96
            font.weight: 300
            font.variableAxes: clockRow.serifAxes
            font.features: {
                "tnum": 1,
                "lnum": 1
            }
            color: WalColors.color7
        }

    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: menu.dateText.toUpperCase()
        font.family: Theme.fontUi
        font.pixelSize: 12
        font.weight: Font.Bold
        font.letterSpacing: 2.6
        color: WalColors.withAlpha(WalColors.color7, 0.5)
    }

    Item {
        width: 1
        height: 10
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: menu.userName !== "" ? "See you soon, " + menu.userName : "See you soon"
        font.family: Theme.fontUi
        font.pixelSize: 15
        font.weight: Font.Medium
        color: WalColors.color2
    }

}
