import "../../services"
import QtQuick

// Part of the workspace indicator in the bar (Workspaces.qml in this folder):
// the tablet workspace tile (pywal icon with crossfade, click/hover, edit-mode badge).
// State and logic stay in the core, reached via ws.
Item {
    id: tabletItem

    required property var ws

    property real side: ws.tabletWorkspaceFocused ? 0 : 1

    visible: ws.tabletK > 0.001
    readonly property real shift: side * ws.gapShift
    readonly property real cx: x + width / 2 + shift
    readonly property real mag: ws.magScale(cx)
    readonly property bool lit: ws.tabletWorkspaceFocused || (ws.dockHoverHandler.hovered && ws.hoverItem === tabletItem)
    property real focusK: ws.tabletWorkspaceFocused ? 1 : 0

    Behavior on focusK {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

    }

    width: 35 * ws.tabletK
    height: 40

    transform: Translate {
        x: tabletItem.shift
    }

    Behavior on side {
        NumberAnimation {
            duration: 510
            easing.type: Easing.BezierSpline
            // soft start and end (middle way between Material "standard" and easeInOutSine)
            easing.bezierCurve: Appearance.anim.curves.inOutSoft
        }

    }

    Rectangle {
        id: tabletBg

        anchors.centerIn: parent
        anchors.alignWhenCentered: false
        width: 35
        height: 35
        radius: 11
        color: "transparent"
        // A colored tile like the app icons: only dim slightly, otherwise it looks washed out.
        // Own property instead of a Behavior on opacity: the opacity of the icons also depends
        // on iconMix, which changes every frame (a Behavior would chase it).
        property real iconDim: tabletItem.lit ? 1 : 0.85

        Behavior on iconDim {
            NumberAnimation {
                duration: 200
            }

        }

        // Fading in/out like the workspace icons
        opacity: ws.tabletK
        scale: 0.5 + 0.5 * ws.tabletK

        transform: Translate {
            x: ws.magShift(tabletItem.cx)
        }

        Image {
            id: tabletIcon

            scale: tabletItem.mag * (1 + ws.focusBoost * tabletItem.focusK)
            anchors.fill: parent
            anchors.margins: 6
            source: ws.tabletIconPath
            sourceSize: Qt.size(72, 72)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            // synchronous: a small SVG is drawn right away; asynchronously every change of the
            // source briefly showed the fallback symbol below
            asynchronous: false
            // Lower image of the crossfade (see tabletIconNext): chosen so that
            // both layers together are exactly iconDim opaque
            opacity: {
                const m = ws.iconMix, d = tabletBg.iconDim;
                if (m <= 0)
                    return d;

                if (d * m >= 0.999)
                    return 0;

                return d * (1 - m) / (1 - d * m);
            }
        }

        // The new icon (target palette) fades in above on a wallpaper change. Sibling instead of
        // child of tabletIcon: as a child it inherited its 0.85, two semi-transparent layers
        // on top of each other looked brighter than one, and on the switch at the end the light pad
        // got darker abruptly. With d*m on top and d*(1-m)/(1-d*m) below, opaque pixels get
        // exactly d*(m*new + (1-m)*old) + (1-d)*background, without a jump.
        Image {
            id: tabletIconNext

            anchors.fill: tabletIcon
            scale: tabletIcon.scale
            visible: ws.iconMix > 0
            source: visible ? ws.tabletIconPathNext : ""
            sourceSize: Qt.size(72, 72)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            asynchronous: false
            opacity: tabletBg.iconDim * ws.iconMix
        }

        Text {
            anchors.centerIn: parent
            visible: tabletIcon.status !== Image.Ready
            scale: tabletItem.mag * (1 + 0.08 * tabletItem.focusK)
            text: "󰓹"
            font.family: Theme.font
            font.pixelSize: 16
            color: tabletItem.lit ? "white" : WalColors.withAlpha(WalColors.color2, 0.6)
        }


    }

    // Click handler for the tablet icon
    MouseArea {
        anchors.fill: parent
        z: 100
        hoverEnabled: true
        onContainsMouseChanged: {
            if (containsMouse)
                ws.hoverItem = tabletItem;

        }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton && ws.folded) {
                // Folded bar with the tablet as the active workspace: it stands for all of them (WorkspaceRow)
                ws.unfoldRequested();
                mouse.accepted = true;
            } else if (mouse.button === Qt.LeftButton) {
                ws.clickedWhileHovered = true;
                ws.focusWorkspace(ws.tabletWorkspaceId);
                mouse.accepted = true;
            } else if (mouse.button === Qt.RightButton) {
                ws.openOverview();
                mouse.accepted = true;
            }
        }
    }

}
