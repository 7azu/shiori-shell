import "../../services"
import QtQuick

// Part of the power menu (PowerMenu.qml in this folder): the dock with the action tiles and the gliding
// underline; state stays in the core, reached via menu.
Item {
    id: dock

    required property var menu
    // ids the core needs (its opening/closing animations and the reset on opening target them)
    property alias selectionBarItem: selectionBar
    property alias squishAnimation: squishAnim
    property real pop: 1

    anchors.centerIn: parent
    anchors.verticalCenterOffset: 60
    width: cardRow.implicitWidth
    height: menu.cardH + 34
    opacity: pop

    Row {
        id: cardRow

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: menu.cardSpacing

        Repeater {
            model: menu.actions

            delegate: PowerMenuTile {
                menu: dock.menu
            }

        }

    }

    // --- gliding underline with a squish bounce; during the countdown it shrinks to 0 ---
    Rectangle {
        id: selectionBar

        readonly property real baseWidth: menu.cardW - 40
        property real squish: 1
        // Opening: drawn out of the middle as the selection lights up (PowerMenu intro). While it is
        // still short it also fades in and rises the last pixels to its place, so it never shows as a dot.
        property real grow: 1
        // Left edge of the current tile. Only it glides when switching; the centering depends on
        // the width and must not be animated, otherwise the line lags behind while growing/shrinking
        // (grow, countdown) and then catches up jerkily.
        property real slotX: menu.currentIndex * (menu.cardW + menu.cardSpacing)
        // true = next change of slotX without animation (reset on opening)
        property bool snap: false

        width: baseWidth * grow * (menu.armedIndex >= 0 ? 1 - menu.armProgress : 1)
        height: 2
        radius: 1
        color: menu.armedIndex >= 0 ? WalColors.color1 : WalColors.color4
        opacity: Math.min(1, grow * 3)
        anchors.top: cardRow.bottom
        anchors.topMargin: 16 + Math.max(0, 1 - grow) * 5
        x: slotX + (menu.cardW - width) / 2

        SequentialAnimation {
            id: squishAnim

            NumberAnimation {
                target: selectionBar
                property: "squish"
                to: 0.5
                duration: 140
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: selectionBar
                property: "squish"
                to: 1
                duration: Appearance.anim.durations.normal
                easing.type: Easing.OutBack
                easing.overshoot: 2.2
            }

        }

        Connections {
            function onCurrentIndexChanged() {
                squishAnim.restart();
            }

            target: menu
        }

        transform: Scale {
            origin.x: selectionBar.width / 2
            origin.y: selectionBar.height / 2
            xScale: selectionBar.squish
        }

        Behavior on slotX {
            enabled: !selectionBar.snap

            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }

        }

    }

}
