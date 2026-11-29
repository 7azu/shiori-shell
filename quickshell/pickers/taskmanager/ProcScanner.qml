import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Service of the task manager (AppPicker.qml in this folder): process measurement (/proc), background groups, sort snapshot.
// Logic only: the state stays in the core (picker), reached via picker.<name>;
// in the core this service is root.procs, in parts picker.procs.
QtObject {
    id: procsSvc

    required property var picker

    // Until the lookupTimer has looked up a program: process name and letter icon
    function groupEntry(g) {
        const l = picker.groupLookups[g.comm];
        const name = l ? l.name : g.comm;
        return {
            "id": "g:" + g.comm,
            "t": null,
            "isWindow": false,
            "comm": g.comm,
            "name": name,
            "title": "",
            "cls": g.comm,
            "icon": l ? l.icon : "",
            "pid": 0,
            "memKey": "g:" + g.comm,
            "ws": 0,
            "wsName": "",
            "floating": false,
            "focusRank": 1e+06,
            "hay": (name + " " + g.comm).toLowerCase()
        };
    }

    // One measurement from /proc/*/stat (first line: page size, ticks per second, cores).
    // Memory = rss, CPU = CPU time used since the last measurement.
    function parseProcs(text) {
        const lines = text.split("\n");
        const head = (lines[0] || "").trim().split(/\s+/);
        const pageKb = (parseInt(head[0]) || 4096) / 1024;
        const hz = parseInt(head[1]) || 100;
        const cores = Math.max(1, parseInt(head[2]) || 1);
        picker.cores = cores;
        const now = Date.now();
        const dt = picker.prevTime > 0 ? (now - picker.prevTime) / 1000 : 0;
        const rss = {};
        const cpu = {};
        const comm = {};
        const parent = {};
        const kids = {};
        const ticks = {};
        const pids = [];
        for (let i = 1; i < lines.length; i++) {
            const line = lines[i];
            if (line.startsWith("cpu ")) {
                // user nice system idle iowait irq softirq steal: idle + iowait = not busy
                const v = line.trim().split(/\s+/).slice(1, 9).map((x) => {
                    return parseInt(x) || 0;
                });
                const all = v.reduce((a, b) => {
                    return a + b;
                }, 0);
                const busy = all - v[3] - v[4];
                if (picker.prevCpuAll > 0 && all > picker.prevCpuAll)
                    picker.sysCpu = Math.max(0, Math.min(100, (busy - picker.prevCpuBusy) / (all - picker.prevCpuAll) * 100));

                picker.prevCpuBusy = busy;
                picker.prevCpuAll = all;
                continue;
            }
            if (line.startsWith("MemTotal:")) {
                picker.sysMemTotalKb = parseInt(line.slice(9)) || 0;
                continue;
            }
            if (line.startsWith("MemAvailable:")) {
                picker.sysMemUsedKb = Math.max(0, picker.sysMemTotalKb - (parseInt(line.slice(13)) || 0));
                continue;
            }
            // Format: pid (comm) state ppid ... ; comm may contain spaces and parentheses
            const open = line.indexOf(" (");
            const close = line.lastIndexOf(")");
            if (open < 0 || close < open)
                continue;

            const pid = parseInt(line.slice(0, open));
            const f = line.slice(close + 2).split(" ");
            if (isNaN(pid) || f.length < 22)
                continue;

            const ppid = parseInt(f[1]);
            // utime + stime (fields 14 and 15)
            const t = parseInt(f[11]) + parseInt(f[12]);
            const prev = picker.prevTicks[pid];
            ticks[pid] = t;
            cpu[pid] = dt > 0 && prev !== undefined && t >= prev ? (t - prev) / hz / dt * 100 / cores : 0;
            rss[pid] = (parseInt(f[21]) || 0) * pageKb;
            comm[pid] = line.slice(open + 2, close);
            parent[pid] = ppid;
            pids.push(pid);
            if (!kids[ppid])
                kids[ppid] = [];

            kids[ppid].push(pid);
        }
        picker.prevTicks = ticks;
        picker.prevTime = now;
        if (dt > 0)
            picker.cpuReady = true;

        // Sum per process tree (for window apps: browsers, Electron ...)
        const treeSums = (vals) => {
            const totals = {};
            const calc = (pid, depth) => {
                if (totals[pid] !== undefined)
                    return totals[pid];

                totals[pid] = vals[pid] || 0;
                let s = vals[pid] || 0;
                const k = kids[pid];
                if (k && depth < 14) {
                    for (let j = 0; j < k.length; j++)
                        s += calc(k[j], depth + 1);

                }
                totals[pid] = s;
                return s;
            };
            for (let i = 0; i < pids.length; i++)
                calc(pids[i], 0);

            return totals;
        };
        const memAll = treeSums(rss);
        const cpuAll = treeSums(cpu);
        // Everything that does not belong to an open window is grouped by program name
        const owned = {};
        const mark = (pid, depth) => {
            if (owned[pid] || depth > 14)
                return ;

            owned[pid] = true;
            const k = kids[pid];
            if (k) {
                for (let j = 0; j < k.length; j++)
                    mark(k[j], depth + 1);

            }
        };
        const apps = picker.baseApps;
        for (let i = 0; i < apps.length; i++) {
            if (apps[i].pid > 0)
                mark(apps[i].pid, 0);

        }
        const gm = {};
        for (let i = 0; i < pids.length; i++) {
            const pid = pids[i];
            // Kernel threads (kthreadd = pid 2 and its children) cannot be ended: do not show them
            if (owned[pid] || pid === 2 || parent[pid] === 2)
                continue;

            if (!(rss[pid] > 0) && !(cpu[pid] > 0))
                continue;

            const key = "g:" + comm[pid];
            if (!gm[key])
                gm[key] = {
                    "comm": comm[pid],
                    "mem": 0,
                    "cpu": 0,
                    "pids": []
                };

            gm[key].mem += rss[pid];
            gm[key].cpu += cpu[pid];
            gm[key].pids.push(pid);
        }
        const groups = Object.keys(gm).map((k) => {
            return gm[k];
        });
        const info = {};
        for (let i = 0; i < groups.length; i++) {
            const id = "g:" + groups[i].comm;
            memAll[id] = groups[i].mem;
            cpuAll[id] = groups[i].cpu;
            info[id] = {
                "count": groups[i].pids.length,
                "pids": groups[i].pids
            };
        }
        picker.memMap = memAll;
        picker.cpuMap = cpuAll;
        picker.groupInfo = info;
        picker.allGroups = groups;
        applyGroups(false);
    }

    // Picks the background groups for the active mode and updates the sorting.
    // force: always re-sort after a mode change
    function applyGroups(force) {
        const cpuMode = picker.sortMode === "cpu";
        let groups;
        if (cpuMode) {
            const shown = {};
            for (let i = 0; i < picker.rawGroups.length; i++)
                shown[picker.rawGroups[i].comm] = true;

            groups = picker.allGroups.filter((g) => {
                return g.cpu >= (shown[g.comm] ? picker.keepGroupCpu : picker.minGroupCpu);
            }).sort((a, b) => {
                return b.cpu - a.cpu;
            });
        } else {
            groups = picker.allGroups.filter((g) => {
                return g.mem >= picker.minGroupKb;
            }).sort((a, b) => {
                return b.mem - a.mem;
            });
        }
        groups = groups.slice(0, picker.maxGroups);
        const values = cpuMode ? picker.cpuMap : picker.memMap;
        // Only rebuild entries when the set of background apps changes
        const key = (cpuMode ? "cpu\n" : "mem\n") + groups.map((g) => {
            return g.comm;
        }).sort().join("\n");
        let changed = force;
        if (key !== picker.ramKey) {
            picker.ramKey = key;
            picker.rawGroups = groups;
            buildRamGroups();
            changed = true;
        }
        // Only rebuild the sorting when the order really changes
        if (picker.procMode && !changed) {
            const cur = picker.listApps.map((a) => {
                return a.id;
            }).join(",");
            const next = picker.listApps.slice().sort((a, b) => {
                return picker.memOf(b.memKey, values) - picker.memOf(a.memKey, values);
            }).map((a) => {
                return a.id;
            }).join(",");
            if (cur !== next)
                picker.sortSnap = values;

        } else {
            picker.sortSnap = values;
        }
    }

    function buildRamGroups() {
        if (!picker.procMode)
            return ;

        const queued = picker.lookupQueue.slice();
        for (let i = 0; i < picker.rawGroups.length; i++) {
            const c = picker.rawGroups[i].comm;
            if (picker.groupLookups[c] === undefined && queued.indexOf(c) === -1)
                queued.push(c);

        }
        if (queued.length > 0) {
            picker.lookupQueue = queued;
            picker.lookupTimer.start();
        }
        picker.ramGroups = picker.rawGroups.map(groupEntry);
    }
}
