pragma ComponentBehavior: Bound

import "../../services"
import QtQuick

// Part of the wallpaper picker (WallpaperPicker.qml in this folder): filter bar below the search (wallhaven only),
// with the same choices as the search on wallhaven.cc: color, sorting, time range of the toplist.
// State and logic stay in the core and in WallhavenState, reached via picker.
Item {
    id: filterBar

    required property var picker
    // "" | "color" | "sorting" | "range": only one dropdown is open at a time
    property string openMenu: ""
    readonly property bool live: picker.browsing

    // Offset per group: 0 = still invisible, 1 = there. 1.6 = 1 + 2 * 0.3: the last group (2) must reach 1 too
    function stagger(i) {
        return Math.max(0, Math.min(1, picker.browseT * 1.6 - i * 0.3));
    }

    function toggle(name) {
        openMenu = openMenu === name ? "" : name;
    }

    function pick(name, value) {
        openMenu = "";
        WallhavenState.setFilter(name, value);
    }

    anchors.fill: parent
    // Above the grids: the cards of the dropdowns hang over the tiles
    z: 5
    visible: picker.tabActive && picker.browseT > 0.01
    enabled: picker.browsing
    opacity: picker.tabIn
    onLiveChanged: openMenu = ""

    // A click next to an open card only closes it
    MouseArea {
        anchors.fill: parent
        enabled: filterBar.openMenu !== ""
        acceptedButtons: Qt.AllButtons
        onPressed: filterBar.openMenu = ""
    }

    // Spacing sits inside the groups (not Row.spacing): groups that come and go take their gap along,
    // so the bar never jumps by one gap at the end of the animation
    Row {
        // The search bar is no sibling here (it belongs to the core), so no anchor to it
        // Whole pixels: on half pixels the glyphs get blurry
        y: Math.round(filterBar.picker.searchBar.y + filterBar.picker.searchBar.height + 12)
        anchors.horizontalCenter: parent.horizontalCenter

        FilterDropdown {
            id: colorMenu

            glyph: "󰏘"
            label: "Color"
            dotShown: WallhavenState.color !== ""
            dotColor: dotShown ? "#" + WallhavenState.color : "transparent"
            changed: WallhavenState.color !== ""
            open: filterBar.openMenu === "color"
            onToggled: filterBar.toggle("color")
            opacity: filterBar.stagger(0)

            // The fixed palette of wallhaven; the hollow dot in front = any color
            Grid {
                columns: 6

                Repeater {
                    model: [""].concat(WallhavenState.colors)

                    delegate: Item {
                        id: swatch

                        required property string modelData
                        readonly property bool on: WallhavenState.color === modelData
                        readonly property bool none: modelData === ""

                        width: 30
                        height: 30

                        // Ring = chosen; with a gap, so it also shows around white and black
                        Rectangle {
                            anchors.centerIn: parent
                            width: 26
                            height: 26
                            radius: 13
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accent
                            opacity: swatch.on ? 1 : 0
                            scale: swatch.on ? 1 : 0.7

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.expressiveDefaultEffects
                                    easing.type: Easing.OutBack
                                }

                            }

                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: swatch.none ? 10 : 18
                            height: width
                            radius: width / 2
                            color: swatch.none ? "transparent" : "#" + swatch.modelData
                            border.width: 1
                            border.color: WalColors.withAlpha(WalColors.color7, swatch.none ? 0.6 : 0.22)
                            scale: swatchMouse.containsMouse && !swatch.on ? 1.2 : 1

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        MouseArea {
                            id: swatchMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            // A second click on the chosen color takes it back
                            onClicked: filterBar.pick("color", swatch.on ? "" : swatch.modelData)
                        }

                    }

                }

            }

            transform: Translate {
                y: (1 - filterBar.stagger(0)) * -10
            }

        }

        Item {
            width: 10
            height: 30
        }

        FilterDropdown {
            glyph: "󰒺"
            label: WallhavenState.labelOf(WallhavenState.sortings, WallhavenState.sorting)
            options: WallhavenState.sortings
            current: WallhavenState.sorting
            changed: WallhavenState.sorting !== "toplist"
            open: filterBar.openMenu === "sorting"
            onToggled: filterBar.toggle("sorting")
            onPicked: (key) => {
                return filterBar.pick("sorting", key);
            }
            opacity: filterBar.stagger(1)

            transform: Translate {
                y: (1 - filterBar.stagger(1)) * -10
            }

        }

        // Time range: only the toplist has one (as on wallhaven.cc), so it grows out next to it
        Item {
            id: rangeSlot

            property real grow: WallhavenState.sorting === "toplist" ? 1 : 0
            readonly property real shown: grow * filterBar.stagger(2)

            width: (rangeMenu.width + 10) * grow
            height: 30
            visible: shown > 0.01
            opacity: shown
            // Only while growing or shrinking; the card of the open dropdown must not be cut off
            clip: grow < 0.999
            z: rangeMenu.z
            onVisibleChanged: {
                if (!visible && filterBar.openMenu === "range")
                    filterBar.openMenu = "";

            }

            FilterDropdown {
                id: rangeMenu

                x: 10
                glyph: "󰥔"
                label: WallhavenState.labelOf(WallhavenState.topRanges, WallhavenState.topRange)
                options: WallhavenState.topRanges
                current: WallhavenState.topRange
                changed: WallhavenState.topRange !== "1M"
                open: filterBar.openMenu === "range"
                enabled: rangeSlot.grow > 0.5
                onToggled: filterBar.toggle("range")
                onPicked: (key) => {
                    return filterBar.pick("topRange", key);
                }
            }

            Behavior on grow {
                NumberAnimation {
                    duration: Appearance.anim.durations.normal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.curves.outQuint
                }

            }

            transform: Translate {
                y: (1 - filterBar.stagger(2)) * -10
            }

        }

    }

}
