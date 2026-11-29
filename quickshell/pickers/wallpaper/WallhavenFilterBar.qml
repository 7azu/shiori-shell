import "../../common"
import "../../services"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Part of the wallpaper picker (WallpaperPicker.qml in this folder): filter bar below the search (wallhaven only: categories, sorting, resolution, reset).
// State and logic stay in the core, reached via picker.
Row {
    id: filterBar

    required property var picker

    // Offset per group: 0 = still invisible, 1 = there
    function stagger(i) {
        return Math.max(0, Math.min(1, picker.browseT * 1.8 - i * 0.3));
    }

    visible: picker.tabActive && picker.browseT > 0.01
    enabled: picker.browsing
    anchors.top: picker.searchBar.bottom
    anchors.topMargin: 12
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 10
    opacity: picker.tabIn

    SegmentGroup {
        glyph: "󰋩"
        multi: true
        options: [{
            "key": "catGeneral",
            "label": "General"
        }, {
            "key": "catAnime",
            "label": "Anime"
        }, {
            "key": "catPeople",
            "label": "People"
        }]
        active: ["catGeneral", "catAnime", "catPeople"].filter((k) => {
            return WallhavenState[k];
        })
        onPicked: (key) => {
            return WallhavenState.setFilter(key, !WallhavenState[key]);
        }
        opacity: filterBar.stagger(0)
        transform: Translate {
            y: (1 - filterBar.stagger(0)) * -10
        }
    }

    SegmentGroup {
        glyph: "󰒺"
        options: [{
            "key": "toplist",
            "label": "Top"
        }, {
            "key": "hot",
            "label": "Hot"
        }, {
            "key": "date_added",
            "label": "New"
        }, {
            "key": "random",
            "label": "Random"
        }]
        active: [WallhavenState.sorting]
        onPicked: (key) => {
            return WallhavenState.setFilter("sorting", key);
        }
        opacity: filterBar.stagger(1)
        transform: Translate {
            y: (1 - filterBar.stagger(1)) * -10
        }
    }

    SegmentGroup {
        glyph: "󰍹"
        options: [{
            "key": "1920x1080",
            "label": "1080p"
        }, {
            "key": "2560x1440",
            "label": "1440p"
        }, {
            "key": "3840x2160",
            "label": "4K"
        }]
        active: [WallhavenState.minResolution]
        onPicked: (key) => {
            return WallhavenState.setFilter("minResolution", key);
        }
        opacity: filterBar.stagger(2)
        transform: Translate {
            y: (1 - filterBar.stagger(2)) * -10
        }
    }

    // Reset: only grows out when something differs from the default
    Rectangle {
        id: resetFilters

        // grow animates expanding/collapsing, stagger(3) the fly-in with the bar
        property real grow: WallhavenState.filtersChanged ? 1 : 0
        readonly property real shown: grow * filterBar.stagger(3)

        width: 30 * shown
        height: 30
        radius: height / 2
        visible: shown > 0.01
        opacity: shown
        color: resetMouse.containsMouse ? WalColors.withAlpha(WalColors.color4, 0.2) : WalColors.withAlpha(WalColors.color7, 0.08)
        border.width: 1
        border.color: resetMouse.containsMouse ? WalColors.withAlpha(WalColors.color4, 0.6) : WalColors.withAlpha(WalColors.color2, 0.22)

        Text {
            anchors.centerIn: parent
            text: "󰑓"
            font.family: Theme.font
            font.pixelSize: 14
            color: resetMouse.containsMouse ? WalColors.color4 : WalColors.withAlpha(WalColors.color7, 0.6)
            rotation: resetMouse.containsMouse ? -90 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }

            }

        }

        MouseArea {
            id: resetMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WallhavenState.resetFilters()
        }

        Behavior on grow {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }

        }

    }

}
