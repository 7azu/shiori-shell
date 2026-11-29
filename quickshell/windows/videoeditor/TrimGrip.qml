import "../../services"
import QtQuick

// Handle at one end of the cut
Item {
    id: grip

    property real gripX: 0
    readonly property alias pressed: gripMouse.pressed

    signal dragged(real x)

    x: gripX - width / 2
    y: -4
    width: 18
    height: parent.height + 8

    Rectangle {
        anchors.centerIn: parent
        width: 8
        height: parent.height
        radius: 4
        color: Theme.accent
    }

    MouseArea {
        id: gripMouse

        anchors.fill: parent
        cursorShape: Qt.SizeHorCursor
        onPositionChanged: (mouse) => {
            if (pressed)
                grip.dragged(mapToItem(grip.parent, mouse.x, 0).x);

        }
    }

}
