import "../../common"
import "../../services"
import ".."
import QtQuick

// Part of the screenshot editor (ScreenshotEditor.qml in this folder):
// the iOS-style sidebar (header, tools, save/actions).
// State and logic stay in the core, reached via editor.
EditorSidePanel {
    id: side

    required property var editor

    shownK: 1 - editor.enlargeK
    enabled: !editor.enlarged
    backColor: editor.cardItem.color
    header.kind: editor.st.folderMode ? "Image" : "Screenshot"
    header.glyph: editor.st.folderMode ? "" : ""
    header.fileName: editor.st.folderMode ? editor.st.shownPath.substring(editor.st.shownPath.lastIndexOf("/") + 1) : ""
    header.index: editor.st.currentIndex
    header.count: editor.st.gallery.length
    header.mediaW: editor.st.imageW
    header.mediaH: editor.st.imageH
    headerActions: [
        GlassButton {
            size: Theme.px(30)
            glyph: ""
            dimmed: !editor.st.canUndo
            onClicked: editor.undo()
        },
        GlassButton {
            size: Theme.px(30)
            glyph: ""
            dimmed: !editor.st.canRedo
            onClicked: editor.redo()
        },
        // Folder browser: other folders, subfolders, images and videos mixed (key B)
        GlassButton {
            size: Theme.px(30)
            glyph: "\uf07c"
            visible: editor.st.folderMode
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
        IosGroup {
            width: parent.width
            title: "Tool"
            plain: true

            IosSegmented {
                width: parent.width
                items: [{
                    "glyph": "",
                    "text": "Draw"
                }, {
                    "glyph": "",
                    "text": "Crop"
                }]
                currentIndex: editor.tool === "crop" ? 1 : 0
                onActivated: (i) => {
                    return editor.setTool(i === 1 ? "crop" : "draw");
                }
            }

        },
        IosGroup {
            width: parent.width
            title: "Pen"
            inset: Theme.px(12)
            visible: editor.tool === "draw"

            Row {
                spacing: Theme.px(10)

                Repeater {
                    // Paint colors are content, not UI: deliberately fixed and not from pywal
                    model: ["#e5484d", "#f5a524", "#46a758", "#3e8ed0", "#a56de2", "#ffffff", "#111111"]

                    delegate: Item {
                        required property string modelData
                        readonly property bool selected: Qt.colorEqual(editor.penColor, modelData)

                        width: Theme.px(26)
                        height: width

                        // Selection as a ring with a gap, like the color picker on iOS
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.text
                            opacity: parent.selected ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.selected ? parent.width - 8 : parent.width - 2
                            height: width
                            radius: width / 2
                            color: parent.modelData
                            border.width: 1
                            border.color: Theme.separator

                            Behavior on width {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: editor.penColor = parent.modelData
                        }

                    }

                }

            }

            ValueSlider {
                width: parent.width
                label: "Size"
                from: 2
                to: 30
                value: editor.penSize
                valueText: Math.round(editor.penSize) + " px"
                onMoved: (v) => {
                    editor.penSize = v;
                }
            }

        },
        IosGroup {
            width: parent.width
            title: "Crop"
            visible: editor.cropping
            footer: "Drag the frame or its corners. Enter applies, Esc cancels."

            IosRow {
                divider: false
                glyph: ""
                title: "Size"
                trailing: Math.round(editor.draft.w) + " × " + Math.round(editor.draft.h) + " px"
            }

        },
        IosGroup {
            width: parent.width
            title: "Rotate"

            RotatePair {
                width: parent.width
                onRotateLeft: editor.rotate(-90)
                onRotateRight: editor.rotate(90)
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
            onActionClicked: {
                editor.st.resetAll();
                if (editor.cropping)
                    editor.draft = editor.st.rotatedCrop();

            }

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
                if (editor.confirmDiscard)
                    return "Close again to discard all changes";

                if (editor.confirmOverwrite)
                    return "Replaces the original file. This can't be undone.";

                return "";
            }
            color: Theme.warn
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeSmall
        },
        // File from the folder: copy next to it. Screenshot: to ~/Pictures/Screenshots
        IosButton {
            id: saveButton

            width: parent.width
            glyph: ""
            text: editor.st.folderMode ? "Save Copy" : "Save"
            onClicked: editor.exportAs("save")

            // Saved (folder mode; a fresh screenshot closes the editor, there the notification
            // confirms): star at the button
            Connections {
                target: editor.st

                function onSaved(overwrite) {
                    saveButton.confirm(overwrite ? "Original replaced" : "Saved");
                }
            }
        },
        IosGroup {
            width: parent.width

            EditorActionSlot {
                onRequested: editor.sendToAction()
            }

            IosRow {
                divider: Addons.editorAction !== null && Addons.editorAction.available
                glyph: ""
                title: "Copy to Clipboard"
                onClicked: editor.exportAs("copy")
            }

            IosRow {
                visible: editor.st.folderMode
                glyph: ""
                title: editor.confirmOverwrite ? "Click Again to Overwrite" : "Overwrite Original"
                tone: Theme.bad
                dimmed: !editor.st.canOverwrite
                onClicked: editor.requestOverwrite()
            }

            IosRow {
                visible: editor.st.folderMode
                glyph: ""
                title: editor.confirmDelete ? "Click Again to Move to Trash" : "Delete"
                tone: Theme.bad
                onClicked: editor.requestDelete()
            }

        }
    ]
}
