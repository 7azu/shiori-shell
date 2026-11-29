import "../../services"
import QtQuick

// Part of the workspace indicator in the bar (Workspaces.qml in this folder):
// the thin line between the workspaces and the tablet tile.
// State and logic stay in the core, reached via ws.
Item {
    id: tabletSeparator

    required property var ws

    property real side: ws.tabletWorkspaceFocused ? -1 : 1

    visible: ws.tabletK > 0.001
    width: 13 * ws.tabletK
    height: 40

    transform: Translate {
        x: tabletSeparator.side * ws.gapShift
    }

    Behavior on side {
        NumberAnimation {
            duration: 510
            easing.type: Easing.BezierSpline
            // soft start and end (middle way between Material "standard" and easeInOutSine)
            easing.bezierCurve: Appearance.anim.curves.inOutSoft
        }

    }

    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: 20 * (0.5 + 0.5 * ws.tabletK)
        opacity: ws.tabletK
        color: WalColors.withAlpha(WalColors.color2, 0.35)
    }

}
