import "../../common"
import "../../services"
import "../parts"
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell

Item {
    id: root

    // ==== Bridges: ids that live in the parts (clipboard/*.qml), under fixed names for core and parts ====
    readonly property var header: headerPart
    readonly property var searchInput: headerPart.searchInputField
    readonly property var imgSection: imgSectionPart
    readonly property var strip: imgSectionPart.stripView
    readonly property var stripScroll: imgSectionPart.stripScrollAnimation
    readonly property var textSection: textSectionPart
    readonly property var textList: textSectionPart.textListView
    readonly property var listScroll: textSectionPart.listScrollAnimation
    readonly property var footer: footerPart

    // ───────────────────────── Layout constants ─────────────────────────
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
    property string filter: "all"
    property string zone: "text"
    property int textIndex: 0
    property int imageIndex: 0
    property string flashId: ""
    property string dyingId: ""
    property bool confirmWipe: false
    property bool intro: true
    property real shown: 0
    property real lastMouseX: -1
    property real lastMouseY: -1
    // ───────────────────────── Data ─────────────────────────
    readonly property string needle: PickerManager.searchText.toLowerCase()
    // Pinned entries first, then the history (ClipboardState.shown)
    readonly property var entries: ClipboardState.shown
    readonly property var allImages: entries.filter((e) => {
        return e.isImage && matches(e);
    }).slice(0, ClipboardState.imageLimit)
    readonly property var allTexts: entries.filter((e) => {
        return !e.isImage && matches(e);
    }).slice(0, ClipboardState.textLimit)
    readonly property bool showImages: filter !== "text" && allImages.length > 0
    readonly property bool showTexts: filter !== "images" && allTexts.length > 0
    readonly property bool isEmpty: ClipboardState.loaded && !showImages && !showTexts
    readonly property real textTotal: Math.max(0, allTexts.length * rowStride - rowGap)
    readonly property var filterModel: [{
        "key": "all",
        "label": "All"
    }, {
        "key": "text",
        "label": "Text"
    }, {
        "key": "images",
        "label": "Images"
    }]

    function matches(e) {
        return needle === "" || e.hay.indexOf(needle) !== -1;
    }

    function focusSearch() {
        searchInput.forceActiveFocus();
    }

    // ───────────────────────── Selection ─────────────────────────
    function normalizeZone() {
        if (zone === "images" && !showImages)
            zone = "text";
        else if (zone === "text" && !showTexts && showImages)
            zone = "images";
    }

    function clampSelection() {
        textIndex = Math.max(0, Math.min(textIndex, allTexts.length - 1));
        imageIndex = Math.max(0, Math.min(imageIndex, allImages.length - 1));
        normalizeZone();
    }

    function resetSelection() {
        listScroll.stop();
        stripScroll.stop();
        textIndex = 0;
        imageIndex = 0;
        textList.positionViewAtBeginning();
        strip.contentX = -strip.leftMargin;
        const fi = allImages.length > 0 ? entries.findIndex((e) => {
            return e.id === allImages[0].id;
        }) : 1e+09;
        const ft = allTexts.length > 0 ? entries.findIndex((e) => {
            return e.id === allTexts[0].id;
        }) : 1e+09;
        zone = (showImages && (!showTexts || fi < ft)) ? "images" : "text";
        if (ClipboardState.returnToId !== "")
            Qt.callLater(restoreReturnSelection);

    }

    // Back from the editor: stand on the image you came from again. When opening, the list may
    // still change (Save creates a new entry), so it looks for the id again every time
    function restoreReturnSelection() {
        const id = ClipboardState.returnToId;
        const i = allImages.findIndex((e) => {
            return String(e.id) === String(id);
        });
        if (i < 0)
            return ;

        zone = "images";
        imageIndex = i;
        scrollStripTo(i);
    }

    function setFilter(f) {
        if (filter === f)
            return ;

        filter = f;
        Qt.callLater(resetSelection);
    }

    function cycleFilter(dir) {
        const keys = ["all", "text", "images"];
        const i = keys.indexOf(filter);
        setFilter(keys[(i + dir + keys.length) % keys.length]);
    }

    function hoverSelect(target, mouse, zoneName, idx) {
        const p = target.mapToItem(null, mouse.x, mouse.y);
        if (Math.abs(p.x - lastMouseX) < 3 && Math.abs(p.y - lastMouseY) < 3)
            return ;

        lastMouseX = p.x;
        lastMouseY = p.y;
        zone = zoneName;
        if (zoneName === "text")
            textIndex = idx;
        else
            imageIndex = idx;
    }

    // ───────────────────────── Scrolling (animated) ─────────────────────────
    function animateListTo(y) {
        const minY = textList.originY;
        const maxY = minY + Math.max(0, textTotal - textList.height);
        listScroll.stop();
        const to = Math.max(minY, Math.min(y, maxY));
        if (Math.abs(to - textList.contentY) < 0.5)
            return ;

        listScroll.to = to;
        listScroll.start();
    }

    function animateStripTo(x) {
        const minX = -strip.leftMargin;
        const maxX = Math.max(minX, allImages.length * cardStride + strip.rightMargin - strip.width);
        const to = Math.max(minX, Math.min(x, maxX));
        const running = stripScroll.running;
        stripScroll.stop();
        if (!running && Math.abs(to - strip.contentX) < 0.5)
            return ;

        stripScroll.to = to;
        stripScroll.start();
    }

    function scrollTextTo(i) {
        const top = textList.originY + i * rowStride;
        const bottom = top + rowH;
        let to = textList.contentY;
        if (top < to)
            to = top;
        else if (bottom > to + textList.height)
            to = bottom - textList.height;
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
            if (zone === "images") {
                if (showTexts) {
                    zone = "text";
                    scrollTextTo(textIndex);
                }
            } else if (textIndex < allTexts.length - 1) {
                textIndex++;
                scrollTextTo(textIndex);
            }
        } else if (zone === "text") {
            if (textIndex > 0) {
                textIndex--;
                scrollTextTo(textIndex);
            } else if (showImages) {
                zone = "images";
                scrollStripTo(imageIndex);
            }
        }
    }

    function moveHorizontal(dir) {
        const n = imageIndex + dir;
        if (n >= 0 && n < allImages.length) {
            imageIndex = n;
            scrollStripTo(n);
        }
    }

    // ───────────────────────── Actions ─────────────────────────
    function currentEntry() {
        if (zone === "images" && showImages)
            return allImages[imageIndex];

        if (showTexts)
            return allTexts[textIndex];

        return undefined;
    }

    function copyItem(e) {
        ClipboardState.copyEntry(e);
        flashId = e.id;
        closeTimer.restart();
    }

    function openImage(e) {
        if (!ClipboardState.isReady(e))
            return ;

        ClipboardState.openImage(e);
        PickerManager.close();
    }

    function activateCurrent(alt) {
        const e = currentEntry();
        if (!e)
            return ;

        if (e.isImage && !alt)
            openImage(e);
        else
            copyItem(e);
    }

    function commitDelete() {
        if (dyingId !== "") {
            ClipboardState.deleteEntry(dyingId);
            dyingId = "";
        }
    }

    function requestDelete(e) {
        if (dyingId !== "")
            commitDelete();

        dyingId = e.id;
        deleteTimer.restart();
    }

    // Pin the selected entry (it moves to the top and survives "Clear all") or unpin it
    function pinCurrent() {
        const e = currentEntry();
        if (e)
            ClipboardState.togglePin(e);

    }

    // A freshly pinned entry moved to the top: keep the selection on it
    function selectPinned() {
        const id = "pin:" + ClipboardState.lastPinned;
        const ti = allTexts.findIndex((e) => {
            return e.id === id;
        });
        const ii = allImages.findIndex((e) => {
            return e.id === id;
        });
        if (ti >= 0) {
            zone = "text";
            textIndex = ti;
            scrollTextTo(ti);
        } else if (ii >= 0) {
            zone = "images";
            imageIndex = ii;
            scrollStripTo(ii);
        }
    }

    function deleteCurrent() {
        const e = currentEntry();
        if (e)
            requestDelete(e);

    }

    function playIntro() {
        outroAnim.stop();
        intro = true;
        introTimer.restart();
        introAnim.restart();
        resetSelection();
    }

    // Closing: reverse of the intro (panel glides down, shrinks, fades out).
    // Called by PickerWindow, the window stays visible briefly for it.
    function playOutro() {
        introAnim.stop();
        outroAnim.restart();
    }

    Connections {
        function onLastPinnedChanged() {
            Qt.callLater(root.selectPinned);
        }

        target: ClipboardState
    }

    Component.onCompleted: playIntro()
    onVisibleChanged: {
        if (visible)
            playIntro();

    }
    onAllTextsChanged: clampSelection()
    onAllImagesChanged: clampSelection()
    onEntriesChanged: {
        if (intro)
            Qt.callLater(resetSelection);

    }

    // ───────────────────────── Timers & animations ─────────────────────────
    Timer {
        id: introTimer

        interval: 700
        running: true
        onTriggered: {
            root.intro = false;
            ClipboardState.returnToId = "";
        }
    }

    Timer {
        id: closeTimer

        // Feedback duration only: after copying, the picker stays open.
        interval: 900
        onTriggered: root.flashId = ""
    }

    Timer {
        id: deleteTimer

        interval: 230
        onTriggered: root.commitDelete()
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

            // ───────────── Header: search + filter ─────────────
            ClipboardHeader {
                id: headerPart

                picker: root
            }

            // ───────────── Image strip ─────────────
            ClipboardImageStrip {
                id: imgSectionPart

                picker: root
            }

            // ───────────── Text list ─────────────
            ClipboardTextList {
                id: textSectionPart

                picker: root
            }

            // ───────────── Empty state ─────────────
            Item {
                id: emptyState

                width: parent.width
                height: root.isEmpty ? 150 : 0
                opacity: root.isEmpty ? 1 : 0
                visible: height > 0.5
                clip: true

                Column {
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "◌"
                        font.pixelSize: 36
                        color: WalColors.withAlpha(WalColors.color7, 0.2)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: PickerManager.searchText === "" ? "Clipboard is empty" : "Nothing found"
                        font.family: root.mono
                        font.pixelSize: 12
                        color: WalColors.withAlpha(WalColors.color7, 0.38)
                    }

                }

                Behavior on height {
                    Smooth {
                    }

                }

                Behavior on opacity {
                    Smooth {
                        duration: 220
                    }

                }

            }

            // ───────────── Footer ─────────────
            ClipboardFooter {
                id: footerPart

                picker: root
            }

        }

    }
}
