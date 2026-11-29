import "../../services"
import QtQuick

// Content of the notification center that the whole bar morphs into (like calendar/monitors).
// On top: profile + session, below it the day line, then the notifications.
// Profile picture: ~/.face, otherwise common/DefaultAvatar in the pywal colors (see NotificationState.avatar)
// This file is the core (state, grouping, layout); the sections are parts in this folder, each with
// `required property var host` (= this panel).
Item {
    id: panel

    // ==== Bridges: ids that live in a part, offered under their old names ====
    readonly property var emptyState: listBox.emptyStateItem

    // true as soon as the content becomes visible -> sections fade in one after another
    property bool shown: false
    property real maxListH: 460
    // For choosing the profile picture: yazi is placed centered below the center
    property string screenName: ""
    property real bottomY: 0
    property int introRun: 0
    // Clear all: cards fly out staggered, afterwards they are really deleted
    property bool clearing: false
    // Notifications grouped by app, newest group first (NotificationState.items is newest first, so the
    // first time an app turns up decides the place of its group)
    readonly property var groups: {
        const map = {};
        const keys = [];
        const all = NotificationState.items;
        for (let i = 0; i < all.length; i++) {
            const k = all[i].appName || "Notification";
            if (!map[k]) {
                map[k] = [];
                keys.push(k);
            }
            map[k].push(all[i]);
        }
        return {
            "map": map,
            "keys": keys
        };
    }
    // Groups fanned out by a click; folded again when the center closes
    property var openGroups: ({
    })

    function groupItems(key) {
        return groups.map[key] || [];
    }

    // Height each group is heading for (key -> px), reported by NotificationGroup. The list sizes itself
    // by their sum instead of by the ListView's contentHeight: that one moves along with every animated
    // group, and an animation chasing an animated value first stands still and then lags behind.
    property var groupHeights: ({
    })

    function reportGroupHeight(key, h) {
        if (groupHeights[key] === h)
            return ;

        const next = {
        };
        const keys = groups.keys;
        for (let i = 0; i < keys.length; i++) {
            if (groupHeights[keys[i]] !== undefined)
                next[keys[i]] = groupHeights[keys[i]];

        }
        next[key] = h;
        groupHeights = next;
    }

    function toggleGroup(key) {
        const next = Object.assign({
        }, openGroups);
        next[key] = !next[key];
        openGroups = next;
    }

    function clearAll() {
        if (clearing || NotificationState.count === 0)
            return ;

        clearing = true;
        clearTimer.interval = Math.min(NotificationState.count, 8) * 45 + 260;
        clearTimer.restart();
    }

    // Deliberately without its own animation: the sections animate their height themselves, the edge sticks
    // to them and morphs along as a unit. A second Behavior here would restart on every frame
    // and first stand still and then fall behind.
    implicitHeight: col.implicitHeight
    // Height with a full list (maxListH): the MainBar sizes its surface once by it instead of
    // growing it anew with every new/swiped notification (every resize made the morph stutter).
    // The rest of the column is fixed, so the value stays the same while the list animates.
    readonly property real maxHeight: implicitHeight - listBox.height + Math.max(maxListH, emptyState.height)
    onShownChanged: {
        if (shown)
            introRun++;
        else
            openGroups = {
        };
    }

    Timer {
        id: clearTimer

        onTriggered: {
            NotificationState.clearAll();
            panel.clearing = false;
        }
    }

    Column {
        id: col

        width: parent.width
        spacing: 14

        // ---------- Profile + session ----------
        Reveal {
            host: panel
            delay: 0

            NotificationProfile {
                host: panel
            }

        }

        // ---------- Day line: 0-24 h, marks the session, dot = now ----------
        Reveal {
            id: dayReveal

            host: panel
            delay: 70

            NotificationDayLine {
                host: panel
                revealT: dayReveal.t
            }

        }

        // ---------- Title row: count, do not disturb, clear all ----------
        Reveal {
            host: panel
            delay: 130

            NotificationTitleRow {
                host: panel
            }

        }

        NotificationList {
            id: listBox

            host: panel
        }

    }

}
