import "../../common"
import "../../common/Fuzzy.js" as Fuzzy
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: root

    // ==== Bridges: ids that live in the parts (music/*.qml), under fixed names for core and parts ====
    readonly property var searchBar: searchBarPart
    readonly property var searchInput: searchBarPart.searchInputField
    readonly property var linkInput: searchBarPart.linkInputField
    readonly property var queueTrigger: queueTriggerPart
    readonly property var queueIcon: queueTriggerPart.queueIconItem
    readonly property var queuePulse: queueTriggerPart.queuePulseAnim
    readonly property var sortRow: sortRowPart
    readonly property var gridArea: gridAreaPart
    readonly property var grid: gridAreaPart.gridView
    readonly property var scrollAnim: gridAreaPart.scrollAnimation
    readonly property var dlCard: dlCardPart
    readonly property var queueReveal: queueRevealPart
    readonly property var queuePanel: queueRevealPart.queuePanelItem
    readonly property var queueList: queueRevealPart.queueListView

    // Song list and cover cache come from the singleton.
    property var allSongs: MusicPickerState.allSongs
    // Play heat taken once per opening (MusicPickerState.heatMap), so a song being counted does not
    // reorder the grid under the mouse
    property var heatSnap: ({
    })
    readonly property string sortMode: MusicPickerState.sortMode
    // Search filters, the order comes from the sort row below the search bar. allSongs is sorted by
    // name, so name is the tie-break everywhere (never played songs follow the played ones A-Z).
    property var filteredSongs: {
        // Fuzzy search (common/Fuzzy.js): "gx" finds "Galaxy". With a search text the best hits come first,
        // songs with the same score keep the order of the sort row.
        const q = PickerManager.searchText;
        const songTexts = (song) => {
            const s = song.toLowerCase();
            return [s, s.split("/").pop()];
        };
        const list = Fuzzy.filter(allSongs, q, songTexts);
        if (sortMode === "name")
            return Fuzzy.rank(list, q, songTexts);

        const order = {
        };
        list.forEach((song, i) => {
            order[song] = i;
        });
        const key = sortMode === "recent" ? MusicPickerState.songAdded : heatSnap;
        // Sort a copy: without a search text list IS allSongs, and sorting that in place would
        // hand back the same array every time (no change signal, and the name order would be gone)
        return Fuzzy.rank(list.slice().sort((a, b) => {
            return ((key[b] || 0) - (key[a] || 0)) || (order[a] - order[b]);
        }), q, songTexts);
    }
    property var coverCache: MusicPickerState.coverCache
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

    // Download view, built like wallhaven (wallpaper) and the file browser (VPN): the search bar
    // stays and becomes the link field, the + button becomes the X, and instead of the songs the
    // download stage glides in
    property bool addOpen: false
    // 0 = songs, 1 = download (soft transition like browseT in wallpaper/VPN)
    property real addT: addOpen ? 1 : 0
    property bool queueOpen: false
    property real queueT: queueOpen ? 1 : 0
    readonly property bool canToggleQueue: MusicPickerState.pickerVisible && !addOpen
    readonly property var queue: MusicPickerState.queue
    readonly property string nowPlaying: MusicPickerState.nowPlaying
    readonly property string musicDir: MusicPickerState.musicDir
    // The most recently downloaded song (empty when multiple songs)
    readonly property string resultPath: (MusicPickerState.dlName !== "" && MusicPickerState.dlName.indexOf(" Songs") === -1) ? MusicPickerState.dlName + ".mp3" : ""
    readonly property real cellW: Theme.pickerCellW
    readonly property real cellH: Theme.pickerCellH
    readonly property int gridColumns: Math.max(1, Math.min(5, Math.floor((width - Theme.px(96)) / cellW)))
    readonly property real boxSize: Theme.pickerTile
    readonly property real boxRadius: Theme.pickerTileRadius
    readonly property real coverSize: 84
    readonly property real coverRadius: 15
    // ==== Tab switch: only the content animates, the search bar always stays ====
    // tabIn: 0 = content hidden, 1 = fully there. The search bar (and the + button) on the other hand
    // switches right away, so it never flickers or moves during the switch.
    // Also active during the closing animation, so everything fades out together
    readonly property bool tabActive: PickerManager.activePicker === "music" || PickerManager.closingPicker === "music"
    property real tabIn: tabActive ? 1 : 0
    // ==== Elements fade in one after another when showing (as in the clipboard) ====
    // intro: short time window in which newly created elements play the animation.
    // introRun: counted up, so elements that already exist play it too.
    property bool intro: false
    property int introRun: 0

    function playIntro() {
        heatSnap = MusicPickerState.heatMap();
        intro = true;
        introTimer.restart();
        introRun++;
    }

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    // Plays a song right away. The user's queue survives: the played song drops
    // out of it, the rest is inserted again behind the new song.
    function playSong(songPath, keepOpen) {
        if (!songPath || MusicPickerState.queueSyncing)
            return ;

        MusicPickerState.playSong(songPath);
        if (!keepOpen)
            MusicPickerState.close();

    }

    function displayName(songPath) {
        return MusicPickerState.displayName(songPath);
    }

    function coverUrl(songPath) {
        const cover = root.coverCache[songPath];
        return cover ? "file://" + cover : "";
    }

    function toggleQueueView() {
        if (queueOpen) {
            closeQueue();
        } else {
            queueOpen = true;
            queueList.currentIndex = root.queue.length > 0 ? 0 : -1;
            queueList.positionViewAtBeginning();
            queueList.forceActiveFocus();
        }
    }

    function closeQueue() {
        queueOpen = false;
        root.focusSearch();
    }

    // ==== Queue ====
    // Add to / remove from the queue. srcItem = item the record flies away from.
    function toggleQueue(songPath, srcItem) {
        if (!songPath || MusicPickerState.queueSyncing)
            return ;

        const idx = MusicPickerState.queue.indexOf(songPath);
        if (idx !== -1) {
            MusicPickerState.removeFromQueue(idx);
            return ;
        }
        // Nothing is playing -> there is nothing to queue behind, just start it
        if (MusicPickerState.nowPlaying === "") {
            root.playSong(songPath, true);
            return ;
        }
        if (srcItem)
            root.flyToQueue(songPath, srcItem);

        MusicPickerState.addToQueue(songPath);
    }

    // The record lands at the icon in the search bar.
    function flyToQueue(songPath, srcItem) {
        const from = srcItem.mapToItem(root, srcItem.width / 2, srcItem.height / 2);
        const to = queueIcon.mapToItem(root, queueIcon.width / 2, queueIcon.height / 2);
        flyerComp.createObject(root, {
            "fromX": from.x,
            "fromY": from.y,
            "toX": to.x,
            "toY": to.y,
            "cover": root.coverUrl(songPath)
        });
    }

    // ==== Download view ====
    function openAdd(prefill) {
        root.addOpen = true;
        root.queueOpen = false;
        if (prefill)
            linkInput.text = prefill;
        else if (linkInput.text === "" && MusicPickerState.dlPhase === "idle")
            clipPaste.running = true; // Suggest link from clipboard
        Qt.callLater(linkInput.forceActiveFocus);
    }

    function closeAdd() {
        root.addOpen = false;
        searchInput.forceActiveFocus();
    }

    function toggleAdd() {
        if (root.addOpen)
            closeAdd();
        else
            openAdd("");
    }

    // If a download is already running, the link goes into the queue and the field is cleared
    function submitLink() {
        if (MusicPickerState.downloadUrl(linkInput.text) === "queued")
            linkInput.text = "";

    }

    // Acknowledge done/error and enter another link
    function another(clearText) {
        MusicPickerState.dlAck();
        if (clearText)
            linkInput.text = "";

        linkInput.forceActiveFocus();
    }

    onTabActiveChanged: {
        if (tabActive)
            playIntro();

    }
    Component.onCompleted: {
        // Ensure the song list is loaded,
        // in case the picker is opened first.
        MusicPickerState.loadSongs();
        if (tabActive)
            playIntro();

    }
    // Only after the ScriptModel update: otherwise the GridView holds on to the old selection when inserting
    onFilteredSongsChanged: Qt.callLater(() => {
        grid.currentIndex = 0;
    })
    Behavior on addT {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.standard
        }

    }

    Behavior on queueT {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.standard
        }
    }

    Shortcut {
        sequence: "Alt+S"
        enabled: root.tabActive && !root.addOpen
        onActivated: MusicPickerState.cycleSort(1)
    }

    Shortcut {
        sequence: "Alt+Q"
        enabled: root.canToggleQueue
        onActivated: root.toggleQueueView()
    }

    Keys.onEscapePressed: {
        if (root.queueOpen)
            root.closeQueue();
        else if (root.addOpen)
            root.closeAdd();
        else
            MusicPickerState.close();
    }
    Keys.onReturnPressed: (event) => {
        // In download mode, Enter must not start a (hidden) song
        if (root.addOpen || root.filteredSongs.length === 0)
            return ;

        const song = root.filteredSongs[grid.currentIndex];
        // Ctrl+Enter = add to queue, Enter = play now
        if (event.modifiers & Qt.ControlModifier)
            root.toggleQueue(song, grid.currentItem);
        else
            root.playSong(song);
    }

    Timer {
        id: introTimer

        interval: 700
        onTriggered: root.intro = false
    }

    // Read clipboard (wl-clipboard); only valid links are accepted
    Process {
        id: clipPaste

        command: ["wl-paste", "-n"]

        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (MusicPickerState.serviceOf(t) !== "" && linkInput.text === "")
                    linkInput.text = t;

            }
        }

    }

    Connections {
        function onDlDoneCounterChanged() {
            linkInput.text = "";
            // Prepare cover of the new song for the result display
            if (root.resultPath !== "")
                MusicPickerState.requestCover(root.resultPath);

        }

        function onPickerVisibleChanged() {
            if (!MusicPickerState.pickerVisible)
                root.queueOpen = false;
        }

        target: MusicPickerState
    }

    // ==== Search bar with switcher (the link field in download mode) ====
    // Stays unchanged in both views as in wallpaper/VPN; only the icon, placeholder and
    // the input field change
    MusicSearchBar {
        id: searchBarPart

        picker: root
    }

    // ==== Button next to the search: download songs by link (as in wallpaper and VPN) ====
    // Shared building block (PickerAddButton): in download mode it becomes the X, the number shows running +
    // waiting downloads; if one runs with the view closed, a ring spins, afterwards a green dot
    PickerAddButton {
        id: addButton

        visible: root.tabActive
        anchors.left: searchBar.right
        anchors.leftMargin: 10
        anchors.verticalCenter: searchBar.verticalCenter
        progress: root.addT
        busy: MusicPickerState.dlBusy && !root.addOpen
        count: (MusicPickerState.dlBusy ? 1 : 0) + MusicPickerState.dlQueue.length
        doneDot: MusicPickerState.dlPhase === "done" && !root.addOpen
        onClicked: root.toggleAdd()
    }

    // Queue and download sit on the same axis as the shared search.
    QueueButton {
        id: queueTriggerPart

        picker: root
    }

    // ==== Sort row: quiet words below the search, a dot glides under the active one ====
    MusicSortRow {
        id: sortRowPart

        picker: root
    }

    // ==== Song grid ====
    MusicGrid {
        id: gridAreaPart

        picker: root
    }

    // ==== Download view: replaces the song grid (like the wallhaven hits in wallpaper) ====
    // No own window anymore: the link field is the search bar on top, below it the stage glides in
    // (ring on the left, text + stages + buttons on the right), below that the queue of links.
    MusicDownloadView {
        id: dlCardPart

        picker: root
    }

    // The bar ends at the cover edges, the grid cells reach further.
    MusicQueuePanel {
        id: queueRevealPart

        picker: root
    }

    // Flying record from the cover tile.
    Component {
        id: flyerComp

        Item {
            id: flyer

            property real fromX: 0
            property real fromY: 0
            property real toX: 0
            property real toY: 0
            property string cover: ""
            // 0..1 progress along the flight path
            property real p: 0

            width: 86
            height: 86
            z: 200
            // Straight line + sine hump = a nice arc
            x: fromX + (toX - fromX) * p - width / 2
            y: fromY + (toY - fromY) * p - Math.sin(Math.PI * p) * 140 - height / 2
            scale: 1 - 0.82 * p
            opacity: p < 0.9 ? 1 : Math.max(0, (1 - p) / 0.1)

            VinylDisc {
                size: 86
                cover: flyer.cover
                spin: true
                spinDuration: 800
                shadow: true
            }

            NumberAnimation {
                id: flight

                target: flyer
                property: "p"
                from: 0
                to: 1
                duration: 560
                easing.type: Easing.InOutCubic
                running: true
                onFinished: {
                    if (root.canToggleQueue)
                        queuePulse.restart();
                    flyer.destroy();
                }
            }

        }

    }

    // Fade out fast; fade in only briefly, because the elements animate in one by one afterwards
    Behavior on tabIn {
        NumberAnimation {
            duration: root.tabActive ? 160 : 120
            easing.type: root.tabActive ? Easing.OutCubic : Easing.InCubic
        }

    }


}
