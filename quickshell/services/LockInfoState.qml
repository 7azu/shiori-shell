import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

// What the lock screen shows beside the clock (lock/LockExtras: LockWeather, LockStatus): the weather, and
// which apps sent a notification since the screen was locked. Never loaded by the login screen.
// The lock screen (lock.qml, its own qs instance) sets `active`: only then notifications are counted and
// the weather is refreshed. The main shell loads this service too, for the preview of the lock screen
// that falls in while locking from the power menu; there it only hands the weather through.
//
// Settings (settings.json, "lock"):
//   weather        true | false   needs the weather itself to be on ("weather.enabled")
//   notifications  true | false
//
// Notifications arrive in the main shell. It notes app and time of each in a file in $XDG_RUNTIME_DIR
// (services/NotificationState.noteRecent), without title or text, and this service watches that file.
Singleton {
    id: root

    property bool active: false
    readonly property real lockedSince: Date.now()
    readonly property bool weatherOn: WeatherState.enabled && Settings.get("lock.weather") !== false
    readonly property bool notificationsOn: Settings.get("lock.notifications") !== false
    // { temp, code, day } or null
    readonly property var weather: weatherOn && WeatherState.data ? WeatherState.data.now : null
    readonly property string weatherKind: weather ? WeatherState.kindOf(weather.code) : ""
    // Everything the main shell noted, newest first: [{ app, icon, glyph, time }]
    property var recent: []
    // Since locking, one entry per app, the newest app first: [{ app, icon, glyph, count }]
    readonly property var apps: {
        const out = [], at = {
        };
        if (!notificationsOn || !active)
            return out;

        recent.forEach((e) => {
            if (!e || !(e.time > lockedSince))
                return ;

            const key = e.app || "";
            if (at[key] === undefined) {
                at[key] = out.length;
                out.push({
                    "app": key,
                    "icon": e.icon || "",
                    "glyph": e.glyph || "",
                    "count": 0
                });
            }
            out[at[key]].count += 1;
        });
        return out;
    }
    readonly property int total: apps.reduce((sum, a) => {
        return sum + a.count;
    }, 0)

    function parse(text) {
        try {
            const list = JSON.parse(text);
            recent = Array.isArray(list) ? list : [];
        } catch (e) {
            recent = [];
        }
    }

    FileView {
        id: recentView

        path: root.active ? Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-notifications-recent.json" : ""
        watchChanges: true
        // missing until the first notification of this session
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.parse(text())
    }

    // The weather right when locking (WeatherState only asks the network if its last answer is older
    // than 15 minutes), then every half hour: the screen can stay locked for a long time
    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: root.active && root.weatherOn
        triggeredOnStart: true
        onTriggered: WeatherState.refresh()
    }

}
