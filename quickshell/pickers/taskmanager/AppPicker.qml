import "../../common/Fuzzy.js" as Fuzzy
import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Task manager in the look of the clipboard picker (same size, intro, scroll physics,
// search, segmented control, card strip + list, keyboard nav).
//
//  • Search       : filters by app name, window title and class
//  • Segmented    : sorting  Recent (last used) · CPU (usage descending) · RAM (memory descending)
//  • Cards        : one card per workspace (number, window count, app icons)
//                   Click/Enter = filter the list to this workspace (again = clear)
//                   Right-click/Shift+Enter = jump to that workspace
//  • List         : Click/Shift+Enter = focus the window · Enter/middle click/Ctrl+D = close
//                   Ctrl+Shift+D or Shift+click on ✕ = kill the process hard (kill -9)
//  • Recent       : only windows that are really open (mapped)
//  • CPU / RAM    : window apps (incl. child processes) AND all background processes,
//                   grouped by program, updated every 2.5 s (from /proc/*/stat).
//                   CPU = share of the whole CPU (all cores = 100 %) since the last measurement
//  • Close        : the window is closed cleanly. If the app keeps running invisibly afterwards
//                   (tray, e.g. Discord), its whole process tree is ended.
//  • Hyprland     : dispatches go through Lua (hyprctl dispatch 'hl.dsp...')
Item {
    id: root

    // ==== Bridges: ids that live in the parts / services (taskmanager/*.qml), under fixed names for core and parts ====
    readonly property var searchInput: headerPart.searchField
    readonly property var strip: stripSectionPart.stripView
    readonly property var list: listSectionPart.listView
    readonly property var control: controlService
    readonly property var fmt: fmtService
    readonly property var procs: procsService
    // Core objects reached from services/parts
    readonly property var lookupTimer: lookupTimerObj
    readonly property var listScroll: listScrollObj
    readonly property var stripScroll: stripScrollObj

    // ───────────────────────── Layout constants (same as the clipboard) ─────────────────────────
    readonly property real pad: 16
    readonly property real bleed: 8
    readonly property real cardSize: 120
    readonly property real cardGap: 12
    readonly property real cardStride: cardSize + cardGap
    readonly property real rowH: 52
    readonly property real rowGap: 4
    readonly property real rowStride: rowH + rowGap
    readonly property real listMaxH: 6 * rowStride - rowGap
    readonly property real panelWidth: Math.min(680, width - 48)
    readonly property real innerWidth: panelWidth - 2 * pad
    readonly property string mono: Theme.font
    // ───────────────────────── State ─────────────────────────
    readonly property int noWs: -9999
    property string sortMode: "recent"
    readonly property bool procMode: sortMode === "memory" || sortMode === "cpu"
    property string zone: "list"
    property int listIndex: 0
    property int stripIndex: 0
    property string selId: ""
    property int wsFilter: noWs
    property string dyingId: ""
    property var dyingApp: null
    property bool dyingHard: false
    property bool intro: true
    property real shown: 0
    property real lastMouseX: -1
    property real lastMouseY: -1
    // Memory/CPU: memMap (kB) and cpuMap (%) = current values per key (pid or "g:<name>"),
    // sortSnap = snapshot of the values of the active mode that is sorted by (so the list does not
    // jump on every tick)
    property var memMap: ({})
    property var cpuMap: ({})
    property var sortSnap: ({})
    // CPU time (ticks) per pid from the last measurement; CPU values only exist from the second measurement on
    property var prevTicks: ({})
    property real prevTime: 0
    property bool cpuReady: false
    // Total usage (summary above the list in the CPU/RAM tab): CPU from /proc/stat (line "cpu"),
    // RAM from /proc/meminfo (used = MemTotal - MemAvailable, like free/btop)
    property real sysCpu: 0
    property real prevCpuBusy: 0
    property real prevCpuAll: 0
    property int cores: 1
    property real sysMemUsedKb: 0
    property real sysMemTotalKb: 0
    // All process groups of the last measurement (mem, cpu, pids); applyGroups picks from them per mode
    property var allGroups: []
    // Background processes (CPU/RAM mode only): entries are only rebuilt when the selection changes
    property var ramGroups: []
    property string ramKey: ""
    property var groupInfo: ({})
    // Chosen process groups. Their entries are only built in CPU/RAM mode (buildRamGroups);
    // before, an icon was looked up for every background process on every opening: the first time
    // Qt searches the whole icon theme for it (10-30 ms per process) -> ~0.5 s hang in the intro
    property var rawGroups: []
    // Name + icon per program, filled piece by piece by the lookupTimer
    property var groupLookups: ({})
    property var lookupQueue: []
    readonly property real minGroupKb: 10240
    // CPU: a group appears from 0.1 % and stays while it is above 0.02 % (otherwise the list flickers)
    readonly property real minGroupCpu: 0.1
    readonly property real keepGroupCpu: 0.02
    readonly property int maxGroups: 80
    // These programs cannot be ended from the list
    readonly property var protectedComms: ["systemd", "Hyprland", "hyprland", ".Hyprland-wrapp", "quickshell", "dbus-daemon", "dbus-broker", "dbus-broker-lau"]
    // ───────────────────────── Data ─────────────────────────
    readonly property string needle: PickerManager.searchText.toLowerCase()
    readonly property var ignored: ["ueberzug", "xwaylandvideobridge"]
    readonly property int focusedWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
    readonly property var baseApps: {
        const v = Hyprland.toplevels.values;
        const out = [];
        for (let i = 0; i < v.length; i++) {
            const t = v[i];
            if (!isApp(t))
                continue;

            const o = t.lastIpcObject ?? ({});
            const cls = appClass(t);
            const entry = cls !== "" ? DesktopEntries.heuristicLookup(cls) : null;
            const title = t.title ?? "";
            const name = entry?.name ?? (cls !== "" ? cls : title);
            const pid = o["pid"] ?? 0;
            out.push({
                "id": t.address,
                "t": t,
                "isWindow": true,
                "name": name,
                "title": title,
                "cls": cls,
                "icon": iconFor(entry, cls),
                "pid": pid,
                "memKey": pid,
                "ws": t.workspace ? t.workspace.id : 0,
                "wsName": t.workspace ? t.workspace.name : "",
                "floating": o["floating"] === true,
                "focusRank": o["focusHistoryID"] ?? 999,
                "hay": (name + " " + title + " " + cls).toLowerCase()
            });
        }
        return out;
    }
    readonly property var searchedApps: {
        if (needle === "")
            return baseApps;

        // Fuzzy filter (common/Fuzzy.js): "vsc" finds Visual Studio Code; the order stays (sort tabs)
        return baseApps.filter((a) => {
            return Fuzzy.scoreWords(needle, a.hay) > 0;
        });
    }
    readonly property var wsCards: {
        const m = {};
        const ids = [];
        for (let i = 0; i < searchedApps.length; i++) {
            const a = searchedApps[i];
            if (!m[a.ws]) {
                m[a.ws] = {
                    "id": a.ws,
                    "name": a.wsName,
                    "label": a.ws > 0 ? String(a.ws) : (a.ws === 0 ? "?" : "S"),
                    "apps": []
                };
                ids.push(a.ws);
            }
            m[a.ws].apps.push(a);
        }
        const rank = (x) => {
            return x > 0 ? x : 1e+06 - x;
        };
        ids.sort((x, y) => {
            return rank(x) - rank(y);
        });
        return ids.map((k) => {
            return m[k];
        });
    }
    readonly property bool wsFilterValid: wsFilter !== noWs && wsCards.some((c) => {
        return c.id === wsFilter;
    })
    readonly property int effWs: wsFilterValid ? wsFilter : noWs
    readonly property var listApps: {
        const ws = effWs;
        let arr = ws === noWs ? searchedApps.slice() : searchedApps.filter((a) => {
            return a.ws === ws;
        });
        if (procMode) {
            const mm = sortSnap;
            // Several windows of the same app share one process: show it only once
            const seen = {};
            arr = arr.filter((a) => {
                if (a.pid <= 0)
                    return true;

                if (seen[a.pid])
                    return false;

                seen[a.pid] = true;
                return true;
            });
            // Plus the background processes that use CPU or RAM (not with a workspace filter)
            if (ws === noWs) {
                const groups = ramGroups;
                for (let i = 0; i < groups.length; i++) {
                    if (needle === "" || Fuzzy.scoreWords(needle, groups[i].hay) > 0)
                        arr.push(groups[i]);

                }
            }
            arr.sort((a, b) => {
                return memOf(b.memKey, mm) - memOf(a.memKey, mm);
            });
        } else {
            arr.sort((a, b) => {
                return a.focusRank - b.focusRank;
            });
        }
        return arr;
    }
    readonly property bool showStrip: wsCards.length > 1
    readonly property bool showList: listApps.length > 0
    readonly property bool isEmpty: !showList
    readonly property real listTotal: Math.max(0, listApps.length * rowStride - rowGap)
    readonly property real maxMem: {
        let m = 1;
        for (let i = 0; i < listApps.length; i++)
            m = Math.max(m, memOf(listApps[i].memKey, memMap));
        return m;
    }
    // At least 10 %: with an almost idle machine the smallest value would otherwise already be a full bar
    readonly property real maxCpu: {
        let m = 10;
        for (let i = 0; i < listApps.length; i++)
            m = Math.max(m, memOf(listApps[i].memKey, cpuMap));
        return m;
    }
    readonly property var sortModel: [{
        "key": "recent",
        "label": "Recent"
    }, {
        "key": "cpu",
        "label": "CPU"
    }, {
        "key": "memory",
        "label": "RAM"
    }]
    // ───────────────────────── Helpers ─────────────────────────
    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    function appClass(t) {
        const o = t.lastIpcObject;
        const fromWayland = t.wayland ? t.wayland.appId : "";
        return fromWayland || (o ? (o["class"] ?? "") : "");
    }

    // Only windows that are really open (mapped) right now
    function isApp(t) {
        if (t.address === "")
            return false;

        const o = t.lastIpcObject;
        // Without fresh IPC data it is unclear whether the window is really open
        if (!o || o["mapped"] !== true)
            return false;

        if (!(o["pid"] > 0))
            return false;

        if (!t.workspace)
            return false;

        const cls = appClass(t).toLowerCase();
        const title = (t.title ?? "").toLowerCase();
        if (cls === "" && title === "")
            return false;

        for (let i = 0; i < ignored.length; i++) {
            if (cls.indexOf(ignored[i]) >= 0 || title.indexOf(ignored[i]) >= 0)
                return false;

        }
        const sz = o["size"];
        if (sz && sz.length >= 2 && sz[0] > 0 && sz[1] > 0 && sz[0] < 40 && sz[1] < 40)
            return false;

        return true;
    }

    function iconFor(entry, cls) {
        if (entry && entry.icon) {
            const p = Quickshell.iconPath(entry.icon, true);
            if (p)
                return p;

        }
        if (cls !== "") {
            const p2 = Quickshell.iconPath(cls.toLowerCase(), true);
            if (p2)
                return p2;

        }
        return "";
    }

    // ───────────────────────── Memory (ps) ─────────────────────────
    function memOf(key, map) {
        return (map && key && map[key]) ? map[key] : 0;
    }

    // ───────────────────────── Selection ─────────────────────────
    function selectList(i) {
        listIndex = i;
        selId = (i >= 0 && i < listApps.length) ? listApps[i].id : "";
    }

    function normalizeZone() {
        if (zone === "strip" && !showStrip)
            zone = "list";
        else if (zone === "list" && !showList && showStrip)
            zone = "strip";
    }

    function clampSelection() {
        const fi = selId !== "" ? listApps.findIndex((a) => {
            return a.id === selId;
        }) : -1;
        if (fi >= 0)
            listIndex = fi;

        listIndex = Math.max(0, Math.min(listIndex, listApps.length - 1));
        stripIndex = Math.max(0, Math.min(stripIndex, wsCards.length - 1));
        selId = listApps.length > 0 ? listApps[listIndex].id : "";
        normalizeZone();
    }

    function resetList() {
        listScroll.stop();
        list.positionViewAtBeginning();
        // Recent: the first app is the current window -> the selection starts on the second (Alt-Tab feel)
        const startIdx = (sortMode === "recent" && listApps.length > 1 && listApps[0].focusRank === 0) ? 1 : 0;
        selectList(startIdx);
    }

    function resetSelection() {
        stripScroll.stop();
        strip.contentX = -strip.leftMargin;
        resetList();
        const fi = wsCards.findIndex((c) => {
            return c.id === focusedWsId;
        });
        stripIndex = fi >= 0 ? fi : 0;
        zone = "list";
        normalizeZone();
        scrollStripTo(stripIndex);
    }

    function setSort(m) {
        if (sortMode === m)
            return ;

        sortMode = m;
        // CPU and RAM show different background groups
        root.procs.applyGroups(true);
        root.procs.buildRamGroups();
        Qt.callLater(resetList);
    }

    function cycleSort(dir) {
        const keys = ["recent", "cpu", "memory"];
        const i = keys.indexOf(sortMode);
        setSort(keys[(i + dir + keys.length) % keys.length]);
    }

    function hoverSelect(target, mouse, zoneName, idx) {
        const p = target.mapToItem(null, mouse.x, mouse.y);
        if (Math.abs(p.x - lastMouseX) < 3 && Math.abs(p.y - lastMouseY) < 3)
            return ;

        lastMouseX = p.x;
        lastMouseY = p.y;
        zone = zoneName;
        if (zoneName === "list")
            selectList(idx);
        else
            stripIndex = idx;
    }

    // ───────────────────────── Scrolling (animated) ─────────────────────────
    function animateListTo(y) {
        const minY = list.originY;
        const maxY = minY + Math.max(0, listTotal - list.height);
        listScroll.stop();
        const to = Math.max(minY, Math.min(y, maxY));
        if (Math.abs(to - list.contentY) < 0.5)
            return ;

        listScroll.to = to;
        listScroll.start();
    }

    function animateStripTo(x) {
        const minX = -strip.leftMargin;
        const maxX = Math.max(minX, wsCards.length * cardStride - cardGap + strip.rightMargin - strip.width);
        const to = Math.max(minX, Math.min(x, maxX));
        const running = stripScroll.running;
        stripScroll.stop();
        if (!running && Math.abs(to - strip.contentX) < 0.5)
            return ;

        stripScroll.to = to;
        stripScroll.start();
    }

    function scrollListTo(i) {
        const top = list.originY + i * rowStride;
        const bottom = top + rowH;
        let to = list.contentY;
        if (top < to)
            to = top;
        else if (bottom > to + list.height)
            to = bottom - list.height;
        animateListTo(to);
    }

    function scrollStripTo(i) {
        const left = i * cardStride;
        const right = left + cardSize;
        let to = strip.contentX;
        if (left - 10 < to)
            to = left - 10;
        else if (right + 10 > to + strip.width)
            to = right + 10 - strip.width;
        animateStripTo(to);
    }

    // ───────────────────────── Navigation ─────────────────────────
    function moveVertical(dir) {
        if (dir > 0) {
            if (zone === "strip") {
                if (showList) {
                    zone = "list";
                    scrollListTo(listIndex);
                }
            } else if (listIndex < listApps.length - 1) {
                selectList(listIndex + 1);
                scrollListTo(listIndex);
            }
        } else if (zone === "list") {
            if (listIndex > 0) {
                selectList(listIndex - 1);
                scrollListTo(listIndex);
            } else if (showStrip) {
                zone = "strip";
                scrollStripTo(stripIndex);
            }
        }
    }

    function moveHorizontal(dir) {
        const n = stripIndex + dir;
        if (n >= 0 && n < wsCards.length) {
            stripIndex = n;
            scrollStripTo(n);
        }
    }

    // ───────────────────────── Actions ─────────────────────────
    function currentApp() {
        if (zone === "list" && showList)
            return listApps[listIndex];

        return undefined;
    }

    function currentCard() {
        if (zone === "strip" && showStrip)
            return wsCards[stripIndex];

        return undefined;
    }

    function toggleWs(card) {
        wsFilter = (effWs === card.id) ? noWs : card.id;
        Qt.callLater(resetList);
    }

    function activateCurrent(alt) {
        if (zone === "strip") {
            const c = currentCard();
            if (!c)
                return ;

            if (alt)
                root.control.goToWorkspace(c);
            else
                toggleWs(c);
            return ;
        }
        const a = currentApp();
        if (!a)
            return ;

        // Enter ends (like Ctrl+D, with the closing animation), Shift+Enter focuses. Deliberately this
        // way round: in the task manager ending is the main action, focusing also works with a click
        if (!alt) {
            requestClose(a, false);
        } else if (a.isWindow) {
            root.control.focusWindow(a.t);
            PickerManager.close();
        }
    }

    function closeCurrent(hard) {
        const a = currentApp();
        if (a)
            requestClose(a, hard);

    }

    function commitDying() {
        if (dyingId === "")
            return ;

        const a = dyingApp;
        const hard = dyingHard;
        dyingId = "";
        dyingApp = null;
        if (!a)
            return ;

        if (hard)
            root.control.killApp(a);
        else
            root.control.closeApp(a);
    }

    function requestClose(a, hard) {
        if (root.control.isProtected(a))
            return ;

        if (dyingId !== "")
            commitDying();

        dyingId = a.id;
        dyingApp = a;
        dyingHard = hard;
        deleteTimer.restart();
    }

    // Closing: reverse of the intro (panel glides down, shrinks, fades out).
    // Called by PickerWindow, the window stays visible briefly for it.
    function playOutro() {
        introAnim.stop();
        outroAnim.restart();
    }

    function playIntro() {
        outroAnim.stop();
        intro = true;
        // Measure the CPU again: otherwise the first measurement would count all the time the picker was closed
        prevTicks = {};
        prevTime = 0;
        prevCpuAll = 0;
        cpuReady = false;
        introTimer.restart();
        introAnim.restart();
        // Get fresh window data, so only really open windows appear
        Hyprland.refreshToplevels();
        resetSelection();
    }

    Component.onCompleted: playIntro()
    onVisibleChanged: {
        if (visible)
            playIntro();

    }
    onListAppsChanged: clampSelection()
    onWsCardsChanged: clampSelection()
    onBaseAppsChanged: {
        if (intro)
            Qt.callLater(resetSelection);

    }

    // ───────────────────────── Services (logic in own files) ─────────────────────────
    ProcControl {
        id: controlService

        picker: root
    }

    TaskFormat {
        id: fmtService

        picker: root
    }

    ProcScanner {
        id: procsService

        picker: root
    }

    // ───────────────────────── Timers & animations ─────────────────────────
    Timer {
        id: introTimer

        interval: 700
        running: true
        onTriggered: root.intro = false
    }

    Timer {
        id: deleteTimer

        interval: 230
        onTriggered: root.commitDying()
    }

    // Looks up names + icons of the background processes, per tick only as many as fit in ~8 ms
    // (unknown icons cost 10-30 ms the first time, then Qt has them cached)
    Timer {
        id: lookupTimerObj

        interval: 16
        repeat: true
        onTriggered: {
            const t0 = Date.now();
            const q = root.lookupQueue.slice();
            const l = Object.assign({}, root.groupLookups);
            while (q.length > 0 && (Date.now() - t0 < 8 || q.length === root.lookupQueue.length)) {
                const comm = q.shift();
                const entry = DesktopEntries.heuristicLookup(comm);
                l[comm] = {
                    "name": entry?.name ?? comm,
                    "icon": root.iconFor(entry, comm)
                };
            }
            root.lookupQueue = q;
            root.groupLookups = l;
            // Only rebuild the list when everything is there (a rebuild resets the list)
            if (q.length === 0) {
                stop();
                if (root.procMode)
                    root.ramGroups = root.rawGroups.map(root.procs.groupEntry);

            }
        }
    }

    // Memory and CPU time of all processes, only while the picker is visible. One read instead of ps:
    // ps only knows the average CPU since the process started, not the current usage.
    Process {
        id: psProc

        command: ["sh", "-c", "echo \"$(getconf PAGESIZE) $(getconf CLK_TCK) $(nproc)\"; head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; cat /proc/[0-9]*/stat 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: root.procs.parseProcs(text)
        }

    }

    // The second measurement already after 0.8 s: only from then on there are CPU values
    Timer {
        interval: root.cpuReady ? 2500 : 800
        repeat: true
        running: root.visible
        triggeredOnStart: true
        onTriggered: {
            if (!psProc.running)
                psProc.running = true;

        }
    }

    NumberAnimation {
        id: introAnim

        target: root
        property: "shown"
        from: 0
        to: 1
        duration: 520
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

    // Faster than the intro and accelerating (ease-in) -> feels snappy instead of sluggish
    NumberAnimation {
        id: outroAnim

        target: root
        property: "shown"
        to: 0
        duration: 200
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.accelerate
    }

    NumberAnimation {
        id: listScrollObj

        target: list
        property: "contentY"
        duration: Appearance.anim.durations.normal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

    NumberAnimation {
        id: stripScrollObj

        target: strip
        property: "contentX"
        duration: 340
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

    Connections {
        function onSearchTextChanged() {
            Qt.callLater(root.resetSelection);
        }

        target: PickerManager
    }

    // Click outside the panel closes the picker.
    MouseArea {
        anchors.fill: parent
        onClicked: PickerManager.close()
    }

    // ═════════════════════════ Panel ═════════════════════════
    Item {
        id: panel

        width: root.panelWidth
        height: column.implicitHeight + 2 * root.pad
        x: (root.width - width) / 2
        y: Math.max(40, root.height * 0.12) + (1 - root.shown) * 24
        opacity: Math.min(1, root.shown * 1.6)
        scale: 0.95 + 0.05 * root.shown
        transformOrigin: Item.Top

        SoftShadow {
            panel: true
        }

        Rectangle {
            anchors.fill: parent
            radius: 28
            color: WalColors.withAlpha(WalColors.color0, 0.97)
            border.width: 1
            border.color: WalColors.withAlpha(WalColors.color7, 0.09)
        }

        // Swallows clicks on the panel so the backdrop doesn't close it.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: column

            x: root.pad
            y: root.pad
            width: root.innerWidth
            spacing: 0

            // ───────────── Header: search + sort ─────────────
            TaskHeader {
                id: headerPart

                picker: root
            }

            // ───────────── Workspace cards ─────────────
            TaskStrip {
                id: stripSectionPart

                picker: root
            }

            // ───────────── Total usage (CPU/RAM tab only) ─────────────
            // Plain without a card: value on the left, extra on the right, below it a fine line for the usage
            TaskTotals {
                id: totalSectionPart

                picker: root
            }

            // ───────────── App list ─────────────
            TaskList {
                id: listSectionPart

                picker: root
            }

            // ───────────── Empty state ─────────────
            TaskEmpty {
                id: emptyStatePart

                picker: root
            }

        }

    }

}
