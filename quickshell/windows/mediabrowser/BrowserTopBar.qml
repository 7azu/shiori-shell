import "../../common"
import "../../services"
import QtQuick

// Part of the folder browser (MediaBrowser.qml in this folder): header
// (back, folder name with icon, clickable path bar, search capsule, filter, sort/lock/close buttons).
// State and logic stay in the core, reached via browser.
Item {
    id: topBar

    required property var browser

    x: Theme.px(28)
    y: Theme.px(24)
    width: parent.width - 2 * x
    height: Theme.px(56)

    GlassButton {
        id: backButton

        anchors.verticalCenter: parent.verticalCenter
        glyph: ""
        dimmed: browser.st.parentDir === ""
        onClicked: browser.up()
    }

    Column {
        x: backButton.width + Theme.px(14)
        anchors.verticalCenter: parent.verticalCenter
        width: tools.x - x - Theme.px(16)
        spacing: Theme.px(3)

        // Folder icon as in yazi before the name (locked vault: lock)
        Row {
            width: parent.width
            spacing: Theme.px(10)

            Text {
                id: titleIcon

                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: browser.st.locked ? "" : browser.st.dirIcon
                color: Theme.accent
                font.family: Theme.font
                font.pixelSize: Theme.sizeTitleLarge
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (titleIcon.visible ? titleIcon.width + parent.spacing : 0)
                elide: Text.ElideRight
                text: {
                    const d = browser.st.dir;
                    if (d === "/")
                        return "/";

                    if (d === browser.st.home)
                        return "Home";

                    return d.substring(d.lastIndexOf("/") + 1);
                }
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeTitleLarge
                font.weight: Font.DemiBold
            }

        }

        // Path bar: every piece jumps straight back there
        Row {
            spacing: Theme.px(4)

            Repeater {
                model: {
                    const pretty = browser.st.pretty(browser.st.dir);
                    const parts = pretty.split("/").filter((p) => {
                        return p !== "";
                    });
                    const out = [];
                    let acc = pretty.indexOf("~") === 0 ? browser.st.home : "";
                    for (let n = 0; n < parts.length; n++) {
                        if (n > 0 || parts[0] !== "~")
                            acc += "/" + parts[n];

                        out.push({
                            "name": parts[n],
                            "path": acc || "/"
                        });
                    }
                    return out.slice(0, -1);
                }

                delegate: Row {
                    required property var modelData
                    required property int index

                    spacing: Theme.px(4)

                    Text {
                        visible: parent.index > 0
                        text: "›"
                        color: Theme.textFaint
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall
                    }

                    Text {
                        text: parent.modelData.name
                        color: crumbMouse.containsMouse ? Theme.text : Theme.textDim
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall
                        font.weight: Font.Medium

                        MouseArea {
                            id: crumbMouse

                            anchors.fill: parent
                            anchors.margins: -3
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                browser.selectAfterLoad = "";
                                browser.navigate(parent.parent.modelData.path, -1);
                            }
                        }

                    }

                }

            }

        }

    }

    Row {
        id: tools

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(10)

        // Search: glass button, expanded a capsule with the search text (typing goes through handleKey)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: browser.searching ? Theme.px(220) : Theme.px(34)
            height: Theme.px(34)
            radius: height / 2
            color: browser.searching ? Theme.groupFill : (searchMouse.containsMouse ? Theme.glassHover : Theme.glass)
            clip: true

            Text {
                id: searchGlyph

                x: (Theme.px(34) - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                text: ""
                color: browser.searching ? Theme.textDim : Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.sizeBody
            }

            Text {
                x: Theme.px(34)
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - Theme.px(12)
                visible: browser.searching
                elide: Text.ElideLeft
                text: browser.query !== "" ? browser.query : "Search all folders"
                color: browser.query !== "" ? Theme.text : Theme.textFaint
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody

                // Blinking line like in a text field
                Rectangle {
                    x: browser.query !== "" ? Math.min(parent.contentWidth, parent.width) + 1 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1.5
                    height: parent.font.pixelSize + 4
                    color: Theme.accent

                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: browser.searching

                        NumberAnimation {
                            to: 0
                            duration: 500
                        }

                        NumberAnimation {
                            to: 1
                            duration: 500
                        }

                    }

                }

            }

            MouseArea {
                id: searchMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: browser.searching = !browser.searching
            }

            Behavior on width {
                NumberAnimation {
                    duration: Appearance.anim.durations.normal
                    easing.type: Easing.OutCubic
                }

            }

        }

        IosSegmented {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.px(250)
            items: [{
                "text": "All"
            }, {
                "glyph": "",
                "text": "Images"
            }, {
                "glyph": "",
                "text": "Videos"
            }]
            currentIndex: browser.filter
            onActivated: (i) => {
                browser.filter = i;
            }
        }

        // In a vault: rename all files of this folder by date (first a preview, then confirm)
        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: browser.canSort
            glyph: "\uf160"
            active: browser.sortOpen
            onClicked: browser.sortOpen ? browser.closeSort() : browser.openSort()
        }

        // In an unlocked vault: lock right away (otherwise it locks itself when you leave)
        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: browser.st.vaultMount !== ""
            glyph: "\uf023"
            active: true
            onClicked: browser.lockVault()
        }

        GlassButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: ""
            onClicked: browser.dismissed()
        }

    }

}
