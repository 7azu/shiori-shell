import "../../services"
import QtQuick
import Quickshell.Widgets

// Part of the folder browser (MediaBrowser.qml in this folder): one grid tile
// (delegate of the grid in BrowserPane.qml): preview or folder mosaic, badges, mark circle, "Open" label,
// selection ring, name + detail line, hover/click.
// State and logic stay in the core, reached via browser.
Item {
    id: cell

    required property var browser

    required property string path
    required property int index
    // Last valid state: if the entry disappears (deleted), the tile keeps showing it while shrinking away
    property var lastData: ({
        "path": path,
        "name": "",
        "type": "file",
        "covers": []
    })
    readonly property var modelData: browser.entryMap[path] ?? lastData

    onModelDataChanged: {
        if (browser.entryMap[path] !== undefined)
            lastData = modelData;

    }

    readonly property bool selected: GridView.isCurrentItem
    readonly property bool isFolder: modelData.type === "folder"
    readonly property bool isOpen: modelData.path === browser.currentPath
    readonly property bool marked: browser.marks[modelData.path] === true
    readonly property bool isCut: browser.st.cutPaths.indexOf(modelData.path) >= 0
    readonly property bool isVault: isFolder && modelData.vault !== undefined
    readonly property bool isLockedVault: isVault && modelData.vault.locked

    width: browser.grid.cellWidth
    height: browser.grid.cellHeight

    Item {
        id: tile

        x: Theme.px(8)
        y: Theme.px(8)
        width: parent.width - Theme.px(16)
        height: width * 0.64
        // Hover/selection like the cards of the pickers: ring + slight enlargement
        scale: cell.selected ? 1.04 : 1
        // Cut: faint until it is pasted elsewhere (like in yazi)
        opacity: cell.isCut ? 0.4 : 1

        ClippingRectangle {
            anchors.fill: parent
            radius: Theme.radiusS + 2
            color: Theme.groupFill

            // File: preview
            Image {
                anchors.fill: parent
                visible: !cell.isFolder
                source: cell.isFolder ? "" : browser.st.previewFor(cell.modelData.path)
                sourceSize.width: 420
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                autoTransform: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.anim.durations.normal
                    }

                }

            }

            // Video without a preview (in a vault there deliberately is none, otherwise it is still loading): film symbol
            Text {
                anchors.centerIn: parent
                visible: !cell.isFolder && cell.modelData.kind === "video" && browser.st.previewFor(cell.modelData.path) === ""
                text: "\uf03d"
                color: Theme.textFaint
                font.family: Theme.font
                font.pixelSize: tile.height * 0.26
            }

            // Folder: mosaic of up to 4 files (1 = big, 2-3 = side by side, 4 = 2x2)
            Grid {
                anchors.fill: parent
                visible: cell.isFolder && cell.modelData.covers && cell.modelData.covers.length > 0
                columns: visible && cell.modelData.covers.length >= 2 ? 2 : 1
                spacing: 2

                Repeater {
                    model: cell.isFolder ? (cell.modelData.covers.length >= 4 ? cell.modelData.covers.slice(0, 4) : cell.modelData.covers.slice(0, 2)) : []

                    delegate: Image {
                        required property string modelData

                        readonly property int n: cell.modelData.covers.length >= 4 ? 4 : Math.min(2, cell.modelData.covers.length)

                        width: n === 1 ? tile.width : (tile.width - 2) / 2
                        height: n === 4 ? (tile.height - 2) / 2 : tile.height
                        source: browser.st.previewFor(modelData)
                        sourceSize.width: 240
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        autoTransform: true
                    }

                }

            }

            // Empty folder (or only subfolders): big folder symbol
            Text {
                anchors.centerIn: parent
                visible: cell.isFolder && (!cell.modelData.covers || cell.modelData.covers.length === 0)
                text: cell.isLockedVault ? "\uf023" : (cell.modelData.icon || "")
                color: Theme.tint(Theme.accent, 0.55)
                font.family: Theme.font
                font.pixelSize: tile.height * 0.38
            }

            // Light gradient at the bottom, so badges stay readable on bright images
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * 0.4
                visible: cell.isFolder ? cell.modelData.covers.length > 0 : cell.modelData.kind === "video"
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "transparent"
                    }

                    GradientStop {
                        position: 1
                        color: Qt.rgba(0, 0, 0, 0.35)
                    }

                }

            }

        }

        // Badge at the bottom left: folder with count, video with play
        Rectangle {
            x: Theme.px(8)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.px(8)
            visible: cell.isFolder || cell.modelData.kind === "video"
            width: badgeRow.implicitWidth + Theme.px(14)
            height: Theme.px(22)
            radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.45)

            Row {
                id: badgeRow

                anchors.centerIn: parent
                spacing: Theme.px(5)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: cell.isFolder ? (cell.isLockedVault ? "\uf023" : (cell.modelData.icon || "")) : "\uf04b"
                    color: "white"
                    font.family: Theme.font
                    font.pixelSize: Theme.sizeSmall
                }

                // Folder without its own files (only subfolders): only the symbol, no "0"
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cell.isFolder && cell.modelData.count > 0
                    text: cell.isFolder ? cell.modelData.count : ""
                    color: "white"
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                    font.weight: Font.DemiBold
                    font.features: Theme.tabular
                }

            }

        }

        // Marked: light tint over the whole tile
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusS + 2
            visible: cell.marked
            color: Theme.tint(Theme.accent, 0.2)
            border.width: 2
            border.color: Theme.tint(Theme.accent, 0.7)
        }

        // Selection circle as in the iOS selection mode: appears on all tiles as soon as something
        // is marked; a click on it marks too
        Rectangle {
            x: Theme.px(8)
            y: Theme.px(8)
            width: Theme.px(22)
            height: width
            radius: width / 2
            visible: browser.markCount > 0
            color: cell.marked ? Theme.accent : Qt.rgba(0, 0, 0, 0.3)
            border.width: cell.marked ? 0 : 2
            border.color: Qt.rgba(1, 1, 1, 0.85)

            Text {
                anchors.centerIn: parent
                visible: cell.marked
                text: "\uf00c"
                color: Theme.onAccent
                font.family: Theme.font
                font.pixelSize: Theme.sizeSmall
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: browser.toggleMark(cell.index, false)
            }

        }

        // Open in the editor right now
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.px(8)
            visible: cell.isOpen
            width: openLabel.implicitWidth + Theme.px(14)
            height: Theme.px(22)
            radius: height / 2
            color: Theme.accent

            Text {
                id: openLabel

                anchors.centerIn: parent
                text: "Open"
                color: Theme.onAccent
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall
                font.weight: Font.DemiBold
            }

        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -Theme.px(3)
            radius: Theme.radiusS + 2 + Theme.px(3)
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
            opacity: cell.selected ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.anim.durations.fast
                }

            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Appearance.anim.durations.fast
                easing.type: Easing.OutCubic
            }

        }

    }

    Column {
        x: tile.x
        y: tile.y + tile.height + Theme.px(9)
        width: tile.width
        spacing: Theme.px(1)

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            text: cell.modelData.name
            color: cell.selected ? Theme.text : Theme.textDim
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeBody
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            text: {
                const m = cell.modelData;
                // Search hit: where it lies (relative to the folder being searched)
                if (m.rel !== undefined)
                    return m.rel === "" ? "In this folder" : m.rel;

                if (!cell.isFolder)
                    return m.name.substring(m.name.lastIndexOf(".") + 1).toUpperCase();

                if (cell.isLockedVault)
                    return "Locked";

                const parts = [];
                if (m.folders > 0)
                    parts.push(m.folders + (m.folders === 1 ? " folder" : " folders"));

                if (m.count > 0 || m.folders === 0)
                    parts.push(m.count + (m.count === 1 ? " item" : " items"));

                return parts.join(" · ");
            }
            color: Theme.textFaint
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeSmall
        }

    }

    // Hover is the selection, but only on a real mouse move (convention of the pickers):
    // otherwise the selection jumps when the grid scrolls under the resting mouse
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: (mouse) => {
            const p = mapToItem(browser, mouse.x, mouse.y);
            if (!browser.hoverArmed) {
                browser.hoverArmed = true;
                browser.lastMouse = p;
                return ;
            }
            if (Math.hypot(p.x - browser.lastMouse.x, p.y - browser.lastMouse.y) < 3)
                return ;

            browser.lastMouse = p;
            browser.grid.currentIndex = cell.index;
        }
        onClicked: browser.activate(cell.index)
    }

}
