import "../../common"
import "../../lock"
import "../../services"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Session screen: blurred background (Hyprland layer rule), big clock, 4 solid tiles with a gliding underline.
// Shutdown/Reboot/Logout start a 3 s countdown (Enter/click = right away, Esc/click beside = cancel),
// Lock happens right away.
PanelWindow {
    id: powerMenu

    // ==== Bridges: ids that live in the parts (powermenu/*.qml) and core ids the parts need, under their ====
    // ==== old names: the core code below uses them unchanged, the parts reach them as menu.<name>       ====
    // Part roots: the glow is centered on the dock, intro/outro move the clock, the clock stands on the dock
    readonly property var dock: dockPart
    readonly property var clock: clockPart
    // Underline inside the dock: reset in onOpenChanged, grown/shrunk by intro/outro
    readonly property var selectionBar: dockPart.selectionBarItem
    readonly property var squishAnim: dockPart.squishAnimation
    // Core animations the tiles listen to (PowerMenuTile: start of intro/outro)
    readonly property var intro: introObj
    readonly property var outro: outroObj
    // Lock screen background: the starry sky (PowerMenuStars) fades out against it
    readonly property var lockBg: lockBgObj

    property bool open: false
    // Closing animation: the window stays visible briefly, then Hyprland fades out background + blur
    // (layer_rule "powermenu-blur" with animation = "fade" in ~/.config/hypr/modules/windows.lua)
    property bool closing: false
    readonly property int outroDuration: 220
    property int currentIndex: 0
    // Opening: the tiles arrive all alike, then the selection lights up (frame, size, underline) as one
    // gesture. Before, the selected tile came in last and as an empty frame, and the underline followed
    // half a second later as a dot.
    property bool selectionOn: true
    readonly property int selectionDelay: 300
    // Countdown: which action is "armed" (-1 = none) and how far the ring is (0..1)
    property int armedIndex: -1
    property real armProgress: 0
    readonly property int armSeconds: 3
    readonly property int cardW: 160
    readonly property int cardH: 200
    readonly property int cardSpacing: 28
    // Solid surfaces: background color slightly tinted toward the text (no alpha -> nothing shines through)
    readonly property color surface: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.05))
    readonly property color surfaceHi: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.1))
    readonly property string userName: Quickshell.env("USER") || ""
    readonly property var actions: [{
        "label": "Shutdown",
        "busy": "Shutting down",
        "icon": "../../resources/icons/power.png",
        "confirm": true,
        "cmd": ["systemctl", "poweroff"]
    }, {
        "label": "Reboot",
        "busy": "Rebooting",
        "icon": "../../resources/icons/restart.png",
        "confirm": true,
        "cmd": ["systemctl", "reboot"]
    }, {
        "label": "Lock",
        "busy": "Locking",
        "icon": "../../resources/icons/lock.png",
        "confirm": false,
        "lock": true,
        "cmd": [Quickshell.env("HOME") + "/.config/hypr/scripts/lock.sh", "--from-powermenu"]
    }, {
        "label": "Logout",
        "busy": "Logging out",
        "icon": "../../resources/icons/logout.png",
        "confirm": true,
        // Lua dispatcher: with the Lua config "hyprctl dispatch exit" is read as Lua and fails silently
        "cmd": ["hyprctl", "dispatch", "hl.dsp.exit()"]
    }]
    property string hoursText: ""
    property string minutesText: ""
    property string dateText: ""
    // Locking in progress: the menu stays until the lock screen covers it (lock.sh then calls
    // `qs ipc call powermenu dismiss`). This way the lock screen freezes right out of the menu.
    property bool locking: false
    // Desktop image without the menu, captured shortly before the menu appears. The lock screen thaws to it
    // when unlocking -> afterwards the menu is closed, without a jump. lock.sh picks up the file.
    readonly property string shotPrefix: Quickshell.env("XDG_RUNTIME_DIR") + "/powermenu-desktop"

    // Opening: first capture the monitor (~40 ms), then fade in
    function requestOpen() {
        if (open || shotProc.running)
            return ;

        anchor.pin();
        // Locking from here shows the weather in the preview of the lock screen (lockExtras): ask now, if
        // the last answer is old, so it is there and the same one the lock screen reads
        if (LockInfoState.weatherOn)
            WeatherState.refresh();

        // Pause the wallpaper animation, otherwise the image no longer matches the video after unlocking
        frozenVideoMons = WallpaperPickerState.freezeAnimation(true);
        lockWall = "";
        const mon = anchor.screen ? anchor.screen.name : "";
        // The desktop visualizer sinks away behind the menu as in silence (only comes back after closing or
        // unlocking). But the image below still captures it -> strip height in <prefix>-<mon>.strip,
        // the lock screen covers it with the wallpaper in the thaw image (otherwise it stood there and was gone afterwards)
        const home = DesktopCavaService.homeMonitor;
        const strip = home && home.name === mon ? Math.ceil(DesktopCavaService.shownStrip) : 0;
        DesktopCavaService.menuHold = true;
        shotProc.command = ["sh", "-c", "rm -f \"$1-$2.strip\"; [ \"$3\" = 0 ] || printf %s \"$3\" > \"$1-$2.strip\"; exec \"$0\" \"$1\" \"$2\"",
            Qt.resolvedUrl("../../scripts/desktop_shot.sh").toString().replace("file://", ""), shotPrefix, mon, String(strip)];
        shotProc.running = true;
        shotFailsafe.restart();
    }

    function runAction(i) {
        const a = actions[i];
        if (!a || locking)
            return ;

        console.log("PowerMenu:", a.label, a.cmd);
        disarm();
        Quickshell.execDetached(a.cmd);
        if (a.lock) {
            // Transition to the lock screen: tiles and clock sink away as when closing. At the same time
            // the lock screen elements fall in from the top (lockFg) and the background fades softly BEHIND the
            // tiles into the frozen lock screen background (lockBg). When everything stands (handoffTimer),
            // the image is identical to the lock screen: lock.sh captures it, the real lock screen
            // takes it over without a visible change. The menu only closes behind it.
            locking = true;
            lockFailsafe.restart();
            intro.stop();
            outro.restart();
            lockIn.restart();
            handoffTimer.restart();
            // At the same time on the other monitors (windows/LockTransition.qml)
            LockTransitionState.begin(anchor.screen ? anchor.screen.name : "");
            return ;
        }
        beginClose();
    }

    // Gone right away, without an outro (it already lies under the lock screen then). The wallpaper animation stays
    // paused, lock.sh resumes it after unlocking.
    function dismiss() {
        lockFailsafe.stop();
        LockTransitionState.end();
        handoffTimer.stop();
        lockIn.stop();
        lockBg.opacity = 0;
        lockFg.enter = 0;
        locking = false;
        selectionOn = true;
        intro.stop();
        outro.stop();
        hideTimer.stop();
        disarm();
        closing = false;
        open = false;
        // The visualizer stays off anyway: lock.sh has already locked it (locked)
        DesktopCavaService.menuHold = false;
    }

    // Outro: tiles sink away (outer ones first), the clock glides down, the underline shrinks
    function beginClose() {
        if (!open)
            return ;

        closing = true;
        open = false;
        intro.stop();
        outro.restart();
        hideTimer.restart();
        // Closed without locking -> let the wallpaper paused on opening continue
        WallpaperPickerState.freezeAnimation(false);
        DesktopCavaService.menuHold = false;
    }

    // Enter / click: actions that need confirmation are armed first, a second time = right away
    function trigger(i) {
        if (locking)
            return ;

        const a = actions[i];
        if (!a)
            return ;

        if (!a.confirm || armedIndex === i) {
            runAction(i);
            return ;
        }
        currentIndex = i;
        armedIndex = i;
        armAnim.restart();
    }

    function disarm() {
        armAnim.stop();
        armedIndex = -1;
        armProgress = 0;
    }

    function close() {
        // Do not close while locking: the menu is the starting point of the lock screen intro
        if (locking)
            return ;

        disarm();
        beginClose();
    }

    function move(step) {
        if (armedIndex >= 0)
            return ;

        currentIndex = (currentIndex + step + actions.length) % actions.length;
    }

    // Stays on the monitor + workspace where it was opened
    WindowAnchor {
        id: anchor

        open: powerMenu.open
        // Closed while it stood on another workspace means "bring it here". Through requestOpen like every
        // opening: it takes the desktop image of THIS workspace for the lock screen, holds the visualizer
        // and pauses the wallpaper again (beginClose has just released all three; setting open alone
        // skipped them). The outro of the hidden menu must not show up here first.
        onClosedWhileAway: {
            hideTimer.stop();
            outro.stop();
            powerMenu.closing = false;
            powerMenu.requestOpen();
        }
    }

    WlrLayershell.namespace: "quickshell:powermenu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && anchor.focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1
    screen: anchor.screen
    visible: (open || closing) && anchor.here
    color: "transparent"
    onOpenChanged: {
        if (open) {
            hideTimer.stop();
            outro.stop();
            closing = false;
            disarm();
            // Reset the selection without gliding: the underline stands under tile 1 from the first frame
            selectionBar.snap = true;
            currentIndex = 0;
            selectionBar.snap = false;
            squishAnim.stop();
            selectionBar.squish = 1;
            selectionBar.grow = 0;
            selectionOn = false;
            intro.restart();
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    NumberAnimation {
        id: armAnim

        target: powerMenu
        property: "armProgress"
        from: 0
        to: 1
        duration: powerMenu.armSeconds * 1000
        onFinished: {
            if (powerMenu.armedIndex >= 0)
                powerMenu.runAction(powerMenu.armedIndex);

        }
    }

    Timer {
        interval: 1000
        running: powerMenu.open
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date();
            powerMenu.hoursText = Qt.formatTime(now, "HH");
            powerMenu.minutesText = Qt.formatTime(now, "mm");
            powerMenu.dateText = Qt.formatDate(now, "dddd, MMMM d");
        }
    }

    Process {
        id: shotProc

        onExited: {
            shotFailsafe.stop();
            powerMenu.open = true;
            // Afterwards (the menu is already open) prepare the wallpaper image for the lock screen surface
            if (anchor.screen) {
                // For all monitors: the others freeze along when locking (LockTransition)
                wallProc.command = [Qt.resolvedUrl("../../scripts/lock_walls.sh").toString().replace("file://", ""), powerMenu.frozenVideoMons.join(" ")];
                wallProc.running = true;
            }
        }
    }

    // grim hangs -> open anyway (without an image the lock screen then thaws to the menu)
    Timer {
        id: shotFailsafe

        interval: 400
        onTriggered: {
            shotProc.running = false;
            powerMenu.open = true;
        }
    }

    // Transition to the lock screen: the background crossfades, the elements fall in from the top shortly after the start
    // of the tile outro (the tiles are still visible at the bottom then). Length until the handover.
    readonly property int lockFgDelay: 110
    readonly property int lockFgDuration: 800
    readonly property int lockBgDuration: 700

    ParallelAnimation {
        id: lockIn

        NumberAnimation {
            target: lockBg
            property: "opacity"
            from: 0
            to: 1
            duration: powerMenu.lockBgDuration
            easing.type: Easing.InOutQuad
        }

        SequentialAnimation {
            PropertyAction {
                target: lockFg
                property: "enter"
                value: 0
            }

            PauseAnimation {
                duration: powerMenu.lockFgDelay
            }

            NumberAnimation {
                target: lockFg
                property: "enter"
                to: 1
                duration: powerMenu.lockFgDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.outQuint
            }

        }

    }

    // Prepare the wallpaper image for the lock screen surface already when opening (paused video frame
    // or awww image as PPM, scripts/lock_walls.sh), so it stands right away on a click on Lock
    property string lockWall: ""
    property var frozenVideoMons: []

    Process {
        id: wallProc

        onExited: {
            if (powerMenu.open && anchor.screen)
                powerMenu.lockWall = Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-lock-wall-" + anchor.screen.name;

        }
    }

    // Everything stands -> lock.sh may capture the screen and show the lock screen. Content of the file:
    // this monitor (there the lock screen starts with the elements already in place).
    // Write .tmp first and rename, so lock.sh never reads an empty file.
    Timer {
        id: handoffTimer

        interval: Math.max(powerMenu.lockFgDelay + powerMenu.lockFgDuration, powerMenu.lockBgDuration) + 30
        onTriggered: {
            const f = Quickshell.env("XDG_RUNTIME_DIR") + "/powermenu-handoff";
            Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > \"$2.tmp\" && mv -f \"$2.tmp\" \"$2\"", "sh", anchor.screen ? anchor.screen.name : "", f]);
        }
    }

    // The lock screen did not come (lock.sh hangs/aborted) -> do not leave the menu blocked forever
    Timer {
        id: lockFailsafe

        interval: 8000
        onTriggered: {
            LockTransitionState.end();
            powerMenu.locking = false;
            powerMenu.close();
        }
    }

    // Hyprland: hl.dsp.global("quickshell:toggle_power_menu")
    GlobalShortcut {
        name: "toggle_power_menu"
        description: "Toggle Power Menu"
        onPressed: {
            if (powerMenu.locking)
                return ;

            if (powerMenu.open)
                powerMenu.close();
            else
                powerMenu.requestOpen();
        }
    }

    IpcHandler {
        function toggle() {
            if (powerMenu.locking)
                return ;

            if (powerMenu.open)
                powerMenu.close();
            else
                powerMenu.requestOpen();
        }

        // Not "show": "qs ipc call <target> show" collides with Quickshell's own "qs ipc show"
        // and only prints the help
        function open() {
            powerMenu.requestOpen();
        }

        function hide() {
            powerMenu.close();
        }

        // From lock.sh as soon as the lock screen stands
        function dismiss() {
            powerMenu.dismiss();
        }

        target: "powermenu"
    }

    Item {
        anchors.fill: parent
        focus: powerMenu.open
        Keys.onEscapePressed: {
            if (powerMenu.armedIndex >= 0)
                powerMenu.disarm();
            else
                powerMenu.close();
        }
        Keys.onReturnPressed: powerMenu.trigger(powerMenu.currentIndex)
        Keys.onEnterPressed: powerMenu.trigger(powerMenu.currentIndex)
        Keys.onSpacePressed: powerMenu.trigger(powerMenu.currentIndex)
        Keys.onLeftPressed: powerMenu.move(-1)
        Keys.onRightPressed: powerMenu.move(1)
        Keys.onDigit1Pressed: powerMenu.trigger(0)
        Keys.onDigit2Pressed: powerMenu.trigger(1)
        Keys.onDigit3Pressed: powerMenu.trigger(2)
        Keys.onDigit4Pressed: powerMenu.trigger(3)
    }

    // ---------- Opaque background ----------
    Rectangle {
        id: backdrop

        // No more clicks during the outro
        enabled: !powerMenu.closing
        anchors.fill: parent
        // Semi-transparent: Hyprland blurs the desktop behind it (layer_rule "powermenu-blur",
        // ignore_alpha = 0.3 -> the alpha must be above that)
        color: WalColors.withAlpha(WalColors.color0, 0.5)
        opacity: 0

        // Frozen lock screen background (same component as lock.qml): fades in behind the clock and
        // tiles when locking. Without the Ken Burns breathing, the lock screen starts with exactly this image.
        LockBackdrop {
            id: lockBgObj

            anchors.fill: parent
            opacity: 0
            visible: powerMenu.locking && opacity > 0
            wallpaper: powerMenu.lockWall
            frost: 1
            wake: 0
            drifting: false
        }

        // A click into nothing: cancel the countdown, otherwise close
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (powerMenu.armedIndex >= 0)
                    powerMenu.disarm();
                else
                    powerMenu.close();
            }
        }

        // Soft glow in the accent color behind the dock (gets stronger during the countdown).
        // Own shader instead of RadialGradient: that showed rings on the dark background (banding),
        // windows/shaders/glow.frag runs out without a kink and with dithering.
        ShaderEffect {
            property color tint: powerMenu.armedIndex >= 0 ? WalColors.color1 : WalColors.color4
            property real strength: 0.16

            anchors.centerIn: dock
            // Same extent as the old gradient
            width: Math.max(dock.width * 2.4, 900)
            height: width * 0.75
            // Gone when locking: otherwise it would lie above the lock screen background (lockBg) and the image
            // would not be identical to the lock screen at the handover
            opacity: (0.7 + 0.3 * powerMenu.armProgress) * (1 - lockBg.opacity)
            fragmentShader: Qt.resolvedUrl("../shaders/glow.frag.qsb")
        }

        // ---------- Starry sky (a recurring motif as in the Wi-Fi/Bluetooth picker) ----------
        PowerMenuStars {
            id: starsPart

            menu: powerMenu
        }

        // ---------- Clock ----------
        PowerMenuClock {
            id: clockPart

            menu: powerMenu
        }

        // ---------- Tiles (minimalist, solid) ----------
        PowerMenuDock {
            id: dockPart

            menu: powerMenu
        }

    }

    // Only hide the window when the last outro frame is surely drawn (otherwise a ghost image in the Hyprland fade)
    Timer {
        id: hideTimer

        interval: powerMenu.outroDuration + 60
        onTriggered: powerMenu.closing = false
    }

    ParallelAnimation {
        id: outroObj

        // Locking: gone before the lock screen's own clock falls in (lockFgDelay). With the slow start of
        // the normal closing both clocks stood on top of each other for a few frames.
        NumberAnimation {
            target: clock
            property: "slide"
            to: 24
            duration: powerMenu.locking ? 100 : 200
            easing.type: powerMenu.locking ? Easing.OutQuad : Easing.InCubic
        }

        NumberAnimation {
            target: selectionBar
            property: "grow"
            to: 0
            duration: 140
            easing.type: Easing.InCubic
        }

    }

    // Opening: the background fades in, the clock glides down, the tiles rise from the middle outward.
    // While the last ones settle the selection lights up and its underline is drawn from the middle.
    ParallelAnimation {
        id: introObj

        // Interrupted (closed or locked right away): the selection must not stay hidden
        onRunningChanged: {
            if (!running)
                powerMenu.selectionOn = true;

        }

        NumberAnimation {
            target: backdrop
            property: "opacity"
            from: 0
            to: 1
            duration: 220
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: clock
            property: "slide"
            from: 24
            to: 0
            duration: 420
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: dock
            property: "pop"
            from: 0
            to: 1
            duration: 200
            easing.type: Easing.OutCubic
        }

        SequentialAnimation {
            PauseAnimation {
                duration: powerMenu.selectionDelay
            }

            ScriptAction {
                script: powerMenu.selectionOn = true
            }

            // A touch past its width and back (the curve overshoots by a few percent): drawn, not grown
            NumberAnimation {
                target: selectionBar
                property: "grow"
                from: 0
                to: 1
                duration: 440
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.expressiveDefaultSpatial
            }

        }

    }

    // Lock screen elements (same component as lock.qml), fall in from the top when locking
    LockForeground {
        id: lockFg

        anchors.fill: parent
        enter: 0
        visible: powerMenu.locking && enter > 0
        primary: !!anchor.screen && anchor.screen.name === MachineConfig.activeBarScreen(Quickshell.screens).name
    }

    // Weather and battery fall in with them: the lock screen shows them from its first frame, so without
    // them here they appeared a second after the date (when the real lock screen took over)
    Loader {
        anchors.fill: parent
        active: lockFg.primary
        visible: lockFg.visible

        sourceComponent: LockExtras {
            enter: lockFg.enter
            notifications: false
        }

    }

}
