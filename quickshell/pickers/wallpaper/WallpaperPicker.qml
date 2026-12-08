import "../../common"
import "../../common/Fuzzy.js" as Fuzzy
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root

    // ==== Bridges: ids that live in the parts (wallpaper/*.qml), under fixed names for core and parts ====
    readonly property var searchBar: searchBarPart
    readonly property var searchInput: searchBarPart.searchInputField
    readonly property var filterBar: filterBarPart
    readonly property var gridArea: gridAreaPart
    readonly property var grid: gridAreaPart.gridView
    readonly property var scrollAnim: gridAreaPart.scrollAnimation
    readonly property var whArea: whAreaPart
    readonly property var whGrid: whAreaPart.whGridView
    readonly property var whScrollAnim: whAreaPart.whScrollAnimation

    property var allWallpapers: WallpaperPickerState.allWallpapers
    // Fuzzy search (common/Fuzzy.js), best hits first
    property var filteredWallpapers: Fuzzy.rank(allWallpapers, PickerManager.searchText, (w) => {
        return [w.name.toLowerCase()];
    })
    property real lastMouseX: -1
    property real lastMouseY: -1

    // Hover is the selection, but the tiles only report hover on mouse movement. After a wheel
    // scroll the tile under the resting cursor is selected once the scroll animation has finished
    // (setting currentIndex earlier would make the grid jump to a tile that is still outside).
    // Skipped if the mouse moved in the meantime: then the normal hover has already chosen.
    function noteWheelHover(view, handler) {
        const sp = handler.point.scenePosition;
        view.wheelHover = {
            "x": sp.x,
            "y": sp.y,
            "lx": lastMouseX,
            "ly": lastMouseY
        };
    }

    function selectAfterScroll(view) {
        const h = view.wheelHover;
        view.wheelHover = null;
        if (!h || h.lx !== lastMouseX || h.ly !== lastMouseY)
            return ;

        const p = view.mapFromItem(null, h.x, h.y);
        const idx = view.indexAt(p.x + view.contentX, p.y + view.contentY);
        if (idx >= 0)
            view.currentIndex = idx;

    }

    readonly property string wallpaperDir: WallpaperPickerState.wallpaperDir
    // Cells adapt to the monitor: max. 630x350 and always 3 rows. If there is not enough room,
    // the cells get smaller instead of sticking out over the edge.
    readonly property int visibleCols: 2
    readonly property int maxRows: 3
    readonly property real cellAspect: 350 / 630
    readonly property real gridTop: Math.max(height * 0.08, 48) + 56 + 40
    readonly property real availW: width - 96
    readonly property real availH: height - gridTop - 40
    // floor(availH / maxRows) as an integer, so cellH never gets bigger after rounding and 3 rows surely fit
    readonly property real cellW: Math.floor(Math.max(240, Math.min(630, availW / visibleCols, Math.floor(availH / maxRows) / cellAspect)))
    readonly property real cellH: Math.round(cellW * cellAspect)
    readonly property int visibleRows: Math.max(1, Math.min(maxRows, Math.floor(availH / cellH)))
    // The image sits in the cell with a 15px margin (before a fixed 600x320 in 630x350)
    readonly property real imgW: cellW - 30
    readonly property real imgH: cellH - 30
    // ==== Tab switch: only the content animates, the search bar always stays ====
    // tabIn: 0 = content hidden, 1 = fully there. The search bar on the other hand switches
    // right away, so it never flickers or moves during the switch.
    // Also active during the closing animation, so everything fades out together
    readonly property bool tabActive: PickerManager.activePicker === "wallpaper" || PickerManager.closingPicker === "wallpaper"
    property real tabIn: tabActive ? 1 : 0
    // Slide in tab direction: incoming from the switch direction, outgoing in the opposite direction
    // ==== Elements fade in one after another when showing (as in the clipboard) ====
    // intro: short time window in which newly created elements play the animation.
    // introRun: counted up, so elements that already exist play it too.
    property bool intro: false
    property int introRun: 0
    // ==== Wallhaven: the plus button switches to search hits from wallhaven.cc (like the file list in VPN) ====
    readonly property bool browsing: WallhavenState.browsing
    // 0 = own wallpapers, 1 = wallhaven
    property real browseT: browsing ? 1 : 0
    // Arrow keys control the view that is visible right now
    readonly property GridView activeGrid: browsing ? whGrid : grid

    // One mouse wheel notch = one row (touchpad: proportional); for both grids
    function wheelScroll(view, anim, event, handler) {
        const d = event.angleDelta.y;
        if (d === 0)
            return ;

        const minY = view.originY;
        const maxY = Math.max(minY, view.originY + view.contentHeight - view.height);
        const base = anim.running ? anim.to : view.contentY;
        let to;
        if (Math.abs(d) >= 120) {
            // Mouse wheel: snap to the row border, exactly one row per notch
            const rows = Math.max(1, Math.round(Math.abs(d) / 120));
            to = (Math.round((base - minY) / root.cellH) - (d > 0 ? rows : -rows)) * root.cellH + minY;
        } else {
            // Touchpad: kleine Deltas weich mitnehmen
            to = base - d / 120 * root.cellH;
        }
        to = Math.max(minY, Math.min(to, maxY));
        anim.stop();
        anim.to = to;
        anim.start();
        noteWheelHover(view, handler);
        event.accepted = true;
    }

    // Not downloaded yet -> download; already in the folder -> set it as the wallpaper directly
    function activateRemote(item) {
        if (!item)
            return ;

        if (WallhavenState.isDownloaded(item))
            setWallpaper("file://" + root.wallpaperDir + item.file);
        else
            WallhavenState.download(item);
    }

    function playIntro() {
        intro = true;
        introTimer.restart();
        introRun++;
    }

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    // After deleting stay at the same place instead of jumping to the top
    property int keepIndex: -1

    function deleteAt(i) {
        const entry = root.filteredWallpapers[i];
        if (!entry)
            return;
        grid.currentIndex = i;
        root.keepIndex = i;
        if (!WallpaperPickerState.requestDelete(entry))
            root.keepIndex = -1;
    }

    function setWallpaper(url) {
        let path = url.toString().replace(/^file:\/\//, "");
        path = decodeURIComponent(path);
        // The ink transition always starts in the middle of the picker's monitor (desktop coordinates);
        // starting from the tile, the start point felt random
        let origin = null;
        const win = QsWindow.window;
        if (win && win.screen)
            origin = Qt.point(win.screen.x + win.screen.width / 2, win.screen.y + win.screen.height / 2);
        // Runs in the singleton: the picker is unloaded shortly after closing and would otherwise
        // abort apply-wallpaper.sh in the middle of wal (colors stayed old)
        WallpaperPickerState.apply(path, origin);
        PickerManager.close();
    }

    onTabActiveChanged: {
        if (tabActive)
            playIntro();

    }
    Component.onCompleted: {
        WallpaperPickerState.loadWallpapers();
        if (tabActive)
            playIntro();

    }
    onFilteredWallpapersChanged: {
        if (keepIndex < 0) {
            grid.currentIndex = 0;
            return;
        }
        // A new model resets the view -> restore selection and scroll position
        const i = Math.min(keepIndex, filteredWallpapers.length - 1);
        keepIndex = -1;
        Qt.callLater(() => {
            grid.currentIndex = i;
            grid.positionViewAtIndex(i, GridView.Contain);
        });
    }
    // Switch: clear the search (the term belongs to the other view) and start at the top
    onBrowsingChanged: {
        PickerManager.searchText = "";
        whGrid.currentIndex = 0;
        whGrid.contentY = whGrid.originY;
    }
    Keys.onEscapePressed: {
        // Esc first cancels a marked deletion
        if (WallpaperPickerState.deleteArmed !== "")
            WallpaperPickerState.deleteArmed = "";
        else if (root.filterBar.openMenu !== "")
            // then an open dropdown of the filter bar
            root.filterBar.openMenu = "";
        else if (root.browsing)
            WallhavenState.close();
        else
            PickerManager.close();
    }
    Keys.onReturnPressed: {
        if (root.browsing)
            root.activateRemote(whGrid.count > 0 ? WallhavenState.results.get(whGrid.currentIndex) : null);
        else if (root.filteredWallpapers.length > 0)
            root.setWallpaper(root.filteredWallpapers[grid.currentIndex].url);
    }

    Behavior on browseT {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.standard
        }

    }

    // New search/filter: start at the top again
    Connections {
        function onReset() {
            whGrid.currentIndex = 0;
            whGrid.contentY = whGrid.originY;
        }

        target: WallhavenState
    }

    Timer {
        id: introTimer

        interval: 700
        onTriggered: root.intro = false
    }

    // ==== Search bar with switcher ====
    WallpaperSearchBar {
        id: searchBarPart

        picker: root
    }

    // ==== Button next to the search: browse wallhaven.cc (as in VPN and music) ====
    // Shared building block (PickerAddButton): in the wallhaven view it becomes the X, the number shows
    // running downloads; if some run with the view closed, a ring spins
    PickerAddButton {
        id: addButton

        visible: root.tabActive
        anchors.left: searchBar.right
        anchors.leftMargin: 10
        anchors.verticalCenter: searchBar.verticalCenter
        progress: root.browseT
        count: Object.keys(WallhavenState.downloading).length
        busy: count > 0 && !root.browsing
        onClicked: {
            if (root.browsing)
                WallhavenState.close();
            else
                WallhavenState.open();
            searchInput.forceActiveFocus();
        }
    }

    // ==== Filter bar below the search (wallhaven only) ====
    // Glides out from under the search bar when switching; the groups come one after another slightly offset.
    WallhavenFilterBar {
        id: filterBarPart

        picker: root
    }

    // ==== Wallpaper-Grid ====
    WallpaperGrid {
        id: gridAreaPart

        picker: root
    }

    // ==== wallhaven.cc: search hits, click/Enter downloads into the wallpaper folder ====
    // Same tiles as the own collection; already downloaded ones carry a check mark and are set
    // directly with a click. At the end of the list the next page is loaded.
    WallhavenGrid {
        id: whAreaPart

        picker: root
    }

    // Fade out fast; fade in only briefly, because the elements animate in one by one afterwards
    Behavior on tabIn {
        NumberAnimation {
            duration: root.tabActive ? 160 : 120
            easing.type: root.tabActive ? Easing.OutCubic : Easing.InCubic
        }

    }

}
