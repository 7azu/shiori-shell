import "../services"
import QtQuick

// Stands in for the folded icons of the group while the bar is crowded (BarFold): three dots, a click opens
// the icons. A dot below it like the keep-awake dot of ScreenToggle when one of the hidden icons has news
// (battery low, a sync running or failed), so nothing important hides behind it.
// Part of BarIconGroup (the group's pill marks it on hover like the other icons).
BarIcon {
    id: root

    readonly property bool batteryLow: BatteryState.hasBattery && !BatteryState.charging && BatteryState.percent <= BatteryState.warnLevels[0]
    readonly property bool syncFailed: SyncState.hasEntries && SyncState.failedEntry !== null
    readonly property bool syncRunning: SyncState.hasEntries && SyncState.running
    readonly property bool news: batteryLow || syncFailed || syncRunning
    readonly property color newsColor: batteryLow ? BatteryState.levelColor() : (syncFailed ? Theme.warn : Theme.accent)

    contentWidth: glyph.implicitWidth
    acceptedButtons: Qt.LeftButton
    // Comes in only once the icons have made room, goes before they come back (see BarIcon.opacity)
    opacity: Math.max(0, (reveal - 0.6) / 0.4)

    BarGlyph {
        id: glyph

        anchors.centerIn: parent
        text: "\u{F01D8}"
        font.pixelSize: 16
        hot: root.hovered
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 13
        width: 4
        height: 4
        radius: 2
        color: root.newsColor
        opacity: root.news ? 1 : 0
        scale: root.news ? 1 : 0.4

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Appearance.anim.durations.fast
                easing.type: Easing.OutCubic
            }

        }

    }

}
