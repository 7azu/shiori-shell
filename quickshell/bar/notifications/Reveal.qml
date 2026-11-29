import QtQuick

// Building block of the notification center (bar/notifications/NotificationPanel).
// Section that fades in delayed when opening and slides in slightly from the top
Item {
    id: rv

    // The panel (core): its introRun counter starts the fade-in
    required property var host
    property int delay: 0
    property real t: 1
    default property alias content: holder.data

    width: parent ? parent.width : 0
    implicitHeight: holder.childrenRect.height
    height: implicitHeight

    Item {
        id: holder

        width: parent.width
        height: childrenRect.height
        opacity: rv.t
        y: (1 - rv.t) * -10
    }

    Connections {
        function onIntroRunChanged() {
            rvAnim.restart();
        }

        target: rv.host
    }

    SequentialAnimation {
        id: rvAnim

        PropertyAction {
            target: rv
            property: "t"
            value: 0
        }

        PauseAnimation {
            duration: rv.delay
        }

        NumberAnimation {
            target: rv
            property: "t"
            to: 1
            duration: 380
            easing.type: Easing.OutCubic
        }

    }

}
