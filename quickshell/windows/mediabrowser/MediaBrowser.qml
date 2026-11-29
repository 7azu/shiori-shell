import "../../common"
import "../../services"
import QtQuick

// Folder browser in the image and video editor (key B or the folder button in the header), in the style of the iOS Files app.
// Lies over the editor's card: on top back, folder name, clickable path bar, filter
// (All/Images/Videos), search and close; below a grid: first subfolders as album tiles
// (2x2 mosaic of their content), then images and videos. Going in, the content glides in from the right,
// back from the left. Controls like the VPN file browser, modeled on yazi:
//   hjkl/arrows move, Enter or Ctrl+L opens or goes into the folder,
//   Ctrl+H or Backspace = parent folder (the one left is then selected), gg/G start/end,
//   Ctrl+D/U page by page, / searches, Tab/Shift+Tab filter, space marks (and moves on),
//   x cuts (the marked ones, otherwise the selection), p pastes here (= move), d twice = trash.
//   Esc: clear the search, unmark, discard the cut, then close.
// Vaults (gocryptfs, see services/VaultService.qml): locked -> lock tile and on entering a
// password prompt instead of "empty"; inside a lock button on top for locking and a "Sort by Date" button
// (scripts/media_sort.py): first shows where the dates come from and what changes, Enter sorts, Esc cancels.
// Selecting a file reports picked(); what happens then (same editor, other editor,
// confirmation for unsaved changes) is decided by the editor.
// chooseFolder (settings window, page Folders): the browser picks a folder instead of a file. A button at the
// bottom right and Ctrl+Enter report folderChosen() with the folder that is shown; files are only there to
// recognize the folder, and nothing is marked, moved or trashed.
Item {
    id: browser

    // ==== Bridges: ids that live in the parts (mediabrowser/*.qml), under their old names for core and parts ====
    readonly property var topBar: topBarPart
    readonly property var pane: panePart
    readonly property var grid: panePart.gridView
    readonly property var gridModel: panePart.gridListModel
    readonly property var pw: panePart.passwordField
    readonly property var shake: panePart.shakeAnimation
    readonly property var footer: footerPart

    objectName: "mediaBrowser"
    property bool open: false
    // Currently open file: start folder and the "open" mark
    property string currentPath: ""
    // Confirmation/hint from the editor (e.g. unsaved changes), at the bottom in the warning color
    property string hint: ""
    property int filter: 0 // 0 All, 1 Images, 2 Videos
    property string query: ""
    property bool searching: false
    property string selectAfterLoad: ""
    property int navDir: 0 // 1 in, -1 back, 0 open
    property real openK: open ? 1 : 0
    property point lastMouse: Qt.point(-1, -1)
    // Only remember the first mouse report after opening: if the grid appears under the resting pointer,
    // Qt reports a "move" - otherwise the selection jumped from the open file to the tile under the mouse
    property bool hoverArmed: false
    // The folder is read before opening: the animation only starts with a finished grid (Ctrl+H reads a
    // different folder than last time - otherwise the old content zoomed in and jumped to the new one in the middle)
    property bool preparing: false
    // Marked with space (path -> true); applies in the current folder
    property var marks: ({})
    readonly property int markCount: Object.keys(marks).length
    // The first d only asks (like dd in the editor), the second moves to the trash
    property bool confirmTrash: false
    // After a file operation continue at the same place if the selection is gone
    property int keepIndex: -1
    // Short success message ("Moved 3 items"), muted; errors and confirmations are in hint
    property string notice: ""
    readonly property var st: MediaBrowserState
    // ---- Sort by date ----
    property bool sortOpen: false
    property real sortK: sortOpen ? 1 : 0

    Behavior on sortK {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

    }
    // In a vault (not its root: the name list lies in the folder above) with at least 2 files
    readonly property bool canSort: st.vaultMount !== "" && st.dir !== st.vaultMount && !st.locked && st.files.length >= 2 && !searchActive
    // What speaks against it right now (files in progress); "" = nothing
    readonly property string sortBlocker: {
        const inside = (p) => {
            return p.indexOf(st.dir + "/") === 0;
        };
        if (CompressQueue.paths.some(inside))
            return "Videos here are waiting for compression. Sort when that's done.";

        if (VideoEditorState.exporting && inside(VideoEditorState.path))
            return "A video here is being saved. Sort when that's done.";

        return "";
    }
    // Search active (f or /) and something typed: hits from all subfolders (MediaBrowserState.search)
    readonly property bool searchActive: searching && query.trim() !== ""
    readonly property var entries: {
        if (searchActive) {
            return st.results.filter((r) => {
                return r.type === "folder" || filter === 0 || (filter === 1 && r.kind === "image") || (filter === 2 && r.kind === "video");
            }).map((r) => {
                return r.type === "folder" ? Object.assign({
                    "icon": "\uf07b"
                }, r) : r;
            });
        }
        const out = [];
        for (const f of st.folders) {
            out.push({
                "type": "folder",
                "path": f.path,
                "name": f.name,
                "count": f.count,
                "folders": f.folders,
                "covers": f.covers,
                "vault": f.vault,
                "icon": f.icon || "\uf07b"
            });

        }
        for (const f of st.files) {
            if ((filter === 1 && f.kind !== "image") || (filter === 2 && f.kind !== "video"))
                continue;

            out.push({
                "type": "file",
                "path": f.path,
                "name": f.name,
                "kind": f.kind
            });
        }
        return out;
    }

    // The grid depends on a ListModel that is only synced (syncModel): remaining tiles keep their
    // delegate and preview, deleted ones shrink away, the others glide up (GridView transitions).
    // Only another folder replaces everything (there the whole content glides, see navigate)
    property string modelDir: ""
    property bool animateModel: false
    // Read again after a file operation: no folder change, so no entrance, only the sync
    property bool opReload: false
    readonly property var entryMap: {
        const m = {};
        for (const e of entries)
            m[e.path] = e;
        return m;
    }

    function syncModel() {
        const want = entries.map((e) => {
            return e.path;
        });
        if (modelDir !== st.dir) {
            animateModel = false;
            gridModel.clear();
            for (const p of want)
                gridModel.append({
                "path": p
            });
            modelDir = st.dir;
            return ;
        }
        animateModel = true;
        const keep = {};
        for (const p of want)
            keep[p] = true;
        for (let i = gridModel.count - 1; i >= 0; i--) {
            if (!keep[gridModel.get(i).path])
                gridModel.remove(i);

        }
        for (let i = 0; i < want.length; i++) {
            if (i < gridModel.count && gridModel.get(i).path === want[i])
                continue;

            let from = -1;
            for (let k = i + 1; k < gridModel.count; k++) {
                if (gridModel.get(k).path === want[i]) {
                    from = k;
                    break;
                }
            }
            if (from >= 0)
                gridModel.move(from, i, 1);
            else
                gridModel.insert(i, {
                "path": want[i]
            });
        }
    }

    signal picked(string path, string kind)
    signal dismissed()
    // Folder chooser instead of file browser, see the head of the file
    property bool chooseFolder: false
    // Rounding of the surface that covers what is underneath (the editors' card is rounded, the settings page is not)
    property real backdropRadius: Theme.radiusXL

    signal folderChosen(string path)
    // The password field had the focus: the editor should take it back (keys go to handleKey)
    signal wantsKeys()

    function unlock() {
        if (pw.text === "" || VaultService.unlocking)
            return ;

        VaultService.unlock(st.cipher, st.dir, pw.text);
        pw.text = "";
    }

    // Lock button: first out of the vault, then lock (the folder left stays selected)
    function lockVault() {
        const m = st.vaultMount;
        if (m === "")
            return ;

        selectAfterLoad = m;
        navigate(m.substring(0, m.lastIndexOf("/")) || "/", -1);
        VaultService.lockNow(m);
        showNotice("Locked");
    }

    // levelUp (Ctrl+H in the editor): one level above the open file's folder, this folder selected
    function show(levelUp) {
        hoverArmed = false;
        query = "";
        searching = false;
        hint = "";
        preparing = true;
        prepareTimer.restart();
        const dir = currentPath.substring(0, currentPath.lastIndexOf("/")) || "/";
        if (levelUp && dir !== "/") {
            selectAfterLoad = dir;
            navigate(dir.substring(0, dir.lastIndexOf("/")) || "/", 0);
        } else {
            selectAfterLoad = currentPath;
            navigate(dir, 0);
        }
    }

    function navigate(dir, direction) {
        navDir = direction;
        query = "";
        searching = false;
        marks = {};
        if (confirmTrash) {
            confirmTrash = false;
            hint = "";
        }
        if (direction !== 0)
            outAnim.restart();

        st.load(dir);
    }

    function up() {
        if (st.parentDir === "")
            return ;

        selectAfterLoad = st.dir;
        navigate(st.parentDir, -1);
    }

    function activate(i) {
        const e = entries[i];
        if (!e)
            return ;

        if (e.type === "folder") {
            selectAfterLoad = "";
            navigate(e.path, 1);
        } else if (chooseFolder) {
            showNotice("Go into a folder, then choose it");
        } else {
            picked(e.path, e.kind);
        }
    }

    function select(i) {
        if (entries.length === 0)
            return ;

        grid.currentIndex = Math.max(0, Math.min(entries.length - 1, i));
        grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
    }

    // Space: mark/unmark and one further like in yazi (advance), a click on the circle stays
    function toggleMark(i, advance) {
        const e = entries[i];
        if (!e)
            return ;

        const copy = Object.assign({}, marks);
        if (copy[e.path])
            delete copy[e.path];
        else
            copy[e.path] = true;
        marks = copy;
        if (advance)
            select(i + 1);

    }

    // Target of x and d: all marked ones, otherwise the selection
    function targets() {
        const marked = Object.keys(marks);
        if (marked.length > 0)
            return marked;

        const e = entries[grid.currentIndex];
        return e ? [e.path] : [];
    }

    function describe(paths) {
        return paths.length === 1 ? "\u201c" + paths[0].substring(paths[0].lastIndexOf("/") + 1) + "\u201d" : paths.length + " items";
    }

    function requestTrash() {
        const list = targets();
        if (list.length === 0 || st.busy)
            return ;

        if (!confirmTrash) {
            confirmTrash = true;
            hint = "Press d again to move " + describe(list) + " to trash";
            trashTimer.restart();
            return ;
        }
        confirmTrash = false;
        hint = "";
        st.trash(list);
    }

    function cut() {
        const list = targets();
        if (list.length === 0)
            return ;

        st.cutPaths = list;
        marks = {};
        showNotice("Cut " + describe(list) + " \u00b7 paste with p");
    }

    function paste() {
        if (st.cutPaths.length === 0 || st.busy)
            return ;

        st.paste(st.dir);
    }

    function openSort() {
        if (!canSort || st.busy)
            return ;

        sortOpen = true;
        st.checkSort(st.dir);
    }

    function closeSort() {
        if (st.sortApplying)
            return ;

        sortOpen = false;
        st.cancelSortCheck();
    }

    function confirmSort() {
        if (sortBlocker === "" && st.sortPlan && st.sortPlan.renameCount > 0 && !st.sortChecking)
            st.applySort();

    }

    function showNotice(text) {
        notice = text;
        noticeTimer.restart();
    }

    // Passed on by the editor while the browser is open
    function handleKey(event) {
        const ctrl = event.modifiers & Qt.ControlModifier;
        const key = event.key;
        const i = grid.currentIndex;
        // Sort window open: only Esc (cancel) and Enter (sort), everything else is left alone
        if (sortOpen) {
            if (key === Qt.Key_Escape)
                closeSort();
            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                confirmSort();
            return ;
        }
        // Locked vault: typing belongs in the password field, Esc/Ctrl+H go back
        if (st.locked) {
            if (key === Qt.Key_Escape || (ctrl && key === Qt.Key_H))
                up();
            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                unlock();
            else
                pw.forceActiveFocus();
            return ;
        }
        // Ctrl+L = in (enter a folder, open a file), Ctrl+H = one level up, like h/l in yazi.
        // Also during the search: this way you jump straight on from a hit
        if (ctrl && key === Qt.Key_L) {
            activate(i);
            return ;
        }
        if (ctrl && key === Qt.Key_H) {
            up();
            return ;
        }
        if (chooseFolder) {
            if (ctrl && (key === Qt.Key_Return || key === Qt.Key_Enter)) {
                folderChosen(st.dir);
                return ;
            }
            // No file operations in a chooser
            if (!searching && (key === Qt.Key_Space || (!ctrl && (key === Qt.Key_X || key === Qt.Key_P || key === Qt.Key_D))))
                return ;

        }
        if (searching) {
            if (key === Qt.Key_Escape) {
                if (query !== "")
                    query = "";
                else
                    searching = false;
            } else if (key === Qt.Key_Backspace) {
                query = query.slice(0, -1);
            } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
                activate(i);
            } else if (key === Qt.Key_Down || key === Qt.Key_Up || key === Qt.Key_Left || key === Qt.Key_Right) {
                select(i + (key === Qt.Key_Down ? grid.cols : key === Qt.Key_Up ? -grid.cols : key === Qt.Key_Left ? -1 : 1));
            } else if (event.text !== "" && !ctrl && event.text.charCodeAt(0) >= 32) {
                query += event.text;
                Qt.callLater(() => {
                    return select(0);
                });
            }
            return ;
        }
        // The trash confirmation only applies to the d right after
        if (confirmTrash && key !== Qt.Key_D) {
            confirmTrash = false;
            hint = "";
        }
        // B closes again (it is opened with B in the editor)
        if (!ctrl && key === Qt.Key_B) {
            dismissed();
            return ;
        }
        if (key === Qt.Key_Space) {
            toggleMark(i, true);
            return ;
        }
        if (!ctrl && key === Qt.Key_X) {
            cut();
            return ;
        }
        if (!ctrl && key === Qt.Key_P) {
            paste();
            return ;
        }
        if (!ctrl && key === Qt.Key_D) {
            requestTrash();
            return ;
        }
        if (key === Qt.Key_G && (event.modifiers & Qt.ShiftModifier)) {
            select(entries.length - 1);
        } else if (key === Qt.Key_G) {
            if (ggTimer.running) {
                ggTimer.stop();
                select(0);
            } else {
                ggTimer.restart();
            }
        } else if (key === Qt.Key_Escape) {
            if (markCount > 0)
                marks = {};
            else if (st.cutPaths.length > 0)
                st.cutPaths = [];
            else
                dismissed();
        } else if (ctrl && key === Qt.Key_D) {
            select(i + grid.cols * 3);
        } else if (ctrl && key === Qt.Key_U) {
            select(i - grid.cols * 3);
        } else if (key === Qt.Key_Left || key === Qt.Key_H) {
            select(i - 1);
        } else if (key === Qt.Key_Right || key === Qt.Key_L) {
            select(i + 1);
        } else if (key === Qt.Key_Up || key === Qt.Key_K) {
            select(i - grid.cols);
        } else if (key === Qt.Key_Down || key === Qt.Key_J) {
            select(i + grid.cols);
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            activate(i);
        } else if (key === Qt.Key_Backspace || key === Qt.Key_Minus) {
            up();
        } else if (key === Qt.Key_Slash || key === Qt.Key_F) {
            searching = true;
        } else if (key === Qt.Key_Tab) {
            filter = (filter + 1) % 3;
        } else if (key === Qt.Key_Backtab) {
            filter = (filter + 2) % 3;
        }
    }

    // Open like iOS going from a photo back to the overview: the background covers right away (otherwise
    // the editor's sidebar shone through), the content zooms from slightly big to normal and fades
    // in. Closing in reverse: first the content, then the background
    readonly property real backdropK: Math.min(1, openK * 3)
    readonly property real contentK: Math.max(0, Math.min(1, (openK - 0.12) / 0.88))

    onEntriesChanged: Qt.callLater(syncModel)
    onQueryChanged: {
        // Not searchActive: that binding can still hold the old value here (the first letter, or a pasted
        // word, never started a search). Check its inputs directly.
        if (searching && query.trim() !== "")
            searchTimer.restart();

    }
    visible: openK > 0.01 || preparing
    onOpenChanged: st.active = open
    onDismissed: preparing = false
    // Quiet crossfade, so the card underneath does not flash through
    z: 50

    Connections {
        function onLoaded() {
            browser.syncModel();
            const idx = browser.entries.findIndex((e) => {
                return e.path === browser.selectAfterLoad;
            });
            grid.currentIndex = idx >= 0 ? idx : Math.max(0, Math.min(browser.entries.length - 1, browser.keepIndex));
            browser.keepIndex = -1;
            if (browser.st.locked) {
                pw.text = "";
                pw.forceActiveFocus();
            } else if (pw.activeFocus) {
                browser.wantsKeys();
            }
            grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
            if (browser.preparing) {
                browser.preparing = false;
                browser.open = true;
            }
            if (browser.opReload) {
                browser.opReload = false;
                return ;
            }
            outAnim.stop();
            pane.x = browser.navDir * Theme.px(40);
            pane.opacity = browser.navDir === 0 ? 1 : 0;
            inAnim.restart();
        }

        // After moving/trashing: keep the selection (or the place), report the result briefly
        function onOperationDone(trashed, moved) {
            browser.opReload = true;
            const cur = browser.entries[grid.currentIndex];
            browser.selectAfterLoad = cur && trashed.indexOf(cur.path) < 0 && moved[cur.path] === undefined ? cur.path : "";
            browser.keepIndex = grid.currentIndex;
            browser.marks = {};
            const n = Object.keys(moved).length;
            if (browser.st.lastError !== "")
                browser.hint = browser.st.lastError;
            else if (n > 0)
                browser.showNotice("Moved " + (n === 1 ? "1 item" : n + " items") + " here");
            else if (trashed.length > 0)
                browser.showNotice("Moved " + (trashed.length === 1 ? "1 item" : trashed.length + " items") + " to trash");
        }

        // Sorted: read again as after a file operation (no entrance), selection at the same place
        function onSorted(renamed) {
            browser.sortOpen = false;
            browser.opReload = true;
            browser.selectAfterLoad = "";
            browser.keepIndex = grid.currentIndex;
            browser.marks = {};
            browser.showNotice(renamed > 0 ? "Sorted by date · " + renamed + (renamed === 1 ? " file renamed" : " files renamed") : "Already sorted by date");
        }

        target: MediaBrowserState
    }

    Connections {
        // Unlocked: read the content, it glides in as when entering a folder
        function onUnlocked(mount) {
            if (mount !== browser.st.dir)
                return ;

            browser.navDir = 1;
            browser.st.load(mount);
        }

        function onWrongPassword() {
            shake.restart();
            pw.forceActiveFocus();
        }

        target: VaultService
    }

    // If reading hangs: open anyway
    Timer {
        id: prepareTimer

        interval: 300
        onTriggered: {
            if (browser.preparing) {
                browser.preparing = false;
                browser.open = true;
            }
        }
    }

    // Only search when typing has stopped briefly (every search reads all subfolders)
    Timer {
        id: searchTimer

        interval: 110
        onTriggered: {
            if (browser.searchActive)
                browser.st.search(browser.st.dir, browser.query.trim());

        }
    }

    Connections {
        function onResultsChanged() {
            if (browser.searchActive)
                Qt.callLater(() => {
                browser.syncModel();
                browser.select(0);
            });

        }

        target: MediaBrowserState
    }

    Timer {
        id: trashTimer

        interval: 4000
        onTriggered: {
            if (browser.confirmTrash) {
                browser.confirmTrash = false;
                browser.hint = "";
            }
        }
    }

    Timer {
        id: noticeTimer

        interval: 2600
        onTriggered: browser.notice = ""
    }

    Timer {
        id: ggTimer

        interval: 400
    }

    NumberAnimation {
        id: outAnim

        target: pane
        property: "opacity"
        to: 0
        duration: 110
        easing.type: Easing.InCubic
    }

    ParallelAnimation {
        id: inAnim

        NumberAnimation {
            target: pane
            property: "x"
            to: 0
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: pane
            property: "opacity"
            to: 1
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

    }

    Behavior on openK {
        NumberAnimation {
            duration: browser.open ? 420 : 240
            easing.type: Easing.OutCubic
        }

    }

    // Covers the card (same color and rounding: the card only clips rectangularly)
    Rectangle {
        anchors.fill: parent
        radius: browser.backdropRadius
        opacity: browser.backdropK
        color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.04))

        // Clicks and the mouse wheel must not fall through to the editor underneath (the wheel zooms there)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: (wheel) => {
                wheel.accepted = true;
            }
        }

    }

    // Header, grid and footer zoom together (see contentK)
    Item {
        id: content

        anchors.fill: parent
        opacity: browser.contentK
        scale: 1 + 0.045 * (1 - browser.contentK)

        // ---------- Header ----------
        BrowserTopBar {
            id: topBarPart

            browser: browser
        }

        // ---------- Raster ----------
        BrowserPane {
            id: panePart

            browser: browser
        }

        // ---------- Sort by date ----------
        // Dimming + card in the middle like an iOS dialog: where the dates come from, what changes, then
        // "Sort". Lies above grid and footer (z), a click beside cancels
        BrowserSortDialog {
            id: sortDialogPart

            browser: browser
        }

        // ---------- Footer ----------
        BrowserFooter {
            id: footerPart

            browser: browser
        }

    }

}
