import "../../common"
import "../../common/Format.js" as Fmt
import "../../services"
import QtQuick

// Part of the video editor (VideoEditor.qml in this folder): the "Compress" page (HandBrake) that slides over the sidebar tools.
// State and logic stay in the core, reached via editor.
Flickable {
    id: compressFlick

    required property var editor

    x: editor.side.width * 0.3 * (1 - editor.compressK)
    y: editor.side.toolsArea.y
    width: editor.side.width
    height: editor.side.toolsArea.height
    opacity: editor.compressK
    visible: editor.compressK > 0.01
    enabled: editor.compressOpen
    contentHeight: compressPage.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height

    Column {
        id: compressPage

        width: parent.width
        spacing: Theme.px(16)

        // Navigation row as on iOS: back on the left, the title in the middle
        Item {
            width: parent.width
            height: Theme.px(28)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.px(2)
                text: "\uf053  Edit"
                color: Theme.accent
                opacity: backMouse.containsMouse ? 0.7 : 1
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
                font.weight: Font.DemiBold

                MouseArea {
                    id: backMouse

                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: editor.compressOpen = false
                }

            }

            Text {
                anchors.centerIn: parent
                text: "Compress"
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeLead
                font.weight: Font.DemiBold
            }

        }

        // Selection list with check marks instead of a segmented control: this way each level fits an explanation
        IosGroup {
            width: parent.width
            title: "Quality"
            footer: {
                if (editor.st.compressEdits)
                    return "Trim, rotation and audio removal are applied" + (editor.st.compressSkips ? ", speed and colors are not." : ".");

                return editor.st.compressSkips ? "Speed and color changes are not applied." : "";
            }

            Repeater {
                model: [{
                    "title": "Low",
                    "subtitle": "Up to 720p · smallest file"
                }, {
                    "title": "Medium",
                    "subtitle": "Up to 1080p · good balance"
                }, {
                    "title": "High",
                    "subtitle": "Full resolution · best quality"
                }]

                IosRow {
                    id: levelRow

                    required property var modelData
                    required property int index

                    divider: index > 0
                    title: modelData.title
                    subtitle: modelData.subtitle
                    // Already queued: the settings from back then apply, nothing more to choose here
                    dimmed: editor.st.queuePos >= 0
                    onClicked: editor.st.compressLevel = index

                    // Check mark in the accent color as in iOS selection lists
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: editor.st.shownLevel === levelRow.index
                        text: "\uf00c"
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.sizeBody
                    }

                }

            }

        }

        IosGroup {
            width: parent.width
            title: "Save"
            footer: editor.st.shownReplace ? "The original goes to the trash, so you can still get it back." : "Saved next to the original as " + editor.st.fileName.replace(/\.[^.]*$/, "") + "-compressed.mp4."

            IosRow {
                divider: false
                glyph: "\uf1f8"
                title: "Replace Original"
                dimmed: editor.st.queuePos >= 0
                onClicked: editor.st.compressReplace = !editor.st.compressReplace

                IosSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: editor.st.shownReplace
                    onToggled: {
                        if (editor.st.queuePos < 0)
                            editor.st.compressReplace = !editor.st.compressReplace;

                    }
                }

            }

        }

        IosGroup {
            width: parent.width
            title: "File"

            IosRow {
                divider: false
                glyph: "\uf0a0"
                title: "Current Size"
                trailing: editor.st.fileSize > 0 ? Fmt.bytes(editor.st.fileSize) : ""
            }

            // Result of the last run for this video
            IosRow {
                visible: editor.st.compressNote !== "" && editor.st.queuePos < 0
                glyph: "\uf00c"
                title: "Last Result"
                subtitle: editor.st.compressNote
            }

        }

        // All queued videos (also from other folders); keeps running when the editor closes.
        // Click = take out or cancel, for the running one only after a confirmation
        IosGroup {
            width: parent.width
            visible: CompressQueue.jobs.length > 0
            title: "Queue"
            footer: "Keeps running when you close the editor."

            Repeater {
                model: CompressQueue.jobs

                IosRow {
                    required property var modelData
                    required property int index
                    readonly property bool running: index === 0 && CompressQueue.busy
                    readonly property string levelName: ({
                        "low": "Low",
                        "medium": "Medium",
                        "high": "High"
                    })[modelData.level] + (modelData.replace ? " · replaces" : "")

                    divider: index > 0
                    glyph: running ? "\uf021" : "\uf017"
                    tone: modelData.path === editor.st.path ? Theme.accent : Theme.text
                    title: modelData.name
                    subtitle: {
                        if (editor.confirmCancelId === modelData.id)
                            return running ? "Click again to cancel" : "Click again to remove";

                        return running ? "Compressing " + Math.round(CompressQueue.progress * 100) + " % · " + levelName : "Waiting · " + levelName;
                    }
                    progress: running ? CompressQueue.progress : -1
                    trailingGlyph: "\uf00d"
                    onClicked: {
                        if (editor.confirmCancelId === modelData.id) {
                            editor.confirmCancelId = -1;
                            CompressQueue.remove(modelData.path);
                        } else {
                            editor.confirmCancelId = modelData.id;
                            editor.cancelConfirmTimerRef.restart();
                        }
                    }
                }

            }

        }

    }

}
