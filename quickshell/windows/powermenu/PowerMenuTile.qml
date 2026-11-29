import "../../services"
import Qt5Compat.GraphicalEffects as GE
import QtQuick

// Building block of the power menu (used by PowerMenuDock.qml): one action tile (icon, name, hover,
// enter/exit animation); state stays in the core, reached via menu.
Item {
    id: btn

    required property var menu
    required property var modelData
    required property int index
    // During the opening every tile arrives unselected; the selection lights up after (menu.selectionOn)
    readonly property bool isCurrent: menu.selectionOn && menu.currentIndex === index
    readonly property bool isArmed: menu.armedIndex === index
    // Warning color for the countdown, otherwise accent
    readonly property color tone: isArmed ? WalColors.color1 : WalColors.color4
    // Opening animation: enter = the tile rises + fades in, reveal = icon/name after it
    property real enter: 1
    property real reveal: 1
    // Middle tiles first, outer ones after (symmetric from the middle outward)
    readonly property int delay: 30 + Math.abs(index - (menu.actions.length - 1) / 2) * 80

    function hoverSelect() {
        if (menu.armedIndex < 0 && !menu.intro.running && menu.currentIndex !== index)
            menu.currentIndex = index;

    }

    width: menu.cardW
    height: menu.cardH
    z: isCurrent ? 10 : 1
    scale: btnMouse.pressed ? 0.97 : (isCurrent ? 1.05 : 1)
    opacity: enter

    transform: Translate {
        y: (1 - btn.enter) * 48
    }

    Connections {
        function onRunningChanged() {
            if (menu.intro.running) {
                btn.enter = 0;
                btn.reveal = 0;
                exitAnim.stop();
                enterAnim.restart();
            }
        }

        target: menu.intro
    }

    Connections {
        function onRunningChanged() {
            if (menu.outro.running) {
                enterAnim.stop();
                exitAnim.restart();
            }
        }

        target: menu.outro
    }

    // Reverse of opening: outer tiles sink away first, then the inner ones
    SequentialAnimation {
        id: exitAnim

        PauseAnimation {
            duration: Math.max(0, (150 - btn.delay) * 0.7)
        }

        NumberAnimation {
            target: btn
            property: "enter"
            to: 0
            duration: 160
            easing.type: Easing.InCubic
        }

    }

    SequentialAnimation {
        id: enterAnim

        PauseAnimation {
            duration: btn.delay
        }

        ParallelAnimation {
            // Easing out softly, no bounce
            NumberAnimation {
                target: btn
                property: "enter"
                to: 1
                duration: 520
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1]
            }

            // Icon and name follow closely: a longer wait showed empty boxes for a few frames
            SequentialAnimation {
                PauseAnimation {
                    duration: 70
                }

                NumberAnimation {
                    target: btn
                    property: "reveal"
                    to: 1
                    duration: 380
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: btn.isCurrent ? menu.surfaceHi : menu.surface
        border.width: 1
        border.color: btn.isCurrent ? WalColors.withAlpha(btn.tone, 0.9) : WalColors.withAlpha(WalColors.color7, 0.08)

        Behavior on color {
            ColorAnimation {
                duration: 200
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: 200
            }

        }

    }

    Column {
        anchors.centerIn: parent
        spacing: 18

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 52
            height: 52
            opacity: btn.reveal
            scale: 0.7 + 0.3 * btn.reveal

            Image {
                id: iconImg

                anchors.fill: parent
                source: btn.modelData.icon
                sourceSize.width: 52
                sourceSize.height: 52
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
                visible: false
            }

            GE.ColorOverlay {
                anchors.fill: iconImg
                source: iconImg
                color: btn.isCurrent ? btn.tone : WalColors.withAlpha(WalColors.color7, 0.4)

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }

                }

            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.modelData.label
            opacity: btn.reveal

            transform: Translate {
                y: (1 - btn.reveal) * 8
            }
            font.family: Theme.fontUi
            font.pixelSize: 14
            font.weight: Font.Medium
            font.letterSpacing: 0.4
            color: btn.isCurrent ? WalColors.color7 : WalColors.withAlpha(WalColors.color7, 0.45)

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }

            }

        }

    }

    MouseArea {
        id: btnMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // During the intro the tiles rise under a resting cursor ->
        // that is no real hover, otherwise the selection jumps right after opening
        onEntered: btn.hoverSelect()
        onPositionChanged: btn.hoverSelect()
        onClicked: menu.trigger(btn.index)
    }

    Behavior on scale {
        NumberAnimation {
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.outQuint
        }

    }

}
