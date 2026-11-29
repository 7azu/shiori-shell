import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Part of the task manager (AppPicker.qml in this folder): total CPU/RAM usage line (CPU/RAM tab only).
// State and logic stay in the core, reached via picker.
Item {
    id: totalSection

    required property var picker

    readonly property bool cpuView: picker.sortMode === "cpu"
    readonly property real fraction: cpuView ? picker.sysCpu / 100 : (picker.sysMemTotalKb > 0 ? picker.sysMemUsedKb / picker.sysMemTotalKb : 0)
    readonly property bool ready: cpuView ? picker.cpuReady : picker.sysMemTotalKb > 0
    readonly property color tone: cpuView ? picker.fmt.cpuColor(picker.sysCpu) : (fraction > 0.85 ? WalColors.color1 : (fraction > 0.7 ? WalColors.color3 : WalColors.withAlpha(WalColors.color7, 0.5)))

    width: parent.width
    height: picker.procMode ? 14 + 36 : 0
    opacity: picker.procMode ? 1 : 0
    visible: height > 0.5
    clip: true

    Text {
        id: totalLabel

        x: 12
        y: 14 + 4
        text: totalSection.cpuView ? "CPU" : "RAM"
        font.family: picker.mono
        font.pixelSize: 9
        font.letterSpacing: 1.2
        color: WalColors.withAlpha(WalColors.color7, 0.45)
    }

    Text {
        anchors.left: totalLabel.right
        anchors.leftMargin: 10
        anchors.baseline: totalLabel.baseline
        text: !totalSection.ready ? "–" : (totalSection.cpuView ? picker.fmt.fmtCpu(picker.sysCpu) : picker.fmt.fmtMem(picker.sysMemUsedKb) + " of " + picker.fmt.fmtMem(picker.sysMemTotalKb))
        font.family: picker.mono
        font.pixelSize: 13
        color: WalColors.color7
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.baseline: totalLabel.baseline
        text: totalSection.cpuView ? picker.cores + (picker.cores === 1 ? " core" : " cores") : (totalSection.ready ? Math.round(totalSection.fraction * 100) + " %" : "")
        font.family: picker.mono
        font.pixelSize: 10
        color: totalSection.cpuView ? WalColors.withAlpha(WalColors.color7, 0.45) : totalSection.tone
    }

    // Track + fill
    Rectangle {
        id: totalTrack

        x: 12
        y: 14 + 26
        width: parent.width - 24
        height: 2
        radius: 1
        color: WalColors.withAlpha(WalColors.color7, 0.08)

        Rectangle {
            width: Math.max(2, parent.width * Math.min(1, totalSection.fraction))
            height: parent.height
            radius: 1
            visible: totalSection.ready
            color: totalSection.cpuView ? picker.fmt.cpuBarColor(picker.sysCpu) : (totalSection.fraction > 0.7 ? WalColors.withAlpha(totalSection.tone, 0.7) : WalColors.withAlpha(WalColors.color4, 0.55))

            Behavior on width {
                Smooth {
                    duration: Appearance.anim.durations.slow
                }

            }

        }

    }

    Behavior on height {
        Smooth {
        }

    }

    Behavior on opacity {
        Smooth {
            duration: 220
        }

    }

}
