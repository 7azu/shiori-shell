import "../services"
import QtQuick

// What the lock screen shows beside the clock and the date: the weather at the left edge (LockWeather),
// notifications and battery in the upper right corner (LockStatus). One component, because three places
// draw it and have to look the same: LockSurface (lock.qml) and the two previews of the lock screen
// that fall in while locking from the power menu (windows/powermenu/PowerMenu.qml on its monitor,
// windows/LockTransition.qml on the others). The real lock screen then takes that image over.
// Fill the whole surface with it; only on the main monitor.
Item {
    id: root

    // As in LockForeground: enter = falling in, fade = fading out when unlocking, wake = input visible
    property real enter: 1
    property real fade: 1
    property real wake: 0
    // The previews leave the notification count out: it counts from the moment the screen is locked
    property bool notifications: true
    readonly property real s: Math.min(width / 2560, height / 1440) * 0.5 + 0.5

    LockWeather {
        anchors.fill: parent
        enter: root.enter
        fade: root.fade
        wake: root.wake
    }

    LockStatus {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 40 * root.s
        enter: root.enter
        fade: root.fade
        notifications: root.notifications
    }

}
