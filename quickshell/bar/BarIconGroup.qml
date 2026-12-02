import "../services"
import QtQuick

// Icon group on the right (sync, Claude, VPN, audio, stats, screen, battery) with a shared pill: hover opens the icon's
// dropdown. The power icon has none and therefore stands on its own at the far right (MainBar.qml, after the clock).
// Crowded bar (BarFold): the icons fold into foldBtn at the start of the group, a click opens them again.
// Part of MainBar.qml (mainBar = core).
Item {
    id: iconGroup

    required property var mainBar
    property alias clBtn: clBtn
    property alias vpnBtn: vpnBtn
    property alias atBtn: atBtn
    property alias stBtn: stBtn
    property alias batBtn: batBtn
    property alias syBtn: syBtn
    property alias scBtn: scBtn
    property int hoveredIndex: -1
    // Index = position in dropdownIds (fixed, independent of the order in the bar). The fold button is last,
    // "fold" opens no dropdown (onHoveredIdChanged)
    readonly property var icons: [atBtn, stBtn, vpnBtn, clBtn, batBtn, syBtn, scBtn, foldBtn]
    readonly property var dropdownIds: ["audio", "stats", "vpn", "claude", "battery", "sync", "screen", "fold"]
    readonly property real reveal: Math.max(syBtn.reveal, clBtn.reveal, vpnBtn.reveal, atBtn.reveal, stBtn.reveal, batBtn.reveal, scBtn.reveal)
    // 0..1: folded into foldBtn (BarFold.iconsFolded), soft like a workspace growing in/out
    property real foldK: mainBar.fold.iconsFolded ? 1 : 0
    readonly property bool folding: foldAnim.running
    readonly property real hoverPad: Math.round(28 * BarState.density) - innerRow.itemGap
    // Width with all icons open: BarFold decides by it, not by the folded width
    // Width folded: only the fold button with the group's padding
    readonly property real foldedWidth: (foldBtn.contentWidth + Math.round(foldBtn.padding * BarState.density) + innerRow.itemGap + hoverPad) * reveal
    readonly property real fullWidth: syBtn.fullWidth + clBtn.fullWidth + vpnBtn.fullWidth + atBtn.fullWidth + stBtn.fullWidth + batBtn.fullWidth + scBtn.fullWidth + hoverPad * reveal
    readonly property real pillWidth: Math.round(18 + 16 * BarState.density)
    readonly property int lockedIndex: dropdownIds.indexOf(DropdownState.current)
    readonly property string hoveredId: hoveredIndex >= 0 ? dropdownIds[hoveredIndex] : ""
    readonly property int effectiveIndex: hoveredIndex >= 0 ? hoveredIndex : lockedIndex
    readonly property bool focused: effectiveIndex >= 0
    // x of an icon in the group: the fold button stands before the row, not in it
    function iconX(c) {
        return c === foldBtn ? foldBtn.x : innerRow.x + c.x;
    }

    function pillGeometry(index) {
        const icon = icons[index];
        if (!icon)
            return {x: 0, width: width};

        const w = icon.visible ? Math.max(pillWidth, icon.buttonWidth + icon.pillExtra) : pillWidth;
        return {x: iconX(icon) + (icon.width - w) / 2, width: w};
    }

    function iconCenterX(i) {
        const c = icons[i];
        if (!c)
            return 0;

        return iconGroup.mapToItem(null, iconX(c) + c.width / 2, 0).x;
    }

    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    // The first and last tile each bring half a spacing.
    width: foldBtn.width + innerRow.implicitWidth + hoverPad * reveal
    visible: reveal > 0
    onHoveredIdChanged: {
        if (hoveredId !== "" && hoveredId !== "fold")
            DropdownState.enter(hoveredId, iconCenterX(hoveredIndex));
        else
            DropdownState.leave(DropdownState.hoveredIcon);
    }

    Behavior on foldK {
        NumberAnimation {
            id: foldAnim

            duration: 450
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.inOutSoft
        }

    }

    Rectangle {
        id: morphPill

        property int targetIndex: -1
        readonly property var targetGeometry: iconGroup.pillGeometry(targetIndex)
        property real slide: 1
        property real offsetX: 0
        property real offsetWidth: 0

        // Animate the focus change, take layout changes along directly.
        function moveTo(index) {
            const previousX = x;
            const previousWidth = width;
            moveAnimation.stop();
            targetIndex = index;
            offsetX = previousX - targetGeometry.x;
            offsetWidth = previousWidth - targetGeometry.width;
            slide = 0;
            moveAnimation.start();
        }

        Component.onCompleted: targetIndex = iconGroup.effectiveIndex
        Connections {
            target: iconGroup
            function onEffectiveIndexChanged() {
                morphPill.moveTo(iconGroup.effectiveIndex);
            }
        }

        anchors.verticalCenter: parent.verticalCenter
        height: 32
        radius: height / 2
        opacity: iconGroup.reveal
        color: WalColors.withAlpha(WalColors.color4, iconGroup.focused ? 0.3 : 0.12)
        x: targetGeometry.x + offsetX * (1 - slide)
        width: targetGeometry.width + offsetWidth * (1 - slide)

        NumberAnimation {
            id: moveAnimation
            target: morphPill
            property: "slide"
            to: 1
            duration: 320
            easing.type: Easing.OutBack
            easing.overshoot: 1.08
        }

        Behavior on color {
            ColorAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }

        }

    }

    BarFoldButton {
        id: foldBtn

        x: iconGroup.hoverPad * iconGroup.reveal / 2
        reveal: iconGroup.foldK * iconGroup.reveal
        itemGap: innerRow.itemGap
        onClicked: iconGroup.mainBar.fold.openIcons()
    }

    Row {
        id: innerRow

        readonly property real itemGap: Math.round(10 * BarState.density)

        x: foldBtn.x + foldBtn.width
        height: parent.height
        Component.onCompleted: Qt.callLater(() => {
            return mainBar.applyOrder("right");
        })

        SyncToggle {
            id: syBtn

            // Only with sync entries in the settings (services/SyncState)
            enabled: SyncState.hasEntries && BarIcons.shown("sync")
            reveal: !SyncState.hasEntries ? 0 : (BarIcons.shown("sync") ? 1 : 0)
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        AiUsageToggle {
            id: clBtn

            enabled: BarIcons.shown("claude")
            reveal: BarIcons.shown("claude") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        VpnToggle {
            id: vpnBtn

            enabled: BarIcons.shown("vpn")
            reveal: BarIcons.shown("vpn") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        AudioToggle {
            id: atBtn

            enabled: BarIcons.shown("audio")
            reveal: BarIcons.shown("audio") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        Stats {
            id: stBtn

            enabled: BarIcons.shown("stats")
            reveal: BarIcons.shown("stats") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        ScreenToggle {
            id: scBtn

            enabled: BarIcons.shown("screen")
            reveal: BarIcons.shown("screen") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

        BatteryToggle {
            id: batBtn

            enabled: BarIcons.shown("battery")
            reveal: BarIcons.shown("battery") ? 1 : 0
            itemGap: innerRow.itemGap
            fold: iconGroup.foldK

        }

    }

    HoverHandler {
        id: groupHover

        onPointChanged: {
            const px = point.position.x;
            let found = -1;
            const kids = iconGroup.icons;
            for (let i = 0; i < kids.length; i++) {
                const c = kids[i];
                if (!c || !c.visible)
                    continue;

                const cx = iconGroup.iconX(c) + c.sideGap;
                if (c.enabled && px >= cx && px <= cx + c.buttonWidth) {
                    found = i;
                    break;
                }
            }
            if (iconGroup.hoveredIndex !== found)
                iconGroup.hoveredIndex = found;

        }
        onHoveredChanged: {
            if (!hovered)
                iconGroup.hoveredIndex = -1;

            iconGroup.mainBar.fold.groupHovered = hovered;
        }
    }

}
