import "../../services"
import QtQuick

// Part of the folder browser (MediaBrowser.qml in this folder): footer (item count, hint/notice, "Choose this folder" button, selected/cut chips).
// State and logic stay in the core, reached via browser.
Item {
    id: footer

    required property var browser

    x: Theme.px(28)
    y: parent.height - height - Theme.px(18)
    width: parent.width - 2 * x
    height: Theme.px(20)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (browser.searchActive) {
                const r = browser.entries.length;
                return (r === 1 ? "1 result" : r + " results") + (browser.st.searchBusy ? "  \u00b7  Searching\u2026" : "");
            }
            const f = browser.st.folders.length;
            const n = browser.st.files.length;
            const parts = [];
            if (f > 0)
                parts.push(f + (f === 1 ? " folder" : " folders"));

            parts.push(n + (n === 1 ? " item" : " items"));
            return parts.join(" · ");
        }
        color: Theme.textFaint
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeSmall
        font.features: Theme.tabular
    }

    Text {
        anchors.centerIn: parent
        visible: browser.hint !== "" || browser.notice !== ""
        text: browser.hint !== "" ? browser.hint : browser.notice
        color: browser.hint !== "" ? Theme.warn : Theme.textDim
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeSmall
        font.weight: Font.Medium
    }

    // Folder chooser: take the folder that is shown
    Rectangle {
        visible: browser.chooseFolder && !browser.st.locked
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: chooseRow.implicitWidth + Theme.px(28)
        height: Theme.px(30)
        radius: height / 2
        color: chooseMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
        scale: chooseMouse.pressed ? 0.97 : 1

        Row {
            id: chooseRow

            anchors.centerIn: parent
            spacing: Theme.px(10)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Choose this folder"
                color: Theme.onAccent
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
                font.weight: Font.DemiBold
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Ctrl + Enter"
                color: Theme.onAccent
                opacity: 0.6
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall
            }

        }

        MouseArea {
            id: chooseMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: browser.folderChosen(browser.st.dir)
        }

    }

    // Status on the right: how much is marked and what is ready to paste
    Row {
        visible: !browser.chooseFolder
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(8)

        Repeater {
            model: {
                const out = [];
                if (browser.markCount > 0)
                    out.push({
                    "glyph": "\uf00c",
                    "text": browser.markCount + " selected",
                    "accent": true
                });

                if (browser.st.cutPaths.length > 0)
                    out.push({
                    "glyph": "\uf0c4",
                    "text": browser.st.cutPaths.length + " cut",
                    "accent": false
                });

                return out;
            }

            delegate: Rectangle {
                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                width: chipRow.implicitWidth + Theme.px(16)
                height: Theme.px(22)
                radius: height / 2
                color: modelData.accent ? Theme.tint(Theme.accent, 0.18) : Theme.groupFill

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: Theme.px(6)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.parent.modelData.glyph
                        color: parent.parent.modelData.accent ? Theme.accent : Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.sizeSmall
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.parent.modelData.text
                        color: parent.parent.modelData.accent ? Theme.accent : Theme.textDim
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall
                        font.weight: Font.Medium
                        font.features: Theme.tabular
                    }

                }

            }

        }

    }

}
