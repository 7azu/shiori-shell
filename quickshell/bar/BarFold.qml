import "../services"
import QtQuick

// Crowded bar: when the workspaces in the middle and the icon group on the right no longer fit side by side
// (narrow monitor, many workspaces), they take turns. The workspaces stay open and the icons fold into one
// button at the start of the group; a click on it opens the icons and folds the workspaces down to the
// active one, a click on that tile turns it back. Nothing folds while everything fits.
// Before it folds, the workspaces leave the exact middle as far as they have to (MainBar, workspacesModule.x).
// The open picker drawer on the left takes its turn too: it first takes the room of the window title, then where
// needed the workspaces fold to the active one, and if even that is not enough the icons fold as well.
// Opening the workspaces or the icons while the drawer holds their room closes the drawer.
// Part of MainBar.qml (mainBar = core), no visuals of its own.
Item {
    id: fold

    required property var mainBar
    // Room the parts need fully open (MainBar measures them, nothing here depends on the current layout:
    // folding frees room, deciding by the folded widths would open and fold again in a loop).
    // leftNeed = everything left of the window title, titleRoom = what the title keeps at least
    property real leftNeed: 0
    readonly property real titleRoom: 96
    property real centerNeed: 0
    property real rightNeed: 0
    property real available: 0
    // Folded widths (workspaces down to the active one, icons in the fold button) and the open drawer
    property real centerFolded: 0
    property real rightFolded: 0
    property bool drawerOpen: false
    property real drawerNeed: 0
    // Smallest gap between the three parts
    readonly property real gap: Math.round(24 * BarState.density)
    // Folding starts as soon as they would touch, and only ends once this much is free again:
    // a workspace that comes and goes right at the limit must not fold and unfold the bar each time
    readonly property real release: 40
    readonly property real overflow: leftNeed + titleRoom + centerNeed + rightNeed + 2 * gap - available
    property bool crowded: false
    // Which part is open while crowded: "workspaces" (the usual) or "icons"
    property string side: "workspaces"
    readonly property bool active: crowded
    readonly property bool turnIconsFolded: active && side === "workspaces"
    // Open drawer (it covers the title): the workspaces give way if they do not fit beside it, then the icons
    readonly property bool drawerFoldsWorkspaces: drawerOpen && leftNeed + drawerNeed + centerNeed + (turnIconsFolded ? rightFolded : rightNeed) + 2 * gap > available
    readonly property bool drawerFoldsIcons: drawerOpen && leftNeed + drawerNeed + centerFolded + rightNeed + 2 * gap > available
    readonly property bool iconsFolded: turnIconsFolded || drawerFoldsIcons
    readonly property bool workspacesFolded: (active && side === "icons") || drawerFoldsWorkspaces
    // The icon group reports whether the mouse is on it (auto return, see backTimer)
    property bool groupHovered: false
    readonly property var groupIds: ["audio", "stats", "vpn", "claude", "battery", "sync", "screen"]

    function updateCrowded() {
        if (!crowded && overflow > 0)
            crowded = true;
        else if (crowded && overflow < -release)
            crowded = false;
    }

    function openIcons() {
        if (drawerFoldsIcons)
            mainBar.drawerOpen = false;

        if (!active)
            return ;

        side = "icons";
        backTimer.restart();
    }

    function openWorkspaces() {
        if (drawerFoldsWorkspaces)
            mainBar.drawerOpen = false;

        side = "workspaces";
    }

    // Bundled: several widths change in one step (a workspace, the density), decide once on the end result
    onOverflowChanged: Qt.callLater(updateCrowded)
    Component.onCompleted: updateCrowded()
    onCrowdedChanged: {
        // Next time it gets tight, the workspaces are open again
        if (!crowded)
            side = "workspaces";

    }
    onGroupHoveredChanged: {
        if (side === "icons")
            backTimer.restart();

    }

    Connections {
        // A dropdown of a folded icon opened another way (shortcut, IPC): open the icons, the dropdown
        // needs its icon to stand under
        function onCurrentChanged() {
            if (fold.iconsFolded && fold.groupIds.indexOf(DropdownState.current) >= 0)
                fold.side = "icons";

            if (fold.side === "icons")
                backTimer.restart();

        }

        target: DropdownState
    }

    // The icons were opened for a quick look: once the mouse has left them and no dropdown is open,
    // the workspaces come back by themselves
    Timer {
        id: backTimer

        interval: 4000
        onTriggered: {
            if (fold.side !== "icons")
                return ;

            if (fold.groupHovered || DropdownState.current !== "")
                restart();
            else
                fold.side = "workspaces";
        }
    }

}
