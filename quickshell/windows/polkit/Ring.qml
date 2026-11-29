import "../../services"
import QtQuick

// Building block of the polkit dialog (PolkitDialog.qml in this folder): the ring around the lock.
// A ring of fine dots around the lock with a bright head running round like a comet: slowly while
// waiting, fast while polkit checks. It draws itself when the card opens, flashes on a wrong
// password and lights up all the way round on success.
Item {
    id: r

    required property var dialog
    readonly property int n: 40
    // Angle of the comet's head in turns, integrated, so a change of speed never jumps
    property real head: 0
    property real speed: dialog.auth.checking ? 1.1 : 0.16
    // 0..1 how much of the ring has been drawn (opening)
    readonly property real drawn: dialog.part(0.05)
    // 0..1 a red flash, and the light that runs all the way round on success
    property real flashK: 0
    property real fill: 0

    function flash() {
        flashAnim.restart();
    }

    function complete() {
        fillAnim.restart();
    }

    // A new request starts with an unlit ring (the last one may have ended lit all the way round)
    function reset() {
        fillAnim.stop();
        flashAnim.stop();
        fill = 0;
        flashK = 0;
    }

    FrameAnimation {
        running: dialog.visible
        onTriggered: r.head = (r.head + Math.min(frameTime, 0.05) * r.speed) % 1
    }

    Repeater {
        model: r.n

        delegate: Rectangle {
            required property int index
            readonly property real at: index / r.n
            // Distance behind the head (0 = the head, towards 1 = the tail end)
            readonly property real behind: ((r.head - at) % 1 + 1) % 1
            readonly property real comet: Math.pow(Math.max(0, 1 - behind / 0.3), 2)
            readonly property bool isDrawn: at <= r.drawn
            readonly property bool isFilled: at <= r.fill

            x: r.width / 2 + Math.sin(at * 2 * Math.PI) * (r.width / 2 - 2) - width / 2
            y: r.height / 2 - Math.cos(at * 2 * Math.PI) * (r.height / 2 - 2) - height / 2
            width: Theme.px(2) * (1 + 0.5 * comet)
            height: width
            radius: width / 2
            color: r.flashK > 0.01 ? Theme.bad : (isFilled || comet > 0.05 ? dialog.tone : Theme.text)
            opacity: !isDrawn ? 0 : Math.max(isFilled ? 0.95 : 0.16 + 0.1 * dialog.keyKick, comet, r.flashK)
        }

    }

    NumberAnimation {
        id: flashAnim

        target: r
        property: "flashK"
        from: 1
        to: 0
        duration: 700
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: fillAnim

        target: r
        property: "fill"
        from: 0
        to: 1.001
        duration: 520
        easing.type: Easing.InOutCubic
    }

}
