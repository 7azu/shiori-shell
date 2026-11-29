import "../../common/Fuzzy.js" as Fuzzy
import "../../common"
import "../../dropdowns" as Dropdowns
import "../../services"
import "../parts"
import "../../common/Format.js" as Fmt
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

Item {
    id: root

    // ==== Bridges: ids that live in the parts (trash/*.qml), under their old names for core and parts ====
    readonly property var searchInput: headerPart.searchInputField
    readonly property var list: listSectionPart.listView
    readonly property var listScroll: listSectionPart.listScrollAnimation
    readonly property var footerCan: footerPart.footerTrashCan
    readonly property var emptyCountdown: footerPart.emptyCountdownAnimation

    readonly property real pad: 16
    readonly property real rowH: 56
    readonly property real rowGap: 4
    readonly property real rowStride: rowH + rowGap
    // Whole rows: half a row as a scroll hint looked cut off. That there is more
    // is shown by the flat gradient at the bottom of the list.
    readonly property real listMaxH: rowStride * 7 - rowGap
    readonly property real panelWidth: Math.min(720, width - 48)
    readonly property string mono: Theme.font
    readonly property var bezierOut: Appearance.anim.curves.outQuint
    property string filter: "all"
    property string sortKey: "date"
    property bool sortDesc: true
    property int currentIndex: 0
    property string selectedId: ""
    property string confirmId: ""
    property bool confirmEmpty: false
    // How the next row leaves the window: restore | delete | empty | filter
    property string removeKind: "filter"
    property bool intro: true
    property bool holdList: false
    property int heldRows: 0
    property real shown: 0
    property real lastMouseX: -1
    property real lastMouseY: -1
    readonly property string needle: PickerManager.searchText.toLowerCase()
    readonly property var visibleEntries: {
        const dir = sortDesc ? -1 : 1;
        const key = sortKey;
        const byName = (a, b) => {
            return a.lname < b.lname ? -1 : (a.lname > b.lname ? 1 : 0);
        };
        const list = TrashState.entries.filter((e) => {
            if (filter === "files" && e.isDir)
                return false;

            if (filter === "folders" && !e.isDir)
                return false;

            // Fuzzy filter (common/Fuzzy.js), the order comes from the sort row
            return needle === "" || Fuzzy.scoreWords(needle, e.hay) > 0;
        });
        return list.sort((a, b) => {
            let d = 0;
            if (key === "date")
                d = a.ts - b.ts;
            else if (key === "size")
                d = a.size - b.size;
            else if (key === "type")
                d = a.kind === b.kind ? (a.ext < b.ext ? -1 : (a.ext > b.ext ? 1 : 0)) : (a.kind < b.kind ? -1 : 1);
            else
                d = byName(a, b);
            return dir * d || byName(a, b);
        });
    }
    readonly property real visibleBytes: visibleEntries.reduce((sum, e) => {
        return sum + e.size;
    }, 0)
    property real shownBytes: visibleBytes
    readonly property bool isEmpty: TrashState.loaded && visibleEntries.length === 0 && !holdList
    readonly property var selectedEntry: visibleEntries[currentIndex] || null

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    function formatSize(bytes) {
        return Fmt.bytes(bytes);
    }

    function formatAge(ts) {
        return Fmt.ago(Date.now() / 1000 - ts, {
            "long": true
        });
    }

    function glyphFor(kind) {
        const glyphs = {
            "folder": "",
            "image": "",
            "video": "",
            "audio": "",
            "archive": "",
            "doc": "",
            "code": "",
            "link": ""
        };
        return glyphs[kind] || "";
    }

    function select(i) {
        const list = visibleEntries;
        currentIndex = Math.max(0, Math.min(i, list.length - 1));
        selectedId = list.length > 0 ? list[currentIndex].id : "";
    }

    // The selection sticks to the entry, not to the row. If it is gone, the next one moves up
    function syncSelection() {
        const i = visibleEntries.findIndex((e) => {
            return e.id === selectedId;
        });
        select(i >= 0 ? i : currentIndex);
    }

    function move(dir) {
        select(currentIndex + dir);
        scrollTo(currentIndex);
    }

    // The list always stands on whole rows (top row flush): keyboard and mouse wheel count in
    // rows, not in pixels. The target is the next row from the running target, not from an
    // intermediate position of the animation.
    function firstRow() {
        return Math.round((listScroll.running ? listScroll.to : list.contentY) / rowStride);
    }

    function scrollTo(i) {
        const rows = Math.max(1, Math.floor((list.height + rowGap) / rowStride));
        let first = firstRow();
        if (i < first)
            first = i;
        else if (i > first + rows - 1)
            first = i - rows + 1;
        animateListTo(first * rowStride);
    }

    // Mouse wheel: n rows on (n < 0 = up)
    function scrollRows(n) {
        animateListTo((firstRow() + n) * rowStride);
    }

    function animateListTo(y) {
        const to = Math.max(0, Math.min(y, Math.max(0, visibleEntries.length * rowStride - rowGap - list.height)));
        listScroll.stop();
        if (Math.abs(to - list.contentY) < 0.5)
            return ;

        listScroll.to = to;
        listScroll.start();
    }

    function resetView() {
        listScroll.stop();
        list.contentY = 0;
        select(0);
    }

    function setFilter(f) {
        if (filter === f)
            return ;

        removeKind = "filter";
        filter = f;
        Qt.callLater(resetView);
    }

    function setSort(key) {
        if (sortKey === key) {
            sortDesc = !sortDesc;
        } else {
            sortKey = key;
            // Newest, biggest first; names and types alphabetically
            sortDesc = key === "date" || key === "size";
        }
        Qt.callLater(resetView);
    }

    function cycle(list, current, dir) {
        return list[(list.indexOf(current) + dir + list.length) % list.length];
    }

    function hoverSelect(target, mouse, idx) {
        const p = target.mapToItem(null, mouse.x, mouse.y);
        if (Math.abs(p.x - lastMouseX) < 3 && Math.abs(p.y - lastMouseY) < 3)
            return ;

        lastMouseX = p.x;
        lastMouseY = p.y;
        select(idx);
    }

    function restore(entry) {
        if (!entry || entry.origin === "")
            return ;

        removeKind = "restore";
        footerCan.flap();
        TrashState.restore(entry);
    }

    // Final: needs a second press on the same entry (changing the selection cancels)
    function requestDelete(entry) {
        if (!entry)
            return ;

        if (confirmId !== entry.id) {
            confirmId = entry.id;
            confirmTimer.restart();
            return ;
        }
        confirmId = "";
        removeKind = "delete";
        footerCan.flap();
        TrashState.remove(entry);
    }

    function requestEmpty() {
        if (TrashState.emptying || TrashState.entries.length === 0)
            return ;

        if (!confirmEmpty) {
            confirmEmpty = true;
            emptyCountdown.restart();
            return ;
        }
        emptyCountdown.stop();
        confirmEmpty = false;
        removeKind = "empty";
        heldRows = visibleEntries.length;
        holdList = true;
        holdTimer.restart();
        TrashState.empty();
    }

    function playIntro() {
        outroAnim.stop();
        intro = true;
        introTimer.restart();
        introAnim.restart();
        confirmId = "";
        confirmEmpty = false;
        resetView();
    }

    function playOutro() {
        introAnim.stop();
        outroAnim.restart();
    }

    Component.onCompleted: playIntro()
    onVisibleChanged: {
        if (visible)
            playIntro();

    }
    onVisibleEntriesChanged: syncSelection()
    onSelectedIdChanged: confirmId = ""
    onNeedleChanged: {
        removeKind = "filter";
        Qt.callLater(resetView);
    }

    Timer {
        id: introTimer

        interval: 700
        onTriggered: root.intro = false
    }

    Timer {
        id: confirmTimer

        interval: 2800
        onTriggered: root.confirmId = ""
    }

    // Keeps the list open until the last entry has fallen into the trash
    Timer {
        id: holdTimer

        interval: 760
        onTriggered: root.holdList = false
    }

    NumberAnimation {
        id: introAnim

        target: root
        property: "shown"
        from: 0
        to: 1
        duration: 520
        easing.bezierCurve: root.bezierOut
    }

    NumberAnimation {
        id: outroAnim

        target: root
        property: "shown"
        to: 0
        duration: 200
        easing.bezierCurve: Appearance.anim.curves.accelerate
    }

    MouseArea {
        anchors.fill: parent
        onClicked: PickerManager.close()
    }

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

        MouseArea {
            anchors.fill: parent
            onClicked: searchInput.forceActiveFocus()
        }

        Column {
            id: column

            x: root.pad
            y: root.pad
            width: panel.width - 2 * root.pad

            TrashHeader {
                id: headerPart

                picker: root
            }

            Item {
                width: parent.width
                height: 12 + sortTabs.height

                // Sorting as plain tabs as in the stats dropdown (gliding accent line), here without the
                // gray base line (on purpose). The active tab shows the direction; clicking again reverses
                // it (setSort).
                Dropdowns.Tabs {
                    id: sortTabs

                    y: 12
                    showLine: false
                    width: 4 * 68
                    current: root.sortKey
                    model: [["date", "Date"], ["name", "Name"], ["size", "Size"], ["type", "Type"]].map((t) => {
                        return {
                            "key": t[0],
                            "label": t[1] + (t[0] === root.sortKey ? (root.sortDesc ? " ↓" : " ↑") : "")
                        };
                    })
                    onSelected: (key) => {
                        root.setSort(key);
                        searchInput.forceActiveFocus();
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    y: 12
                    height: sortTabs.height
                    verticalAlignment: Text.AlignVCenter
                    text: root.visibleEntries.length + (root.visibleEntries.length === 1 ? " item" : " items") + "  ·  " + root.formatSize(root.shownBytes)
                    font.family: root.mono
                    font.pixelSize: 11
                    color: WalColors.withAlpha(WalColors.color7, 0.45)
                }

            }

            TrashList {
                id: listSectionPart

                picker: root
            }

            TrashEmptyState {
                id: emptyStatePart

                picker: root
            }

            TrashFooter {
                id: footerPart

                picker: root
            }

        }

    }

    Behavior on shownBytes {
        NumberAnimation {
            duration: 520
            easing.bezierCurve: root.bezierOut
        }

    }

}
