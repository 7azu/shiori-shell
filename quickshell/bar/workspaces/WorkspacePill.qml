import QtQuick

// Part of the workspace indicator in the bar (Workspaces.qml in this folder):
// the shared light tile that glides behind the hovered or the active workspace.
// State and logic stay in the core, reached via ws.
Rectangle {
    id: pill

    required property var ws

    property Item prevItem: null
    // Offset to the target position, reduces after a change
    property real offset: 0

    function xFor(it) {
        return it ? ws.mainRowItem.x + it.cx + ws.magShift(it.cx) - width / 2 : 0;
    }

    x: xFor(ws.pillItem) + offset
    anchors.verticalCenter: parent.verticalCenter
    width: 36
    height: 36
    radius: 11
    color: "#33ffffff"
    visible: ws.pillItem !== null

    Connections {
        // On a change continue at the old place and glide over from there
        function onPillItemChanged() {
            const next = ws.pillItem;
            if (pill.prevItem && next && pill.prevItem !== next)
                pill.offset = pill.xFor(pill.prevItem) + pill.offset - pill.xFor(next);
            else
                pill.offset = 0;
            pill.prevItem = next;
        }

        target: ws
    }

    // Only runs while there is still an offset to reduce
    FrameAnimation {
        running: Math.abs(pill.offset) > 0.05
        onTriggered: {
            const o = pill.offset * Math.exp(-frameTime * 16);
            pill.offset = Math.abs(o) < 0.05 ? 0 : o;
        }
    }

}
