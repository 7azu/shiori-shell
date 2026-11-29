import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

Transition {
    property int delay: 0

    SequentialAnimation {
        PauseAnimation {
            duration: delay
        }

        NumberAnimation {
            properties: "x,y"
            duration: 380
            easing.bezierCurve: Appearance.anim.curves.outQuint
        }

    }

}
