import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the music picker (MusicPicker.qml in this folder): sort words below the search (Top / Name / Recent).
// State and logic stay in the core, reached via picker.
Item {
    id: sortRow

    required property var picker

    readonly property var modes: [{
        "id": "top",
        "label": "Most played"
    }, {
        "id": "name",
        "label": "Name"
    }, {
        "id": "recent",
        "label": "Recent"
    }]
    readonly property Item activeItem: sortRepeater.count > 0 ? sortRepeater.itemAt(Math.max(0, MusicPickerState.sortModes.indexOf(picker.sortMode))) : null

    anchors.horizontalCenter: picker.searchBar.horizontalCenter
    anchors.top: picker.searchBar.bottom
    anchors.topMargin: Theme.px(12)
    width: sortWords.width
    height: sortWords.height + Theme.px(8)
    // Gives way to the queue (it opens in the same place) and the download view
    opacity: picker.tabIn * (1 - picker.addT) * (1 - picker.queueT)
    visible: opacity > 0.01
    enabled: !picker.addOpen && !picker.queueOpen

    Row {
        id: sortWords

        spacing: Theme.px(20)

        Repeater {
            id: sortRepeater

            model: sortRow.modes

            Text {
                id: word

                required property var modelData
                readonly property bool active: picker.sortMode === modelData.id

                text: modelData.label
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeLabel
                font.weight: active ? Font.Medium : Font.Normal
                color: active ? Theme.text : (wordMouse.containsMouse ? Theme.textDim : Theme.textFaint)

                MouseArea {
                    id: wordMouse

                    anchors.fill: parent
                    anchors.margins: -Theme.px(6)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MusicPickerState.setSort(word.modelData.id)
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.durations.fast
                    }

                }

            }

        }

    }

    Rectangle {
        width: Theme.px(4)
        height: width
        radius: width / 2
        color: Theme.accent
        y: sortWords.height + Theme.px(4)
        x: sortRow.activeItem ? sortRow.activeItem.x + (sortRow.activeItem.width - width) / 2 : 0
        visible: sortRow.activeItem !== null

        Behavior on x {
            Springy {
            }

        }

    }

}
