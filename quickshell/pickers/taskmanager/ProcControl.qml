import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Service of the task manager (AppPicker.qml in this folder): Hyprland dispatches (Lua) and ending windows/processes.
// Logic only: the state stays in the core (picker), reached via picker.<name>;
// in the core this service is root.control, in parts picker.control.
QtObject {
    id: controlSvc

    required property var picker

    // Ends a process with all its child processes. $1 = TERM|KILL, then the PIDs.
    // TERM: ask nicely, after 2 s kill whatever is left hard.
    readonly property string terminateScript: [`tree() { for c in $(pgrep -P "$1" 2>/dev/null); do tree "$c"; done; echo "$1"; }`, `sig="$1"; shift`, `all=""`, `for p in "$@"; do all="$all $(tree "$p")"; done`, `if [ "$sig" = KILL ]; then kill -KILL $all 2>/dev/null; exit 0; fi`, `kill -TERM $all 2>/dev/null`, `sleep 2`, `kill -KILL $all 2>/dev/null`, `exit 0`].join("\n")
    // After the close request: if the window is gone but the app is still alive (tray mode,
    // e.g. Discord), the whole process tree is ended. If the window is still there (e.g. a
    // "Save?" dialog), nothing happens. $1 = PID.
    readonly property string closeScript: [`tree() { for c in $(pgrep -P "$1" 2>/dev/null); do tree "$c"; done; echo "$1"; }`, `pid="$1"`, `gone=0`, `i=0`, `while [ "$i" -lt 20 ]; do`, `  kill -0 "$pid" 2>/dev/null || exit 0`, `  out=$(hyprctl clients -j 2>/dev/null) || exit 0`, `  if ! printf "%s" "$out" | grep -Eq '"pid": *'"$pid,"; then gone=1; break; fi`, `  sleep 0.5`, `  i=$((i+1))`, `done`, `[ "$gone" = 1 ] || exit 0`, `sleep 0.8`, `kill -0 "$pid" 2>/dev/null || exit 0`, `pids=$(tree "$pid")`, `kill -TERM $pids 2>/dev/null`, `sleep 2`, `kill -KILL $pids 2>/dev/null`, `exit 0`].join("\n")

    function addr(t) {
        return t.address.startsWith("0x") ? t.address : "0x" + t.address;
    }

    // ───────────────────────── Hyprland (Lua) ─────────────────────────
    // Since Hyprland 0.55 `hyprctl dispatch` expects a Lua expression (hl.dsp.*),
    // the old form "focuswindow address:..." no longer exists.
    function luaStr(s) {
        return "\"" + String(s).replace(/\\/g, "\\\\").replace(/"/g, "\\\"") + "\"";
    }

    function hyprDispatch(expr) {
        Quickshell.execDetached(["hyprctl", "dispatch", expr]);
    }

    function focusWindow(t) {
        if (t.wayland)
            t.wayland.activate();
        else
            hyprDispatch("hl.dsp.focus({ window = " + luaStr("address:" + addr(t)) + " })");
    }

    function closeWindow(t) {
        if (t.wayland)
            t.wayland.close();
        else
            hyprDispatch("hl.dsp.window.close({ window = " + luaStr("address:" + addr(t)) + " })");
    }

    function goToWorkspace(card) {
        if (card.id > 0)
            hyprDispatch("hl.dsp.focus({ workspace = " + luaStr(String(card.id)) + " })");
        else if (card.name !== "")
            hyprDispatch("hl.dsp.workspace.toggle_special(" + luaStr(card.name.replace("special:", "")) + ")");
        PickerManager.close();
    }

    // ───────────────────────── Ending processes ─────────────────────────
    function isProtected(a) {
        return !a.isWindow && picker.protectedComms.indexOf(a.comm) !== -1;
    }

    function groupPids(a) {
        const g = picker.groupInfo[a.id];
        return g ? g.pids : [];
    }

    function groupLabel(a) {
        const g = picker.groupInfo[a.id];
        if (!g)
            return "";

        return g.count + (g.count === 1 ? " process" : " processes");
    }

    function terminate(sig, pids) {
        if (!pids || pids.length === 0)
            return ;

        Quickshell.execDetached(["sh", "-c", terminateScript, "sh", sig].concat(pids.map((p) => {
            return String(p);
        })));
    }

    // How many open windows belong to this process? (Firefox, Chrome ... share one)
    function windowCount(pid) {
        const v = Hyprland.toplevels.values;
        let n = 0;
        for (let i = 0; i < v.length; i++) {
            const o = v[i].lastIpcObject;
            if (o && o["pid"] === pid && o["mapped"] === true)
                n++;

        }
        return n;
    }

    // Steam: the window belongs to the steamwebhelper, which the Steam main process restarts right away.
    // So end Steam itself instead of only the window's process tree. Not games (steam_app_*).
    function isSteam(a) {
        return a.isWindow && a.cls.toLowerCase() === "steam";
    }

    // Hard: the process tree right away with SIGKILL
    function killApp(a) {
        if (isSteam(a))
            Quickshell.execDetached(["sh", "-c", `exec sh -c "$1" sh KILL $(pgrep -x steam)`, "sh", terminateScript]);
        else if (!a.isWindow)
            terminate("KILL", groupPids(a));
        else if (a.pid > 0)
            terminate("KILL", [a.pid]);
        else
            closeWindow(a.t);
    }

    // Normal: close the window cleanly; if the app stays alive invisibly, it is ended completely.
    // If the app has more windows, only this one is closed.
    function closeApp(a) {
        if (!a.isWindow) {
            terminate("TERM", groupPids(a));
            return ;
        }
        if (isSteam(a)) {
            Quickshell.execDetached(["steam", "-shutdown"]);
            return ;
        }
        closeWindow(a.t);
        if (a.pid > 0 && windowCount(a.pid) <= 1)
            Quickshell.execDetached(["sh", "-c", closeScript, "sh", String(a.pid)]);
    }
}
