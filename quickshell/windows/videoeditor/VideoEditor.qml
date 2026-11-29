import "../../common"
import "../../services"
import ".."
import QtMultimedia
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Video player and editor (from yazi), logic in VideoEditorState. Like the image tool: opens with the
// editor (settings on the right, the timeline with handles for trimming at the bottom), on the left the other
// videos of the folder. The big view (F) lets the editor glide out = a plain player.
// Everything works live in the preview, computing only happens on save.
PanelWindow {
    id: win

    // ==== Bridges: ids that live in the parts (videoeditor/Video*.qml), under their old names for core and parts ====
    readonly property var viewport: viewportPart
    readonly property var zoomer: viewportPart.zoomerItem
    readonly property var slide: viewportPart.slideItem
    readonly property var frameBox: viewportPart.frameBoxItem
    readonly property var videoView: viewportPart.videoViewItem
    readonly property var controls: controlsPart
    readonly property var timeline: timelinePart
    readonly property var side: sidePart
    // Core ids the parts need (editor.<id>Ref: a property with the id's own name would shadow the id)
    readonly property var playerRef: player
    readonly property var keyScopeRef: keyScope
    readonly property var cardRef: card
    readonly property var stripRef: strip
    readonly property var cancelConfirmTimerRef: cancelConfirmTimer

    readonly property var st: VideoEditorState
    property bool confirmDiscard: false
    // Overwriting cannot be undone: the first click only asks
    property bool confirmOverwrite: false
    property bool confirmDelete: false
    // Big view as in the image tool: the card grows, but stays smaller than the screen,
    // and the editor glides out. Normal view = always with the editor
    property bool enlarged: false
    readonly property bool editing: !enlarged
    // Runs along softly: image, columns and timeline morph between player and editor
    property real editK: editing ? 1 : 0
    property real enlargeK: enlarged ? 1 : 0
    property bool snapView: false
    readonly property bool browsing: st.gallery.length > 1
    readonly property int arrowGutter: 44
    property bool muted: false
    // The slider works with perceived volume; starts at 50 % on every opening of the window
    property real volume: 0.5
    readonly property bool audioUsable: st.hasAudio && !st.removeAudio
    readonly property real shownVolume: muted ? 0 : volume
    readonly property int rotatedW: st.rotation % 180 === 0 ? st.videoW : st.videoH
    readonly property int rotatedH: st.rotation % 180 === 0 ? st.videoH : st.videoW
    readonly property real fit: rotatedW > 0 ? Math.min(viewport.width / rotatedW, viewport.height / rotatedH) : 1
    readonly property real positionSec: player.position / 1000
    // "Compress" page (HandBrake) in the sidebar, slides over the tools as on iOS
    property bool compressOpen: false
    // Queue entry that flies out on the next click (confirmation as when deleting)
    property int confirmCancelId: -1
    property real compressK: compressOpen ? 1 : 0

    Behavior on compressK {
        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

    }

    function formatTime(sec) {
        const s = Math.max(0, sec);
        const h = Math.floor(s / 3600);
        const m = Math.floor(s / 60) % 60;
        const rest = s % 60;
        const body = String(m).padStart(h > 0 ? 2 : 1, "0") + ":" + rest.toFixed(1).padStart(4, "0");
        return h > 0 ? h + ":" + body : body;
    }

    // While dragging many positions come per second; the player should only seek to the last one
    function seekTo(sec) {
        pendingSeek = Math.max(0, Math.min(sec, st.duration));
        seekTimer.start();
    }

    property real pendingSeek: -1
    // After renaming the open file: position (ms) where it continues after reopening
    property real resumeAt: -1
    property real frameStepPos: 0
    // From the metadata; some containers have no value -> 30 fps as an assumption
    readonly property real fps: {
        const r = player.metaData.value(MediaMetaData.VideoFrameRate);
        return r > 0 ? r : 30;
    }
    // When deleting, the old video keeps playing until the swap: only then the frames count
    property bool awaitingFrame: false
    property bool frameSeen: false

    function setVolume(v) {
        volume = Math.max(0, Math.min(1, v));
        muted = false;
    }

    function togglePlay() {
        if (player.playbackState === MediaPlayer.PlayingState)
            player.pause();
        else
            player.play();
    }

    function startPlayback() {
        player.stop();
        player.source = "";
        player.source = st.fileUrl;
        player.play();
    }

    function stepVideo(delta) {
        const i = st.currentIndex + delta;
        if (i >= 0 && i < st.gallery.length)
            showVideo(st.gallery[i]);

    }

    function showVideo(file) {
        if (st.exporting || file === st.path)
            return ;

        confirmDiscard = false;
        // The snapshot for the slide does not know the zoom transform -> reset it first
        zoomer.reset();
        slide.begin(st.gallery.indexOf(file) > st.currentIndex ? 1 : -1, () => {
            st.goTo(file);
        });
    }

    // The new video only slides in when its first frame and its dimensions are there: before, the
    // surface would be empty or the image would still have the size of the previous video
    function revealWhenReady() {
        if (!frameSeen || st.duration <= 0)
            return ;

        awaitingFrame = false;
        frameSeen = false;
        slide.reveal();
    }

    // During the export the editor stays: progress and "Cancel" run there
    function toggleEnlarged() {
        if (!st.exporting)
            enlarged = !enlarged;

    }

    function escapePressed() {
        if (st.exporting)
            return ;

        // Open page: Esc first leads back to the tools (like "Back")
        if (compressOpen && editing) {
            compressOpen = false;
            return ;
        }
        // Big view = player: Esc closes directly. With unsaved changes first back to the
        // editor, the confirmation to discard is there
        if (enlarged && st.anyUnsaved)
            enlarged = false;
        else
            requestClose();
    }

    // Optional editor action from a private add-on (services/Addons): trim and rotation go along,
    // the file itself stays the original (colors, speed and audio removal are done in the other app)
    function sendToAction() {
        const action = Addons.editorAction;
        if (st.exporting || !action || !action.available)
            return ;

        if (action.busy) {
            action.cancel();
            return ;
        }
        player.pause();
        const trimmed = st.trimStart > 0.01 || (st.trimEnd > 0 && st.trimEnd < st.duration - 0.01);
        action.send({
            "path": st.path,
            "kind": "video",
            "start": trimmed ? st.trimStart : -1,
            "end": trimmed ? st.trimEnd : -1,
            "rotation": st.rotation,
            "width": st.videoW,
            "height": st.videoH
        });
    }

    // ---------- Folder browser ----------
    // The video pauses underneath and continues after closing, if it was playing
    property bool resumeAfterBrowser: false
    // Open video moved to the trash in the browser (see closeBrowser)
    property bool currentGone: false

    // levelUp: Ctrl+H in the editor -> one level above the open file's folder
    function openBrowser(levelUp) {
        if (browser.open || st.exporting)
            return ;

        resumeAfterBrowser = player.playbackState === MediaPlayer.PlayingState;
        player.pause();
        browser.show(levelUp === true);
    }

    function closeBrowser(resume) {
        // The open video was moved to the trash in the browser: without a new choice there is nothing left to show
        if (currentGone) {
            currentGone = false;
            browser.open = false;
            player.stop();
            player.source = "";
            st.close();
            return ;
        }
        browser.open = false;
        keyScope.forceActiveFocus();
        if (resume && resumeAfterBrowser)
            player.play();

    }

    // Video: open here (also from another folder). Image: hand over to the image editor
    function openFromBrowser(file, kind) {
        currentGone = false;
        if (kind === "video") {
            closeBrowser(file === st.path);
            if (file !== st.path)
                st.openInFolder(file);

            return ;
        }
        if (st.anyUnsaved && pendingSwitch !== file) {
            pendingSwitch = file;
            browser.hint = "Unsaved changes will be lost. Open again to continue.";
            switchTimer.restart();
            return ;
        }
        pendingSwitch = "";
        browser.hint = "";
        // Open the image editor first, then close this one: so there is no gap in between
        ScreenshotEditorState.openFolderFile(file);
        player.stop();
        player.source = "";
        st.close();
    }

    // Opened from yazi while the editor is already open (maybe on another workspace): move it here
    // and show the video
    function adopt(file) {
        anchor.pin();
        if (browser.open)
            browser.open = false;

        if (file !== st.path)
            st.openInFolder(file);

        keyScope.forceActiveFocus();
    }

    function requestClose() {
        if (st.exporting)
            return ;

        if (!st.anyUnsaved || confirmDiscard) {
            player.stop();
            player.source = "";
            st.close();
        } else {
            confirmDiscard = true;
            discardTimer.restart();
        }
    }

    function requestDelete() {
        if (st.exporting)
            return ;

        if (confirmDelete) {
            confirmDelete = false;
            // The next video moves up, only for the last one the previous one comes
            slide.begin(st.currentIndex < st.gallery.length - 1 ? 1 : -1, () => {
                st.deleteCurrent();
            });
        } else {
            confirmDelete = true;
            deleteTimer.restart();
        }
    }

    // Relative seeking (a/d): with the key held down keep computing from the still pending target,
    // player.position lags behind and would otherwise swallow jumps
    function seekBy(sec) {
        seekTo((seekTimer.running ? pendingSeek : positionSec) + sec);
    }

    // One frame forward/back (. and ,), pauses meanwhile. Snaps to the frame grid. Fast
    // tapping computes from the last frame sought to: player.position only follows with a delay
    // and would otherwise swallow steps.
    function stepFrame(dir) {
        if (st.duration <= 0 || slide.active)
            return ;

        player.pause();
        const base = frameStepTimer.running ? frameStepPos : (seekTimer.running ? pendingSeek : positionSec);
        const frame = Math.round(base * fps) + dir;
        frameStepPos = Math.max(0, Math.min(st.duration, frame / fps));
        frameStepTimer.restart();
        seekTo(frameStepPos);
    }

    // Grabs the shown image instead of fetching it again with ffmpeg: player.position is up to one
    // frame off (measured). The frame has the video's dimensions, so full resolution including rotation and colors
    function captureFrame() {
        if (st.duration <= 0 || slide.active)
            return ;

        const file = st.newFrameFile();
        const started = frameBox.grabToImage((result) => {
            if (result.saveToFile(file))
                win.st.storeFrame(file);
            else
                win.st.frameFailed();
        }, Qt.size(rotatedW, rotatedH));
        if (!started)
            st.frameFailed();

    }

    function requestOverwrite() {
        if (!st.canOverwrite)
            return ;

        if (confirmOverwrite) {
            confirmOverwrite = false;
            player.pause();
            st.exportAs("overwrite");
        } else {
            confirmOverwrite = true;
            overwriteTimer.restart();
        }
    }

    function saveCopy() {
        if (!st.dirty || st.exporting)
            return ;

        player.pause();
        st.exportAs("copy");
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
    WlrLayershell.namespace: "quickshell:video-editor-card"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: st.isOpen && !ev.closing && anchor.here && anchor.focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1

    Connections {
        function onPathChanged() {
            win.confirmDelete = false;
            zoomer.reset();
        }

        function onIsOpenChanged() {
            // Every opening starts fitted, even if the new video has the same size
            zoomer.reset();
            // Even if the state closes itself (last video deleted): the sound must be off
            if (!win.st.isOpen) {
                slide.cancel();
                player.stop();
                player.source = "";
                return ;
            }

            win.confirmDiscard = false;
            win.confirmOverwrite = false;
            win.compressOpen = false;
            win.muted = false;
            win.volume = 0.5;
            // Videos open as a player (big view), F expands the editor
            win.snapView = true;
            win.enlarged = true;
            Qt.callLater(() => {
                win.snapView = false;
            });
            keyScope.forceActiveFocus();
            if (Addons.editorAction)
                Addons.editorAction.refresh();

            // Only open the card with the first video frame, otherwise an empty surface zooms in
            intro.reset();
            introTimer.restart();
            win.startPlayback();
        }

        function onReloaded() {
            win.awaitingFrame = true;
            win.frameSeen = false;
            win.startPlayback();
        }

        // Folder sorted by date: the same file under a new name. The player still holds the old path,
        // under which another file lies now -> reopen and continue at the same place
        function onPathRenamed() {
            win.resumeAt = player.position;
            player.source = win.st.fileUrl;
        }

        function onDurationChanged() {
            win.revealWhenReady();
        }

        function onTrashFailed() {
            slide.cancel();
        }

        target: win.st
    }

    // File operations in the browser: if the open video was moved, the editor follows it (paused, the
    // browser still lies above it); if it is in the trash, it closes with the browser. Read the strip again
    Connections {
        function onOperationDone(trashed, moved) {
            if (!win.st.isOpen)
                return ;

            const to = moved[win.st.path];
            if (to !== undefined) {
                win.st.openInFolder(to);
                player.pause();
            } else if (trashed.indexOf(win.st.path) >= 0) {
                win.currentGone = true;
            }
            win.st.refreshGallery();
        }

        target: MediaBrowserState
    }

    // The editor action opened the file in its app ("fresh"): the editor would cover it -> close.
    // Other modes (only added to a library): stay open, you can keep browsing and send more
    Connections {
        function onFinished(mode, path) {
            if (mode !== "fresh" || !win.st.isOpen || path !== win.st.path)
                return ;

            player.stop();
            player.source = "";
            win.st.close();
        }

        target: Addons.editorAction
        ignoreUnknownSignals: true
    }

    Connections {
        function onVideoFrameChanged() {
            if (win.st.isOpen)
                intro.play();

            // While loading the next video a last frame of the previous one may still arrive
            if (!win.awaitingFrame || player.mediaStatus === MediaPlayer.LoadingMedia)
                return ;

            win.frameSeen = true;
            win.revealWhenReady();
        }

        target: videoView.videoSink
    }

    MediaPlayer {
        id: player

        videoOutput: videoView
        onErrorOccurred: (code, message) => {
            win.st.error = "Could not play this video";
            slide.cancel();
        }
        playbackRate: win.st.speed
        onPositionChanged: {
            // Only show the trimmed part in a loop
            if (win.st.isOpen && !timeline.dragging && win.st.trimEnd > 0 && player.position / 1000 >= win.st.trimEnd)
                player.position = win.st.trimStart * 1000;

        }
        onMediaStatusChanged: {
            if (win.resumeAt >= 0 && (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia)) {
                player.position = win.resumeAt;
                win.resumeAt = -1;
            }
            if (mediaStatus === MediaPlayer.EndOfMedia && win.st.isOpen) {
                player.position = win.st.trimStart * 1000;
                player.play();
            }
        }

        audioOutput: AudioOutput {
            muted: win.muted || win.st.removeAudio
            // The ear hears logarithmically: linear, the slider would only work in its lower part
            volume: Math.pow(win.volume, 3)
        }

    }

    Behavior on editK {
        enabled: !win.snapView

        NumberAnimation {
            duration: Appearance.anim.durations.normal
            easing.type: Easing.OutCubic
        }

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
        name: "quickshell:video-editor"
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

    // If the first frame does not come soon (slow container, error), the card opens anyway
    Timer {
        id: introTimer

        interval: 400
        onTriggered: intro.play()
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
        id: seekTimer

        interval: 60
        onTriggered: player.position = win.pendingSeek * 1000
    }

    // Window in which further frame steps compute from the last target (see stepFrame)
    Timer {
        id: frameStepTimer

        interval: 1000
    }

    Timer {
        id: deleteTimer

        interval: 4000
        onTriggered: win.confirmDelete = false
    }

    Timer {
        id: cancelConfirmTimer

        interval: 4000
        onTriggered: win.confirmCancelId = -1
    }

    Timer {
        id: discardTimer

        interval: 2500
        onTriggered: win.confirmDiscard = false
    }

    Timer {
        id: overwriteTimer

        interval: 4000
        onTriggered: win.confirmOverwrite = false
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
            // Arrows switch the video as in the image editor; within the video Shift (5 s) and Ctrl (1 s) jump.
            // Without other videos in the folder the plain arrows jump too
            const stepSec = ctrl ? 1 : 5;
            const seeking = ctrl || shift || !win.browsing;
            // h/l (vim) behave like the arrows in all combinations
            const left = event.key === Qt.Key_Left || event.key === Qt.Key_H;
            const right = event.key === Qt.Key_Right || event.key === Qt.Key_L;
            // Ctrl+H: folder browser one level up (like Ctrl+H in the browser); 1 s back stays Ctrl+arrow
            if (ctrl && event.key === Qt.Key_H)
                win.openBrowser(true);
            else if (event.key === Qt.Key_Escape)
                win.escapePressed();
            else if (event.key === Qt.Key_Space)
                win.togglePlay();
            else if (event.key === Qt.Key_A && event.modifiers === Qt.NoModifier)
                win.seekBy(-5);
            else if (event.key === Qt.Key_D && event.modifiers === Qt.NoModifier)
                win.seekBy(5);
            else if (event.key === Qt.Key_Period)
                win.stepFrame(1);
            else if (event.key === Qt.Key_Comma)
                win.stepFrame(-1);
            else if (left && seeking)
                win.seekTo(win.positionSec - stepSec);
            else if (right && seeking)
                win.seekTo(win.positionSec + stepSec);
            else if (left)
                win.stepVideo(-1);
            else if (right)
                win.stepVideo(1);
            else if (ctrl && event.key === Qt.Key_E)
                win.sendToAction();
            else if (event.key === Qt.Key_E)
                win.toggleEnlarged();
            else if (event.key === Qt.Key_Delete)
                win.requestDelete();
            else if (event.key === Qt.Key_Up)
                win.setVolume(win.volume + 0.05);
            else if (event.key === Qt.Key_Down)
                win.setVolume(win.volume - 0.05);
            else if (event.key === Qt.Key_M)
                win.muted = !win.muted;
            else if (event.key === Qt.Key_S && event.modifiers === Qt.NoModifier && !event.isAutoRepeat)
                win.captureFrame();
            else if (event.key === Qt.Key_F && event.modifiers === Qt.NoModifier)
                win.toggleEnlarged();
            else if (event.key === Qt.Key_B && event.modifiers === Qt.NoModifier)
                win.openBrowser();
            else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal)
                zoomer.zoomCenter(1.5);
            else if (event.key === Qt.Key_Minus)
                zoomer.zoomCenter(1 / 1.5);
            else if (event.key === Qt.Key_0)
                zoomer.zoomOut();
            else if (!win.editing)
                return ;
            else if (event.key === Qt.Key_I)
                win.st.setTrimStart(win.positionSec);
            else if (event.key === Qt.Key_O)
                win.st.setTrimEnd(win.positionSec);
            else if (event.key === Qt.Key_R)
                win.st.rotation = (win.st.rotation + (shift ? 270 : 90)) % 360;
            else if (ctrl && shift && event.key === Qt.Key_S)
                win.requestOverwrite();
            else if (ctrl && event.key === Qt.Key_S)
                win.saveCopy();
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
            color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.04))
            border.width: 1
            border.color: Theme.stroke
            // The settings glide out of the card to the right
            clip: true

            MouseArea {
                anchors.fill: parent
                onPressed: keyScope.forceActiveFocus()
            }

            // ---------- Folder browser (B / folder button) ----------
            MediaBrowser {
                id: browser

                objectName: "mediaBrowser"
                anchors.fill: parent
                currentPath: win.st.path
                onPicked: (path, kind) => {
                    return win.openFromBrowser(path, kind);
                }
                onDismissed: win.closeBrowser(true)
                // After unlocking (or leaving) a vault: keys back to the editor
                onWantsKeys: keyScope.forceActiveFocus()

                Connections {
                    function onIsOpenChanged() {
                        if (!win.st.isOpen)
                            browser.open = false;

                    }

                    target: win.st
                }

            }

            // ---------- Other videos in the folder ----------
            MediaStrip {
                id: strip

                x: 20
                y: 20
                height: parent.height - 40
                targetHeight: (win.enlarged ? card.bigH : card.normalH) - 40
                visible: win.browsing
                paths: win.st.gallery
                currentIndex: win.st.currentIndex
                currentPath: win.st.path
                sourceFor: (path) => {
                    const file = win.st.galleryThumbs[path];
                    return file ? "file://" + encodeURI(file) : "";
                }
                unsavedFor: (path) => {
                    return win.st.isUnsaved(path);
                }
                onPicked: (path) => {
                    win.showVideo(path);
                }
            }

            GlassButton {
                x: viewport.x - win.arrowGutter + (win.arrowGutter - width) / 2
                y: viewport.y + (viewport.height - height) / 2
                visible: win.browsing
                glyph: "\uf053"
                dimmed: win.st.currentIndex <= 0
                onClicked: win.stepVideo(-1)
            }

            GlassButton {
                x: viewport.x + viewport.width + (win.arrowGutter - width) / 2
                y: viewport.y + (viewport.height - height) / 2
                visible: win.browsing
                glyph: "\uf054"
                dimmed: win.st.currentIndex >= win.st.gallery.length - 1
                onClicked: win.stepVideo(1)
            }

            // ---------- Image ----------
            VideoViewport {
                id: viewportPart

                editor: win
            }

            // ---------- Playback ----------
            // Like the iOS player: transport in the middle (5 s back, play big and bright, 5 s forward), on the left the
            // volume (the slider expands on hover), on the right time and fullscreen
            VideoControls {
                id: controlsPart

                editor: win
            }

            // ---------- Timeline ----------
            VideoTimeline {
                id: timelinePart

                editor: win
            }

            // ---------- Sidebar (iOS style, built the same as in the image editor) ----------
            // Header (file, close), tools in grouped cards (scroll if there is not enough
            // room), fixed at the bottom: main action "Save Copy" and the side actions as a list.
            VideoSidePanel {
                id: sidePart

                editor: win
            }

        }

    }

}
