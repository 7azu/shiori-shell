import "../../common"
import "../../common/Format.js" as Fmt
import "../../services"
import ".."
import QtQuick
import Quickshell

// Part of the video editor (VideoEditor.qml in this folder): sidebar of the editor (header, tools, save/export actions).
// State and logic stay in the core, reached via editor.
EditorSidePanel {
    id: side

    required property var editor

    shownK: editor.editK
    enabled: editor.editing
    backColor: editor.cardRef.color
    header.kind: "Video"
    header.glyph: ""
    header.fileName: editor.st.fileName
    header.index: editor.st.currentIndex
    header.count: editor.st.gallery.length
    header.mediaW: editor.st.videoW
    header.mediaH: editor.st.videoH
    header.duration: editor.st.duration
    headerActions: [
        // Folder browser: other folders, subfolders, images and videos mixed (key B)
        GlassButton {
            size: Theme.px(30)
            glyph: "\uf07c"
            visible: true
            onClicked: editor.openBrowser()
        },
        // Close like Esc: with unsaved changes the first click asks
        GlassButton {
            size: Theme.px(30)
            glyph: ""
            active: editor.confirmDiscard
            onClicked: editor.escapePressed()
        }
    ]
    tools: [
        // Trimming happens at the bottom on the timeline; here the values and setting at the playback position
        IosGroup {
            width: parent.width
            title: "Trim"

            IosRow {
                divider: false
                glyph: ""
                title: "Start"
                subtitle: "Click to set at playhead · I"
                trailing: editor.formatTime(editor.st.trimStart)
                onClicked: editor.st.setTrimStart(editor.positionSec)
            }

            IosRow {
                glyph: ""
                title: "End"
                subtitle: "Click to set at playhead · O"
                trailing: editor.formatTime(editor.st.trimEnd)
                onClicked: editor.st.setTrimEnd(editor.positionSec)
            }

        },
        IosGroup {
            width: parent.width
            title: "Speed"
            plain: true

            IosSegmented {
                width: parent.width
                items: [{
                    "text": "0.5×"
                }, {
                    "text": "1×"
                }, {
                    "text": "1.5×"
                }, {
                    "text": "2×"
                }]
                currentIndex: [0.5, 1, 1.5, 2].indexOf(editor.st.speed)
                onActivated: (i) => {
                    editor.st.speed = [0.5, 1, 1.5, 2][i];
                }
            }

        },
        IosGroup {
            width: parent.width
            title: "Audio"

            IosRow {
                divider: false
                glyph: ""
                title: "Remove Audio"
                subtitle: editor.st.hasAudio ? "" : "This video has no sound"
                dimmed: !editor.st.hasAudio
                onClicked: editor.st.removeAudio = !editor.st.removeAudio

                IosSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: editor.st.removeAudio
                    onToggled: {
                        if (editor.st.hasAudio)
                            editor.st.removeAudio = !editor.st.removeAudio;

                    }
                }

            }

        },
        IosGroup {
            width: parent.width
            title: "Rotate"

            RotatePair {
                width: parent.width
                onRotateLeft: editor.st.rotation = (editor.st.rotation + 270) % 360
                onRotateRight: editor.st.rotation = (editor.st.rotation + 90) % 360
            }

        },
        IosGroup {
            width: parent.width
            title: "Adjust"
            inset: Theme.px(12)
            // Like "Revert" in iOS Photos: everything back to the original
            actionText: "Revert"
            actionTone: Theme.bad
            actionEnabled: editor.st.dirty
            onActionClicked: editor.st.resetEdits()

            AdjustSlider {
                width: parent.width
                label: "Brightness"
                prop: "brightness"
            }

            AdjustSlider {
                width: parent.width
                label: "Contrast"
                prop: "contrast"
            }

            AdjustSlider {
                width: parent.width
                label: "Saturation"
                prop: "saturation"
            }

        }
    ]
    footer: [
        Text {
            width: parent.width
            visible: text !== ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: {
                if (editor.st.error !== "" && editor.st.duration > 0)
                    return editor.st.error;

                if (editor.confirmDiscard)
                    return "Close again to discard all changes";

                if (editor.confirmOverwrite)
                    return "Replaces the original file. This can't be undone.";

                return "";
            }
            color: editor.st.error !== "" && editor.st.duration > 0 ? Theme.bad : Theme.warn
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeSmall
        },
        // During the export: progress fills the row, below it cancel
        IosGroup {
            width: parent.width
            visible: editor.st.exporting

            IosRow {
                divider: false
                glyph: ""
                title: "Exporting"
                trailing: Math.round(editor.st.progress * 100) + " %"
                progress: editor.st.progress
            }

            IosRow {
                centered: true
                title: "Cancel Export"
                tone: Theme.bad
                onClicked: editor.st.cancelExport()
            }

        },
        IosButton {
            id: saveButton

            width: parent.width
            visible: !editor.st.exporting && !editor.compressOpen
            glyph: ""
            text: "Save Copy"
            dimmed: !editor.st.dirty
            onClicked: editor.saveCopy()

            // Saved: star at the button (during the export the button is hidden and comes back afterwards
            // with the confirmation)
            Connections {
                target: editor.st

                function onSaved(overwrite) {
                    saveButton.confirm(overwrite ? "Original replaced" : "Saved");
                }
            }
        },
        // On the "Compress" page this is the main action
        IosButton {
            width: parent.width
            // This file is already in the queue: the button takes it out again or cancels
            readonly property bool queued: editor.st.queuePos >= 0

            visible: !editor.st.exporting && editor.compressOpen
            kind: queued ? "tinted" : "filled"
            tone: queued ? Theme.bad : Theme.accent
            glyph: queued ? "\uf00d" : (CompressQueue.busy ? "\uf067" : "\uf066")
            text: {
                if (editor.st.queuePos === 0)
                    return "Cancel Compression";

                if (queued)
                    return "Remove from Queue";

                if (CompressQueue.busy)
                    return "Add to Queue";

                return editor.st.compressReplace ? "Compress & Replace" : "Compress";
            }
            onClicked: {
                if (queued)
                    CompressQueue.remove(editor.st.path);
                else
                    editor.st.queueCompress();
            }
        },
        IosGroup {
            width: parent.width
            visible: !editor.st.exporting

            EditorActionSlot {
                onRequested: editor.sendToAction()
            }

            // Opens the page with the levels (click again = back)
            IosRow {
                readonly property string appIcon: Quickshell.iconPath("fr.handbrake.ghb", true)

                visible: CompressQueue.available
                divider: Addons.editorAction !== null && Addons.editorAction.available
                iconSource: appIcon
                glyph: appIcon === "" ? "" : ""
                title: "Compress with HandBrake"
                subtitle: {
                    if (editor.st.queuePos === 0)
                        return "Compressing " + Math.round(CompressQueue.progress * 100) + " %";

                    if (editor.st.queuePos > 0)
                        return "Waiting in queue";

                    if (CompressQueue.busy)
                        return CompressQueue.jobs.length + " in queue · " + Math.round(CompressQueue.progress * 100) + " %";

                    if (editor.st.compressNote !== "")
                        return editor.st.compressNote;

                    return editor.st.fileSize > 0 ? "Now " + Fmt.bytes(editor.st.fileSize) : "Make the file smaller";
                }
                // Fills up while the queue works (also for other videos)
                progress: CompressQueue.busy ? CompressQueue.progress : -1
                trailingGlyph: editor.compressOpen ? "" : ""
                chevron: !editor.compressOpen
                onClicked: editor.compressOpen = !editor.compressOpen
            }

            // Counterpart of "Copy to Clipboard" in the image tool: the current frame as a file (key S)
            IosRow {
                divider: (Addons.editorAction !== null && Addons.editorAction.available) || CompressQueue.available
                glyph: ""
                title: "Save Frame"
                trailing: "S"
                onClicked: editor.captureFrame()
            }

            IosRow {
                glyph: ""
                title: editor.confirmOverwrite ? "Click Again to Overwrite" : "Overwrite Original"
                tone: Theme.bad
                dimmed: !editor.st.canOverwrite
                onClicked: editor.requestOverwrite()
            }

            IosRow {
                glyph: ""
                title: editor.confirmDelete ? "Click Again to Move to Trash" : "Delete"
                tone: Theme.bad
                onClicked: editor.requestDelete()
            }

        }
    ]
    pushK: editor.compressK

    // ---------- "Compress" page (HandBrake) ----------
    // Lies exactly above the tool list and slides in from the right; header and end
    // stay, the main button at the bottom becomes "Compress" meanwhile
    VideoCompressPage {
        editor: side.editor
    }

}
