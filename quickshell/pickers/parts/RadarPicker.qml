import "../../common"
import "../../services"
import QtQuick
import Quickshell.Io
import "./radar"

// Shared base of the Wi-Fi and Bluetooth pickers (pickers/WifiPicker.qml, BluetoothPicker.qml): PC in the middle,
// same look and animations. Two modes:
// - "devices": connected ones sit on the side on the inner track (wave to the PC), known ones (saved/paired)
//   orbit on the outer one.
// - "scan": the tracks fold into the PC, a radar unfolds, finds appear as blips and light up
//   when the beam brushes them.
// Click = connect/disconnect, right-click = only select.
// The pickers deliver their data, texts and actions through the interface below; nodes and connection waves
// are RadarNode/RadarLink (the delegates come from the picker, because the model lives there).
Item {
    id: root

    // ==== Bridges: ids that live in the parts (radar/*.qml), under their old names for core and parts ====
    readonly property var panel: panelObj
    readonly property var header: headerPart
    readonly property var radar: radarPart
    readonly property var detail: detailPart
    readonly property var footer: footerPart
    readonly property var keys: keysPart
    readonly property var sweepBox: radarPart.sweepBoxItem
    readonly property var radarGrid: radarPart.radarGridItem
    readonly property var hole: radarPart.pcItem.holeItem
    readonly property var pcPingAnim: radarPart.pcItem.pcPingAnimation

    // ───────────────────────── Interface (set by the picker) ─────────────────────────
    // Service
    property bool on: false
    property bool available: false
    // Search running (radar beam)
    property bool scanning: false
    // Something is connected: inner track, glow and edge of the PC
    property bool anyConnected: false
    property string title: ""
    property string subtitle: ""
    property string headerGlyph: ""
    // Also with the radio off the host name (dimmed): "Off" is already in the header, the hole shows it as an extinguished disc
    readonly property string pcLabel: !available ? "No adapter" : hostFile.hostName || "This PC"
    // Message of the service (detail line)
    property string notice: ""
    property bool noticeIsError: false
    // Entries for tracks and radar (layout) and the model of the node/line Repeaters
    property var items: []
    property var nodeModel: null
    // RadarNode or RadarLink with the roles of the model (set key, item, state)
    property Component nodeDelegate: null
    property Component linkDelegate: null
    property var selectedItem: null
    property var keyOf: (item) => ""
    // "devices" (on a track) or "scan" (find in the radar)
    property var modeOf: (item) => "devices"
    // Sits on the inner track (connected or connecting right now)
    property var isInner: (item) => false
    // Order on the outer track
    property var outerLess: (a, b) => 0
    // Detail line for the selected entry
    property var glyphOf: (item) => ""
    property var nameOf: (item) => ""
    property var detailInfo: (item) => ""
    property var isConnected: (item) => false
    property var canForget: (item) => false
    // Actions
    property var activate: (item) => {}
    property var forget: (item) => {}
    property var startScan: () => {}
    property var stopScan: () => {}
    property var toggleScan: () => {}
    property var togglePower: () => {}
    property var powerOn: () => {}
    // Request of the service (Wi-Fi password, Bluetooth pairing): card at the bottom of the radar
    property var prompt: null
    // Input field of the request (gets the focus) or null
    property var promptInput: null
    property color promptAccent: WalColors.color4
    property var cancelPrompt: () => {}
    // Extra keys, checked before the shared ones: true = handled
    property var extraKey: (key, event) => false
    // Contents: request card, buttons of the detail line, options at the bottom
    property alias promptContent: radarPart.promptColData
    property alias detailActions: detailPart.actionsData
    property alias options: footerPart.optionsData
    // Last shown request (stays while the card fades out)
    property var promptShown: null

    FileView {
        id: hostFile

        property string hostName: ""

        path: "/etc/hostname"
        printErrors: false
        onLoaded: hostName = text().trim()
    }

    // ───────────────────────── Layout ─────────────────────────
    readonly property real pad: 16
    // Same size as the clipboard picker
    readonly property real panelWidth: Math.min(680, width - 48)
    readonly property real panelHeight: Math.min(580, height - 80)
    readonly property real innerWidth: panelWidth - 2 * pad
    readonly property real nodeR: 24
    // Outer radius of the wavy device ring (rings, end of the gas stream): as big as the old bubble
    readonly property real starR: nodeR
    readonly property real pcR: 36
    readonly property string mono: Theme.font
    // Radar geometry (coordinates within "radar")
    readonly property real cx: radar.width / 2
    readonly property real cy: radar.height / 2 - 8
    readonly property real outerRx: radar.width / 2 - 64
    readonly property real outerRy: radar.height / 2 - 52
    // Connected ones sit on the side of this track (top/bottom the distance to the PC would be too small)
    readonly property real innerRx: outerRx * 0.76
    readonly property real innerRy: outerRy * 0.66
    // ───────────────────────── State ─────────────────────────
    property bool intro: true
    property real shown: 0
    property string selectedKey: ""
    property bool confirmForget: false
    // Animation clocks (only run while the picker is visible)
    property real phase: 0
    property real sway: 0
    property real wavePhase: 0
    property real rippleT: 0
    property real busyWave: 0
    property real sweepDeg: 0
    // Rotation angle of the outer track (known entries orbit slowly around the PC)
    property real orbitAngle: 0
    // Node under the mouse pointer. The track keeps going, only this node stops (RadarNode.orbitA),
    // so you can hit it. Deliberately not on selection: a click also selects, it would stay put otherwise.
    property string hoveredKey: ""
    readonly property bool animating: visible && shown > 0.01
    // Pan: the black hole tilts with the mouse (the disc tips sideways, the view height follows the height).
    // panTX/panTY = target (-1..1: mouse relative to the middle of the hole, relative to half the panel, saturated
    // outside), panX/panY follow softly (exponentially, in the hole's FrameAnimation).
    property real panTX: 0
    property real panTY: 0
    property real panX: 0
    property real panY: 0
    // Biggest parallax offset of the nearest star layer in pixels (with the mouse at the panel edge)
    readonly property real parallaxPx: 6

    function updatePan(p) {
        const c = hole.mapToItem(root, hole.width / 2, hole.height / 2);
        panTX = Math.max(-1, Math.min(1, (p.x - c.x) / Math.max(1, panel.width / 2)));
        panTY = Math.max(-1, Math.min(1, (p.y - c.y) / Math.max(1, panel.height / 2)));
    }
    // ───────────────────────── Mode ─────────────────────────
    property string mode: "devices"
    // 0 = tracks, 1 = scan. First half: the old mode clears away, second: the new one builds up.
    property real scanT: mode === "scan" ? 1 : 0
    readonly property string shownMode: scanT >= 0.5 ? "scan" : "devices"
    readonly property real orbitK: clamp01(1 - scanT * 2)
    readonly property real radarK: clamp01(scanT * 2 - 1)
    readonly property bool sweeping: scanning && mode === "scan"
    // Finds keep their place: order of first appearance
    property var seenIndex: ({
    })
    // Key -> RadarNode. The nodes register themselves: Repeater.itemAt is still empty at first when the
    // picker loads asynchronously and does not report again afterwards -> when opening again
    // the connection lines did not find their node.
    property var nodeMap: ({
    })
    property int seenCount: 0
    readonly property var layout: computeLayout(items, mode, shownMode, seenIndex, cx, cy, innerRx, innerRy, outerRx, outerRy)
    readonly property int foundCount: items.filter((n) => {
        return modeOf(n) === "scan";
    }).length

    // When fading in (playIntro): pickers reset their own state
    signal introStarted()


    function clamp01(v) {
        return Math.max(0, Math.min(1, v));
    }

    function easeOut(v) {
        return 1 - Math.pow(1 - v, 3);
    }


    function setMode(m) {
        if (m === mode)
            return ;

        if (m === "scan" && !available)
            return ;

        mode = m;
        select("");
        shockAnim.restart();
        pcKick.restart();
        if (m === "scan")
            startScan();
        else
            stopScan();
    }

    function registerNode(key, item) {
        const m = Object.assign({
        }, nodeMap);
        if (item)
            m[key] = item;
        else if (m[key])
            delete m[key];
        nodeMap = m;
    }

    function toggleMode() {
        setMode(mode === "scan" ? "devices" : "scan");
    }

    function registerSeen() {
        const s = Object.assign({
        }, seenIndex);
        let n = seenCount, changed = false;
        for (let i = 0; i < items.length; i++) {
            const a = keyOf(items[i]);
            if (modeOf(items[i]) === "scan" && s[a] === undefined) {
                s[a] = n++;
                changed = true;
            }
        }
        if (changed) {
            seenCount = n;
            seenIndex = s;
        }
    }


    // Scan places (normalized to the radar ellipse). Fixed places instead of an even distribution,
    // so blips do not wander around when more finds appear. Order = fill order.
    readonly property var scanSlots: [[0.5, -0.3], [-0.5, 0.3], [0, -0.92], [0, 0.92], [-0.95, -0.3], [0.95, 0.3], [-0.5, -0.3], [0.5, 0.3], [0.44, -0.9], [-0.44, 0.9], [-0.44, -0.9], [0.44, 0.9], [0.95, -0.3], [-0.95, 0.3]]

    // Per mode only its entries, and only when the transition has arrived in this mode
    // (before that the old ones fly back into the PC).
    function computeLayout(list, mode, shownMode, seen, cx, cy, irx, iry, orx, ory) {
        const pos = {
        };
        const order = [];
        if (mode !== shownMode)
            return {
                "pos": pos,
                "order": order,
                "overflow": 0
            };

        if (mode === "scan") {
            const found = list.filter((n) => {
                return modeOf(n) === "scan";
            });
            found.sort((a, b) => {
                const ia = seen[keyOf(a)] !== undefined ? seen[keyOf(a)] : 1e6;
                const ib = seen[keyOf(b)] !== undefined ? seen[keyOf(b)] : 1e6;
                return ia - ib;
            });
            const m = Math.min(found.length, scanSlots.length);
            for (let i = 0; i < m; i++) {
                const s = scanSlots[i];
                // Small fixed offset per entry -> looks less like a grid
                let h = 0;
                const a = keyOf(found[i]);
                for (let c = 0; c < a.length; c++) h = (h * 31 + a.charCodeAt(c)) % 9973
                // As angle + distance on the radar ellipse: the finds orbit like the track (all together,
                // the distances to each other stay, nothing overlaps)
                const sx = s[0] + ((h % 7) - 3) * 0.012, sy = s[1] + ((h % 5) - 2) * 0.03;
                const rho = Math.hypot(sx, sy), sa = Math.atan2(sy, sx);
                pos[a] = {
                    "x": cx + orx * sx,
                    "y": cy + ory * sy,
                    "orbit": true,
                    "a": sa,
                    "rx": orx * rho,
                    "ry": ory * rho
                };
                order.push(a);
            }
            return {
                "pos": pos,
                "order": order,
                "overflow": Math.max(0, found.length - m)
            };
        }
        const inner = [], outer = [];
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (modeOf(n) !== "devices")
                continue;

            if (isInner(n))
                inner.push(n);
            else
                outer.push(n);
        }
        inner.sort((a, b) => {
            return keyOf(a).localeCompare(keyOf(b));
        });
        outer.sort(outerLess);
        const maxOuter = 20;
        const n = inner.length;
        // Alternating right/left of the PC, per side in a fan around the horizontal:
        // there the ellipse is widest -> long, well visible connection waves.
        const right = Math.ceil(n / 2), left = n - right;
        for (let i = 0; i < n; i++) {
            const onRight = i % 2 === 0;
            const k = Math.floor(i / 2);
            const count = onRight ? right : left;
            const fan = Math.min(Math.PI / 4, (count - 1) * Math.PI / 9);
            const off = count > 1 ? -fan + 2 * fan * k / (count - 1) : 0;
            const a = onRight ? off : Math.PI - off;
            pos[keyOf(inner[i])] = {
                "x": cx + irx * Math.cos(a),
                "y": cy + iry * Math.sin(a)
            };
            order.push(keyOf(inner[i]));
        }
        const m = Math.min(outer.length, maxOuter);
        const step = 2 * Math.PI / Math.max(1, m);
        const stagger = m > 10;
        for (let i = 0; i < m; i++) {
            // Half a step offset from the horizontal: right/left (the place of the connected ones) stays a gap
            const a = step / 2 + i * step;
            const lane = (stagger && i % 2 === 1) ? 0.8 : 1;
            // Known but not connected: orbits slowly on the track (angle + root.orbitAngle,
            // evaluated in RadarNode, so the layout is not rebuilt every frame)
            pos[keyOf(outer[i])] = {
                "x": cx + orx * lane * Math.cos(a),
                "y": cy + ory * lane * Math.sin(a),
                "orbit": true,
                "a": a,
                "rx": orx * lane,
                "ry": ory * lane
            };
            order.push(keyOf(outer[i]));
        }
        return {
            "pos": pos,
            "order": order,
            "overflow": Math.max(0, outer.length - maxOuter)
        };
    }

    function focusSearch() {
        if (promptInput)
            promptInput.forceActiveFocus();
        else
            keys.forceActiveFocus();
    }

    // Focus back to the keyboard control (request without an input field closed)
    function focusKeys() {
        keys.forceActiveFocus();
    }

    function pingPc() {
        pcPingAnim.restart();
    }

    function select(key) {
        if (selectedKey !== key)
            confirmForget = false;

        selectedKey = key;
    }

    function moveSelection(dir) {
        const order = layout.order;
        if (order.length === 0)
            return ;

        const i = order.indexOf(selectedKey);
        if (i === -1)
            select(order[dir > 0 ? 0 : order.length - 1]);
        else
            select(order[(i + dir + order.length) % order.length]);
    }

    function forgetSelected() {
        const n = selectedItem;
        if (!n || !canForget(n))
            return ;

        if (!confirmForget) {
            confirmForget = true;
            forgetTimer.restart();
            return ;
        }
        confirmForget = false;
        selectedKey = "";
        forget(n);
    }

    function playIntro() {
        outroAnim.stop();
        intro = true;
        introTimer.restart();
        introAnim.restart();
        confirmForget = false;
        introStarted();
    }

    function playOutro() {
        introAnim.stop();
        outroAnim.restart();
    }

    Component.onCompleted: {
        playIntro();
        registerSeen();
    }
    onVisibleChanged: {
        if (visible)
            playIntro();

    }
    onItemsChanged: registerSeen()
    // No radar without radio/adapter
    onOnChanged: {
        if (!on)
            setMode("devices");

    }
    onPromptChanged: {
        if (prompt)
            promptShown = prompt;

    }

    Behavior on scanT {
        NumberAnimation {
            duration: 1100
            easing.type: Easing.InOutCubic
        }

    }

    // Shock wave that runs from the PC over the whole field on a mode change
    property real shock: 1

    NumberAnimation {
        id: shockAnim

        target: root
        property: "shock"
        from: 0
        to: 1
        duration: 1000
        easing.type: Easing.OutCubic
    }

    // The PC contracts briefly on a change and then "fires"
    property real pcBoost: 0

    SequentialAnimation {
        id: pcKick

        NumberAnimation {
            target: root
            property: "pcBoost"
            to: -0.14
            duration: 160
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            target: root
            property: "pcBoost"
            to: 0.1
            duration: 220
            easing.type: Easing.OutBack
        }

        NumberAnimation {
            target: root
            property: "pcBoost"
            to: 0
            duration: 420
            easing.type: Easing.OutCubic
        }

    }

    // One round in 90 s: calm enough that it does not distract
    NumberAnimation on orbitAngle {
        from: 0
        to: 2 * Math.PI
        duration: 90000
        loops: Animation.Infinite
        running: root.animating
    }

    // Clock for sparkling, nebula drift and the black hole (seconds)
    property real starTime: 0

    NumberAnimation on starTime {
        from: 0
        to: 3600
        duration: 3600000
        loops: Animation.Infinite
        running: root.animating
    }

    NumberAnimation on sweepDeg {
        from: 0
        to: 360
        duration: 3200
        loops: Animation.Infinite
        running: root.animating && root.sweeping
    }

    // ───────────────────────── Timers & animations ─────────────────────────
    Timer {
        id: introTimer

        interval: 700
        running: true
        onTriggered: root.intro = false
    }

    Timer {
        id: forgetTimer

        interval: 2600
        onTriggered: root.confirmForget = false
    }

    NumberAnimation {
        id: introAnim

        target: root
        property: "shown"
        from: 0
        to: 1
        duration: 520
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.outQuint
    }

    NumberAnimation {
        id: outroAnim

        target: root
        property: "shown"
        to: 0
        duration: 200
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.curves.accelerate
    }

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 1500
        loops: Animation.Infinite
        running: root.animating
    }

    // Phase of the connection waves (speed like the wave in the language player)
    NumberAnimation on wavePhase {
        from: 0
        to: 2 * Math.PI
        duration: 2000
        loops: Animation.Infinite
        running: root.animating
    }

    NumberAnimation on sway {
        from: 0
        to: 2 * Math.PI
        duration: 7000
        loops: Animation.Infinite
        running: root.animating
    }

    NumberAnimation on rippleT {
        from: 0
        to: 1
        duration: 2700
        loops: Animation.Infinite
        running: root.animating && root.sweeping
    }

    SequentialAnimation on busyWave {
        loops: Animation.Infinite
        running: root.animating

        NumberAnimation {
            from: 0
            to: 1
            duration: 750
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            from: 1
            to: 0
            duration: 750
            easing.type: Easing.InOutSine
        }

    }

    // Click outside the panel closes the picker.
    MouseArea {
        anchors.fill: parent
        onClicked: PickerManager.close()
    }

    // Mouse anywhere in the picker (takes no events away): target for the pan of the hole.
    // If it leaves the window, the hole slowly returns to its rest position.
    HoverHandler {
        onPointChanged: {
            if (hovered)
                root.updatePan(point.position);

        }
        onHoveredChanged: {
            if (!hovered) {
                root.panTX = 0;
                root.panTY = 0;
            }
        }
    }

    // Keyboard (the focus lies here while no input of the request is open)
    RadarKeys {
        id: keysPart
        picker: root
    }

    // ═════════════════════════ Panel ═════════════════════════
    Item {
        id: panelObj

        width: root.panelWidth
        height: root.panelHeight
        x: (root.width - width) / 2
        y: Math.max(40, root.height * 0.12) + (1 - root.shown) * 24
        opacity: Math.min(1, root.shown * 1.6)
        scale: 0.95 + 0.05 * root.shown
        transformOrigin: Item.Top

        SoftShadow {
            panel: true
        }

        RadarBackdrop {
            id: backdropPart
            picker: root
        }

        // Swallows clicks on the panel so the backdrop doesn't close it.
        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.select("");
                root.focusSearch();
            }
        }

        // ───────────── Header ─────────────
        RadarHeader {
            id: headerPart
            picker: root
        }

        // ───────────── Radar ─────────────
        RadarField {
            id: radarPart
            picker: root
        }

        // ───────────── Details of the selected entry ─────────────
        RadarDetail {
            id: detailPart
            picker: root
        }

        // ───────────── Settings ─────────────
        RadarFooter {
            id: footerPart
            picker: root
        }

    }

}
