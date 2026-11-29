import "../../common"
import "../../services"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Screenshot editor (SUPER + SHIFT + S), logic in ScreenshotEditorState. Crop, paint, rotate,
// brightness/contrast/saturation. "stage" is saved with grabToImage at the original resolution:
// Preview and export are the same scene, so the file looks exactly like the view.
// Opened from yazi: on the left a column with the other images of the folder, arrows next to the image
// and the arrow keys or h/l switch.
PanelWindow {
    id: win

    // ==== Bridges: ids that live in the parts (screenshoteditor/*.qml) under their old names, and the core
    // ids the parts need (keyScope, card) under new names ====
    readonly property var viewport: viewportPart
    readonly property var zoomer: viewportPart.panZoom
    readonly property var slide: viewportPart.mediaSlide
    readonly property var stage: viewportPart.exportStage
    readonly property var holder: viewportPart.imageHolder
    readonly property var browser: browserPart
    readonly property var strip: folderNavPart.mediaStrip
    readonly property var prevArrow: folderNavPart.prevArrowButton
    readonly property var side: sidePart
    readonly property var keyScopeItem: keyScope
    readonly property var cardItem: card

    readonly property var st: ScreenshotEditorState
    property string tool: "draw" // "draw" | "crop"
    property color penColor: "#e5484d"
    property real penSize: 5 // in pixels of the view, so the pen feels the same regardless of the zoom
    // Crop in progress, in coordinates of the rotated image
    property var draft: ({ "x": 0, "y": 0, "w": 0, "h": 0 })
    // The first Esc only warns, so edits are not lost by accident
    property bool confirmDiscard: false
    // Overwriting cannot be undone: the first click only asks
    property bool confirmOverwrite: false
    property bool confirmDelete: false
    property bool exporting: false
    // Visible section: while cropping the whole rotated image, otherwise the crop
    readonly property bool cropping: tool === "crop" && st.isOpen
    readonly property var frame: cropping ? ({ "x": 0, "y": 0, "w": st.rotatedW, "h": st.rotatedH }) : st.rotatedCrop()
    // Several images in the folder: column on the left, arrows left and right of the image
    readonly property bool browsing: st.folderMode && st.gallery.length > 1
    readonly property int arrowGutter: 44
    // Big view: the card grows, the tools glide out. Stays deliberately smaller than the screen
    property bool enlarged: false
    // Runs along softly, so card, column and image morph together
    property real enlargeK: enlarged ? 1 : 0
    property bool snapView: false
    // Open image moved to the trash in the browser (see closeBrowser)
    property bool currentGone: false
    // Small images should grow along too: normally the limit stops them at double size
    readonly property real fit: frame.w > 0 ? Math.min(viewport.width / frame.w, viewport.height / frame.h, 2 + 2 * enlargeK) : 1

    function setTool(t) {
        if (t === tool)
            return ;

        if (tool === "crop")
            commitCrop();

        if (t === "crop")
            draft = st.rotatedCrop();

        tool = t;
    }

    function commitCrop() {
        const c = st.rotatedCrop();
        if (draft.x === c.x && draft.y === c.y && draft.w === c.w && draft.h === c.h)
            return ;

        st.pushUndo();
        st.setRotatedCrop(draft);
    }

    function rotate(deg) {
        zoomer.reset();
        if (cropping)
            commitCrop();

        st.rotateBy(deg);
        if (cropping)
            draft = st.rotatedCrop();

    }

    function undo() {
        st.undo();
        if (cropping)
            draft = st.rotatedCrop();

    }

    function redo() {
        st.redo();
        if (cropping)
            draft = st.rotatedCrop();

    }

    function escapePressed() {
        if (cropping) {
            // Discard the crop, the image stays open
            tool = "draw";
        } else if (enlarged) {
            // Big view = viewer: Esc closes directly. With unsaved changes first back
            // to the editor, the confirmation to discard is there
            if (st.anyUnsaved)
                enlarged = false;
            else
                st.close();
        } else if (!st.anyUnsaved || confirmDiscard) {
            st.close();
        } else {
            confirmDiscard = true;
            discardTimer.restart();
        }
    }

    function stepImage(delta) {
        const i = st.currentIndex + delta;
        if (i >= 0 && i < st.gallery.length)
            showImage(st.gallery[i]);

    }

    function showImage(path) {
        if (path === st.imagePath)
            return ;

        // A running crop belongs to the old image, so apply it before switching
        if (cropping)
            setTool("draw");

        confirmDiscard = false;
        // The snapshot for the slide does not know the zoom transform -> reset it first
        zoomer.reset();
        slide.begin(st.gallery.indexOf(path) > st.currentIndex ? 1 : -1, () => {
            st.goTo(path);
        });
    }

    function requestDelete() {
        if (!st.folderMode)
            return ;

        if (confirmDelete) {
            confirmDelete = false;
            tool = "draw";
            // The next image moves up, only for the last one the previous one comes
            slide.begin(st.currentIndex < st.gallery.length - 1 ? 1 : -1, () => {
                st.deleteCurrent();
            });
        } else {
            confirmDelete = true;
            deleteTimer.restart();
        }
    }

    // dd (vim): the fast double tap is already the confirmation, and it only lands in the trash
    function pressDeleteKey() {
        if (!ddTimer.running) {
            ddTimer.restart();
            return ;
        }
        ddTimer.stop();
        if (!confirmDelete)
            requestDelete();

        requestDelete();
    }

    function requestOverwrite() {
        if (cropping)
            setTool("draw");

        if (!st.canOverwrite)
            return ;

        if (confirmOverwrite) {
            confirmOverwrite = false;
            exportAs("overwrite");
        } else {
            confirmOverwrite = true;
            overwriteTimer.restart();
        }
    }

    function exportAs(action) {
        if (exporting || !st.isOpen || st.shownPath !== st.imagePath)
            return;

        if (cropping)
            setTool("draw");

        const source = st.shownPath;
        exporting = st.prepareExport((path) => {
            if (!st.isOpen || source !== st.shownPath || source !== st.imagePath) {
                exporting = false;
                return;
            }
            if (!path) {
                exportFailed("Could not create the temporary export folder.");
                return;
            }
            const started = stage.grabToImage((result) => {
                exporting = false;
                if (!st.isOpen || source !== st.shownPath || source !== st.imagePath)
                    return;

                if (result.saveToFile(path))
                    st.finish(action, path);
                else
                    exportFailed("Could not write the temporary image.");
            }, Qt.size(frame.w, frame.h));
            if (!started)
                exportFailed("Could not render the image.");
        });
    }

    function exportFailed(message) {
        exporting = false;
        NotificationState.send("Screenshot", "Could not export image", message, {});
    }

    // Optional editor action from a private add-on (services/Addons). Unedited folder images go as the
    // original; otherwise the current view is rendered (a screenshot only lives in a RAM folder and is gone
    // after closing). Own name with a timestamp: external apps may cache imported files by name
    function sendToAction() {
        const action = Addons.editorAction;
        if (!action || !action.available)
            return ;

        if (action.busy) {
            action.cancel();
            return ;
        }
        if (cropping)
            setTool("draw");

        const job = {
            "kind": "image",
            "start": -1,
            "end": -1,
            "rotation": 0,
            "width": frame.w,
            "height": frame.h
        };
        if (st.folderMode && !st.dirty) {
            job.path = st.shownPath;
            action.send(job);
            return ;
        }
        const stamp = Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss");
        let path;
        if (st.folderMode) {
            const p = st.shownPath;
            const dot = p.lastIndexOf(".");
            path = (dot > p.lastIndexOf("/") ? p.substring(0, dot) : p) + "_edit_" + stamp + ".png";
        } else {
            path = Settings.folder("screenshots") + "/Screenshot_" + stamp + "_edit.png";
        }
        stage.grabToImage((result) => {
            if (result.saveToFile(path)) {
                job.path = path;
                action.send(job);
            } else {
                NotificationState.send("Screenshot", "Could not export image", "Could not write " + path, {});
            }
        }, Qt.size(frame.w, frame.h));
    }

    // ---------- Folder browser (only for images from a folder; a screenshot has none) ----------
    // levelUp: Ctrl+H in the editor -> one level above the open file's folder
    function openBrowser(levelUp) {
        if (browser.open || !st.folderMode)
            return ;

        if (cropping)
            setTool("draw");

        browser.show(levelUp === true);
    }

    function closeBrowser() {
        // The open image was moved to the trash in the browser: without a new choice there is nothing left to show
        if (currentGone) {
            currentGone = false;
            browser.open = false;
            st.close();
            return ;
        }
        browser.open = false;
        keyScope.forceActiveFocus();
    }

    // Image: open here (also from another folder). Video: hand over to the video editor
    function openFromBrowser(path, kind) {
        currentGone = false;
        if (kind === "image") {
            closeBrowser();
            if (path === st.shownPath)
                return ;

            const dir = path.substring(0, path.lastIndexOf("/")) || "/";
            if (dir === st.folderDir && st.gallery.indexOf(path) >= 0)
                showImage(path);
            else
                st.openInFolder(path);
            return ;
        }
        if (st.anyUnsaved && pendingSwitch !== path) {
            pendingSwitch = path;
            browser.hint = "Unsaved changes will be lost. Open again to continue.";
            switchTimer.restart();
            return ;
        }
        pendingSwitch = "";
        browser.hint = "";
        // Open the video editor first, then close this one: so there is no gap in between
        VideoEditorState.open(path);
        st.close();
    }

    // Opened from yazi while the editor is already open (maybe on another workspace): move it here
    // and show the image. A screenshot has no folder -> then the old behavior stays (shell.qml)
    function adopt(path) {
        anchor.pin();
        browser.open = false;
        if (path !== st.shownPath)
            st.openInFolder(path);

        keyScope.forceActiveFocus();
    }

    function clampDraft(r) {
        const minSize = 8;
        const w = Math.max(minSize, Math.min(r.w, st.rotatedW));
        const h = Math.max(minSize, Math.min(r.h, st.rotatedH));
        return {
            "x": Math.round(Math.max(0, Math.min(r.x, st.rotatedW - w))),
            "y": Math.round(Math.max(0, Math.min(r.y, st.rotatedH - h))),
            "w": Math.round(w),
            "h": Math.round(h)
        };
    }

    // Stays on the monitor + workspace where it was opened (common/WindowAnchor): other workspaces are free,
    // and the keyboard only belongs to it while its monitor is focused - otherwise windows on the
    // other screen would not be usable (e.g. browser extensions)
    screen: anchor.screen
    // Leave it mapped on foreign workspaces (transparent, click-through): see common/WorkspaceSlide
    // Card surface ("-card", no Hyprland animation); dimming + blur in the backdrop below, so on
    // closing the card evaporates while the backdrop fades (common/ModalBackdrop, common/Evaporate)
    visible: ev.held
    mask: anchor.here ? null : passThrough
    color: "transparent"
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    WlrLayershell.namespace: "quickshell:screenshot-editor-card"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: st.isOpen && !ev.closing && anchor.here && anchor.focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1

    Connections {
        function onIsOpenChanged() {
            if (!win.st.isOpen) {
                slide.cancel();
                return ;
            }

            win.tool = "draw";
            // Images from a folder open as a viewer (big view, F = editor). A fresh
            // screenshot on the other hand right in the editor: you mostly want to paint on or crop it right away
            win.snapView = true;
            win.enlarged = win.st.folderMode;
            Qt.callLater(() => {
                win.snapView = false;
            });
            win.confirmDiscard = false;
            keyScope.forceActiveFocus();
            if (Addons.editorAction)
                Addons.editorAction.refresh();

            // The image is already loaded when opening: open the card right away
            intro.reset();
            intro.play();
        }

        function onShownPathChanged() {
            win.confirmOverwrite = false;
            win.confirmDelete = false;
        }

        function onTrashFailed() {
            slide.cancel();
        }

        target: win.st
    }

    // File operations in the browser: if the open image was moved, the editor follows it; if it is in the
    // trash, it closes with the browser. Read the strip again
    Connections {
        function onOperationDone(trashed, moved) {
            if (!win.st.isOpen || !win.st.folderMode)
                return ;

            const to = moved[win.st.shownPath];
            if (to !== undefined)
                win.st.openInFolder(to);
            else if (trashed.indexOf(win.st.shownPath) >= 0)
                win.currentGone = true;
            win.st.refreshGallery();
        }

        target: MediaBrowserState
    }

    // The editor action opened the file in its app ("fresh"): the editor would cover it -> close.
    // The edits are in the sent image. Other modes (only added to a library): stay open
    Connections {
        function onFinished(mode, path) {
            if (mode === "fresh" && win.st.isOpen)
                win.st.close();

        }

        target: Addons.editorAction
        ignoreUnknownSignals: true
    }

    // Loads the fresh capture already before opening, the state needs the dimensions
    Image {
        id: loader

        visible: false
        source: win.st.imagePath !== "" ? win.st.fileUrl(win.st.imagePath) : ""
        // Does not block when browsing; the visible image then gets the result from the cache
        asynchronous: true
        autoTransform: true
        onStatusChanged: {
            if (status === Image.Ready) {
                win.st.imageLoaded(implicitWidth, implicitHeight);
                slide.reveal();
            } else if (status === Image.Error)
                win.st.imageFailed();

        }
    }

    OpenMotion {
        id: intro
    }

    Evaporate {
        id: ev

        window: win
        open: win.st.isOpen
    }

    // Stays mapped on foreign workspaces like the editor itself (transparent there), glides along
    ModalBackdrop {
        screen: anchor.screen
        name: "quickshell:screenshot-editor"
        shown: win.st.isOpen
        clickable: false
        shift: wsSlide.shift
        veilOpacity: wsSlide.hidden ? 0 : 1
    }

    WindowAnchor {
        id: anchor

        open: win.st.isOpen
    }

    // Glides in/out with Hyprland's slide on a workspace change
    WorkspaceSlide {
        id: wsSlide

        windowAnchor: anchor
        active: win.st.isOpen
        distance: win.width
    }

    Region {
        id: passThrough
    }

    // Switching to the other editor with unsaved changes: a second opening within 4 s confirms
    property string pendingSwitch: ""

    Timer {
        id: switchTimer

        interval: 4000
        onTriggered: {
            win.pendingSwitch = "";
            browser.hint = "";
        }
    }

    Timer {
        id: ddTimer

        interval: 400
    }

    Timer {
        id: deleteTimer

        interval: 4000
        onTriggered: win.confirmDelete = false
    }

    Timer {
        id: overwriteTimer

        interval: 4000
        onTriggered: win.confirmOverwrite = false
    }

    Timer {
        id: discardTimer

        interval: 2500
        onTriggered: win.confirmDiscard = false
    }

    // When opening the view jumps into the big view without animation (snapView), otherwise the
    // card and sidebar would visibly open first
    Behavior on enlargeK {
        enabled: !win.snapView

        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

    }

    Item {
        id: keyScope

        // For tools/ui-shot (finds the content for screenshots by name)
        objectName: "editorRoot"
        anchors.fill: parent
        opacity: wsSlide.hidden ? 0 : 1
        transform: Translate {
            x: wsSlide.shift
        }
        focus: true
        Keys.onPressed: (event) => {
            // Folder browser open: it gets all keys (Esc closes it)
            if (browser.open) {
                browser.handleKey(event);
                event.accepted = true;
                return ;
            }
            const ctrl = event.modifiers & Qt.ControlModifier;
            const shift = event.modifiers & Qt.ShiftModifier;
            // Holding down must not delete anything; any other key cancels dd (d, l, d would otherwise hit the next image)
            if (event.key === Qt.Key_D && event.modifiers === Qt.NoModifier) {
                if (!event.isAutoRepeat)
                    win.pressDeleteKey();

                event.accepted = true;
                return ;
            }
            ddTimer.stop();
            // Ctrl+H: folder browser one level above the image's folder (like Ctrl+H in the browser)
            if (ctrl && event.key === Qt.Key_H && win.st.folderMode)
                win.openBrowser(true);
            else if (event.key === Qt.Key_Escape)
                win.escapePressed();
            else if (ctrl && event.key === Qt.Key_Z && shift)
                win.redo();
            else if (ctrl && event.key === Qt.Key_Z)
                win.undo();
            else if (event.key === Qt.Key_Delete && win.st.folderMode)
                win.requestDelete();
            else if (ctrl && shift && event.key === Qt.Key_S && win.st.folderMode)
                win.requestOverwrite();
            else if (ctrl && event.key === Qt.Key_S)
                win.exportAs("save");
            else if (ctrl && event.key === Qt.Key_C)
                win.exportAs("copy");
            else if (ctrl && event.key === Qt.Key_E)
                win.sendToAction();
            else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_H) && win.browsing)
                win.stepImage(-1);
            else if ((event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_L) && win.browsing)
                win.stepImage(1);
            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && win.cropping)
                win.setTool("draw");
            else if (event.key === Qt.Key_C)
                win.setTool(win.cropping ? "draw" : "crop");
            else if (event.key === Qt.Key_F && event.modifiers === Qt.NoModifier)
                win.enlarged = !win.enlarged;
            else if (event.key === Qt.Key_B && event.modifiers === Qt.NoModifier && win.st.folderMode)
                win.openBrowser();
            else if (event.key === Qt.Key_R)
                win.rotate(shift ? -90 : 90);
            else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal)
                zoomer.zoomCenter(1.5);
            else if (event.key === Qt.Key_Minus)
                zoomer.zoomCenter(1 / 1.5);
            else if (event.key === Qt.Key_0)
                zoomer.zoomOut();
            else
                return ;
            event.accepted = true;
        }

        // Copy of the card for the closing: the state empties the image/video right after isOpen goes
        // false, so the card itself would evaporate empty. This copy follows the card while open
        // (live, almost invisible so it keeps being drawn) and freezes in the same moment the closing
        // starts (live is bound to it), so the last real frame evaporates (common/Evaporate).
        ShaderEffectSource {
            id: cardShot

            anchors.fill: card
            sourceItem: card
            live: !ev.closing
            hideSource: false
            smooth: true
            scale: ev.scale
            opacity: ev.closing ? ev.opacity : 0.001
            layer.enabled: ev.closing
            layer.effect: MultiEffect {
                autoPaddingEnabled: true
                blurEnabled: true
                blur: ev.blur
                blurMax: 64
                blurMultiplier: 0.6
            }
        }

        Rectangle {
            id: card

            readonly property real normalW: Math.min(parent.width - 80, 1500)
            readonly property real normalH: Math.min(parent.height - 80, 960)
            readonly property real bigW: Math.max(normalW, parent.width * 0.94)
            readonly property real bigH: Math.max(normalH, parent.height * 0.94)

            anchors.centerIn: parent
            // Opening animation (common/OpenMotion)
            scale: intro.cardScale
            // While closing the frozen copy (cardShot) evaporates in its place
            opacity: ev.closing ? 0 : intro.cardOpacity
            enabled: !ev.closing
            transform: Translate {
                y: intro.rise
            }
            width: normalW + (bigW - normalW) * win.enlargeK
            height: normalH + (bigH - normalH) * win.enlargeK
            radius: Theme.radiusXL
            // The tools glide out of the card to the right
            clip: true
            color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.04))
            border.width: 1
            border.color: Theme.stroke

            // Clicks on the card should not trigger the pen or lose the focus
            MouseArea {
                anchors.fill: parent
                onPressed: keyScope.forceActiveFocus()
            }

            // ---------- Image ----------
            ImageViewport {
                id: viewportPart

                editor: win
            }

            // ---------- Folder browser (B / folder button) ----------
            ImageBrowser {
                id: browserPart

                editor: win
            }

            // ---------- Other images in the folder ----------
            ImageFolderNav {
                id: folderNavPart

                editor: win
            }

            // ---------- Sidebar (iOS style, built the same as in the video editor) ----------
            // Header (file, undo, close), tools in grouped cards (scroll if there is not
            // enough room), fixed at the bottom: main action "Save" and the side actions as a list.
            ImageSidePanel {
                id: sidePart

                editor: win
            }

            ImageViewOverlay {
                id: overlayPart

                editor: win
            }

        }

    }

}
