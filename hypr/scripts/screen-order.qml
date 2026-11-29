import QtQuick
import Quickshell

// Probe for monitor-order.sh: prints the monitor Qt sees first (the one whose refresh rate drives all
// Qt animations) and quits.
ShellRoot {
    Component.onCompleted: console.log("FIRST_SCREEN " + (Qt.application.screens.length > 0 ? Qt.application.screens[0].name : ""))

    // Not from onCompleted: the event loop is not running there yet and the call is ignored. The probe then
    // sat until monitor-order.sh killed it after 10 s, on every start of the shell.
    Timer {
        interval: 1
        running: true
        onTriggered: Qt.quit()
    }

}
