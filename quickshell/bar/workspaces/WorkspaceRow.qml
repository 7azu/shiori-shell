import "../../services"
import "../../common/WorkspaceNumbers.js" as WorkspaceNumbers
import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland

// Part of the workspace indicator in the bar (Workspaces.qml in this folder):
// the row of workspace tiles (app icon or kanji number, grow-in/out, click/hover).
// State and logic stay in the core, reached via ws.
Row {
    id: row

    required property var ws

    anchors.verticalCenter: parent.verticalCenter
    spacing: 0

    Repeater {
        model: ws.workspaceModel

        delegate: Item {
            id: wsDelegate

            required property int wsId
            required property bool leaving
            readonly property bool isTabletWs: wsId === ws.tabletWorkspaceId
            readonly property bool isFocused: wsId === Hyprland.focusedMonitor?.activeWorkspace?.id
            readonly property var biggestWindow: HyprlandData.biggestWindowForWorkspace(wsId)
            // 0..1: fading in/out when the workspace appears or disappears
            // (the width grows along, the neighbors move aside softly)
            property real appearK: 1
            // 0..1: folded away while the bar is crowded (ws.folded), all but the active one. Same curve as
            // appearK, so on a workspace change the old tile shrinks while the new one grows
            property real keepK: ws.folded && !isFocused ? 0 : 1
            readonly property real showK: appearK * keepK

            Behavior on keepK {
                NumberAnimation {
                    id: keepAnim

                    duration: 450
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.inOutSoft
                    onRunningChanged: ws.appearing += running ? 1 : -1
                }

            }

            function animateAppear(k) {
                appearAnim.stop();
                appearAnim.from = appearK;
                appearAnim.to = k;
                appearAnim.start();
            }
            // Chain of possible icon sources; candIdx points to the one tried right now.
            // Important: source ALWAYS stays bound (before, the binding was overwritten on a
            // load error, afterwards the icon never updated again).
            readonly property var iconCandidates: wsId === ws.mediaWorkspaceId ? [ws.mediaIconPath] : ws.iconCandidatesFor(biggestWindow, ws.mapsVersion, ws.pidVersion)
            readonly property string iconKey: iconCandidates.join("|")
            property int candIdx: 0
            readonly property string iconSource: candIdx < iconCandidates.length ? iconCandidates[candIdx] : ""
            readonly property bool iconReady: dynamicIcon.status === Image.Ready
            readonly property bool iconExhausted: !!biggestWindow && iconSource === ""
            // Side relative to the active workspace: -1 left, 0 itself, 1 right (soft on a change)
            property real side: ws.tabletWorkspaceFocused ? -1 : Math.sign(wsId - ws.focusedId)
            readonly property real shift: side * ws.gapShift
            // Visible center in mainRow coordinates (dock magnification, box)
            readonly property real cx: row.x + x + width / 2 + shift
            readonly property real mag: ws.magScale(cx)
            readonly property bool isHovered: ws.dockHoverHandler.hovered && ws.hoverItem === wsDelegate
            readonly property bool lit: isFocused || isHovered
            // 0..1, soft: how much the icon is enlarged as the active workspace
            property real focusK: isFocused ? 1 : 0
            readonly property real iconScale: mag * (1 + ws.focusBoost * focusK)

            Behavior on focusK {
                NumberAnimation {
                    duration: Appearance.anim.durations.normal
                    easing.type: Easing.OutCubic
                }

            }

            Behavior on side {
                NumberAnimation {
                    duration: 510
                    easing.type: Easing.BezierSpline
                    // soft start and end (middle way between Material "standard" and easeInOutSine)
                    easing.bezierCurve: Appearance.anim.curves.inOutSoft
                }

            }

            NumberAnimation {
                id: appearAnim

                target: wsDelegate
                property: "appearK"
                duration: 450
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.inOutSoft
                onRunningChanged: ws.appearing += running ? 1 : -1
                onFinished: {
                    if (wsDelegate.leaving && wsDelegate.appearK === 0)
                        Qt.callLater(ws.dropWorkspace, wsDelegate.wsId);

                }
            }

            visible: !isTabletWs
            width: isTabletWs ? 0 : 35 * showK
            height: isTabletWs ? 0 : 40
            // Move the whole tile (also the click area)
            transform: Translate {
                x: wsDelegate.shift
            }
            onIconKeyChanged: candIdx = 0
            onLeavingChanged: animateAppear(leaving ? 0 : 1)
            onIsFocusedChanged: {
                if (isFocused)
                    ws.focusedItem = wsDelegate;

            }
            Component.onCompleted: {
                if (isFocused)
                    ws.focusedItem = wsDelegate;

                if (ws.wsAnimReady) {
                    appearK = 0;
                    animateAppear(1);
                }
            }
            Component.onDestruction: {
                if (appearAnim.running)
                    ws.appearing--;

                if (keepAnim.running)
                    ws.appearing--;

            }

            Rectangle {
                id: iconBg

                // Folded away: gone within the first 40 % (see BarIcon.opacity), the tile closes over the whole way
                opacity: wsDelegate.appearK * Math.max(0, (wsDelegate.keepK - 0.6) / 0.4)
                scale: 0.5 + 0.5 * wsDelegate.showK

                // Fixed size: the active workspace only gets bigger by scaling
                // (iconScale), so no geometry changes on a switch.
                // Do not round to whole pixels: the tile's width animates (growing in),
                // rounded the icon/kanji jumps pixel by pixel ("trembles"). At rest it lies on whole pixels anyway.
                // That is why x/y by hand instead of anchors.centerIn: that still snaps to half pixels even with
                // alignWhenCentered: false (measured) - visible at 60 Hz and an odd scaling on a laptop
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                width: 35
                height: 35
                radius: 11
                color: "transparent"

                transform: Translate {
                    x: ws.magShift(wsDelegate.cx)
                }

                // Workspace number: when empty OR no icon was found
                Text {
                    anchors.centerIn: parent
                    scale: wsDelegate.mag * (1 + 0.08 * wsDelegate.focusK)
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: wsDelegate.lit ? "white" : WalColors.withAlpha(WalColors.color2, 0.6)
                    text: WorkspaceNumbers.kanjiNumber(wsDelegate.wsId)
                    visible: !wsDelegate.iconReady && (!wsDelegate.biggestWindow || wsDelegate.iconExhausted)
                }

                Item {
                    anchors.fill: parent
                    visible: wsDelegate.iconReady
                    anchors.margins: 6
                    scale: wsDelegate.iconScale

                    // Drawn once onto a high-resolution, mipmapped layer (72 px),
                    // on which MultiEffect desaturates inactive icons a bit. Before, a
                    // desaturate copy at 23 px resolution lay above it: blurry when scaling and
                    // "trembling" against the icon below
                    Image {
                        id: dynamicIcon

                        property real sat: wsDelegate.lit ? 0 : -0.35

                        anchors.fill: parent
                        source: wsDelegate.iconSource
                        sourceSize: Qt.size(72, 72)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        asynchronous: true
                        layer.enabled: true
                        layer.textureSize: Qt.size(72, 72)
                        layer.smooth: true
                        layer.mipmap: true
                        // Loading failed -> next candidate
                        onStatusChanged: {
                            if (status === Image.Error)
                                wsDelegate.candIdx++;

                        }

                        layer.effect: MultiEffect {
                            saturation: dynamicIcon.sat
                        }

                        Behavior on sat {
                            NumberAnimation {
                                duration: 160
                            }

                        }

                    }

                }

            }

            // Click handler with a high z-index, so nothing
            // lying above catches the click.
            MouseArea {
                anchors.fill: parent
                z: 100
                // Disappearing or folded away: no longer clickable
                enabled: !wsDelegate.leaving && wsDelegate.keepK > 0.5
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: {
                    if (containsMouse)
                        ws.hoverItem = wsDelegate;

                }
                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton && ws.folded) {
                        // Folded: the one tile stands for all workspaces, a click opens them
                        ws.unfoldRequested();
                        mouse.accepted = true;
                    } else if (mouse.button === Qt.LeftButton) {
                        ws.clickedWhileHovered = true;
                        ws.focusWorkspace(wsDelegate.wsId);
                        mouse.accepted = true;
                    } else if (mouse.button === Qt.RightButton) {
                        ws.openOverview();
                        mouse.accepted = true;
                    }
                }
            }

        }

    }

}
