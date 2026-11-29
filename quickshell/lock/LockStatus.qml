import "../services"
import QtQuick
import Quickshell

// The upper right corner of the lock screen, the counterpart of the "LOCKED" pill on the left
// (LockForeground): which apps sent a notification since the screen was locked, and the battery on a
// laptop. Same pills as there. Only app icons and a number, never a title or a text: anybody can look
// at a locked screen.
// Data: services/LockInfoState (notifications), services/BatteryState.
Row {
    id: root

    // As in LockForeground: enter = falling in, fade = fading out when unlocking
    property real enter: 1
    property real fade: 1
    property bool notifications: true
    readonly property int pillH: Theme.px(28)
    readonly property int iconSize: Theme.px(16)
    // At most this many app icons, the newest first; the number counts all
    readonly property int maxIcons: 4

    // The main shell resolved the icon in its own process. A theme icon is looked up again here: a name
    // this instance cannot find would otherwise show as a checkerboard instead of the letter.
    function iconOf(source) {
        if (!source || !source.startsWith("image://icon/"))
            return source || "";

        return Quickshell.iconPath(source.slice(13).split("?")[0], true);
    }

    function drop(d) {
        return Math.max(0, Math.min(1, (enter - d) / (1 - d)));
    }

    spacing: Theme.px(10)
    layoutDirection: Qt.RightToLeft
    opacity: fade * drop(0.14) * 0.9

    transform: Translate {
        y: -(1 - root.drop(0.14)) * 40
    }

    // ---------- Battery (laptops) ----------
    Rectangle {
        id: battery

        readonly property int level: Math.round(BatteryState.percent)

        visible: BatteryState.hasBattery
        width: batteryRow.implicitWidth + Theme.px(24)
        height: root.pillH
        radius: height / 2
        color: WalColors.withAlpha(WalColors.color0, 0.45)
        border.width: 1
        border.color: Theme.stroke

        Row {
            id: batteryRow

            anchors.centerIn: parent
            spacing: Theme.px(7)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                // nf-md-battery-charging / battery-low / battery
                text: BatteryState.charging ? "󰂄" : (battery.level <= 15 ? "󰁺" : "󰁹")
                font.family: Theme.font
                font.pixelSize: Theme.px(12)
                color: BatteryState.charging ? Theme.good : (battery.level <= 15 ? Theme.warn : WalColors.color4)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: battery.level + "%"
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeMicro
                font.weight: Font.Bold
                font.letterSpacing: Theme.microSpacing
                font.features: Theme.tabular
                color: Theme.textDim
            }

        }

    }

    // ---------- Notifications since locking ----------
    Rectangle {
        id: pill

        readonly property var apps: root.notifications ? LockInfoState.apps : []
        readonly property int total: root.notifications ? LockInfoState.total : 0
        // The number that is written; stays while the pill fades out
        property int shownTotal: 0
        // 0 = no notifications (pill gone, takes no room), 1 = there
        property real presence: total > 0 ? 1 : 0
        // Lights up when one more arrives, then fades slowly
        property real flash: 0

        width: (content.implicitWidth + Theme.px(22)) * presence
        height: root.pillH
        radius: height / 2
        visible: presence > 0.01
        opacity: presence
        clip: true
        color: Qt.tint(WalColors.withAlpha(WalColors.color0, 0.45), WalColors.withAlpha(WalColors.color4, 0.22 * flash))
        border.width: 1
        border.color: Qt.tint(Theme.stroke, WalColors.withAlpha(WalColors.color4, 0.7 * flash))
        onTotalChanged: {
            if (total > shownTotal)
                arrive.restart();

            if (total > 0)
                shownTotal = total;

        }

        SequentialAnimation {
            id: arrive

            PropertyAction {
                target: pill
                property: "flash"
                value: 1
            }

            // the number takes a small hop
            NumberAnimation {
                target: countLabel
                property: "scale"
                from: 1.35
                to: 1
                duration: 420
                easing.type: Easing.OutBack
            }

            NumberAnimation {
                target: pill
                property: "flash"
                to: 0
                duration: 2200
                easing.type: Easing.InQuad
            }

        }

        Row {
            id: content

            x: Theme.px(11)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.px(8)

            // App icons, overlapping like a small stack of cards
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: -Theme.px(5)

                Repeater {
                    model: Math.min(pill.apps.length, root.maxIcons)

                    delegate: Rectangle {
                        id: chip

                        required property int index
                        readonly property var entry: pill.apps[index] || ({
                        })
                        property real pop: 0

                        width: root.iconSize + 2
                        height: width
                        radius: width / 2
                        z: root.maxIcons - index
                        color: WalColors.color0
                        scale: pop
                        Component.onCompleted: popIn.start()

                        // Fallback: the shell's own symbol for the app, otherwise its first letter
                        Text {
                            anchors.centerIn: parent
                            visible: appIcon.status !== Image.Ready
                            text: chip.entry.glyph || (chip.entry.app || "?").charAt(0).toUpperCase()
                            font.family: chip.entry.glyph ? Theme.font : Theme.fontUi
                            font.pixelSize: Theme.px(9)
                            font.weight: Font.Bold
                            color: WalColors.color4
                        }

                        Image {
                            id: appIcon

                            anchors.centerIn: parent
                            width: root.iconSize
                            height: width
                            source: root.iconOf(chip.entry.icon)
                            sourceSize.width: root.iconSize * 2
                            sourceSize.height: root.iconSize * 2
                            asynchronous: true
                            smooth: true
                        }

                        NumberAnimation {
                            id: popIn

                            target: chip
                            property: "pop"
                            to: 1
                            duration: 320
                            easing.type: Easing.OutBack
                            easing.overshoot: 2.2
                        }

                    }

                }

            }

            Text {
                id: countLabel

                anchors.verticalCenter: parent.verticalCenter
                text: pill.shownTotal + " NEW"
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeMicro
                font.weight: Font.Bold
                font.letterSpacing: Theme.microSpacing * 1.6
                font.features: Theme.tabular
                color: Theme.textDim
            }

        }

        Behavior on presence {
            NumberAnimation {
                duration: 520
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.outQuint
            }

        }

    }

}
