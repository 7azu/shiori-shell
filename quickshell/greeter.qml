import "./lock"
import "./services"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Login screen as its OWN qs instance, started by greetd as the user "greeter" (greeter/session.sh ->
// Hyprland with greeter/hyprland.lua -> greeter/run.sh). It is the lock screen with another backend:
// services/GreeterState hands the password to greetd and starts the chosen session.
// Set up with greeter/setup.sh. To look at it without greetd: `qs -p greeter.qml` (any password closes it).
ShellRoot {
    id: shell

    // Hand-over to the session: this Hyprland ends, the one of the session starts, and in between the
    // bare console shows for a moment (black, nothing to be done about that). So the screen fades to black
    // first: one calm transition instead of wallpaper - black - wallpaper.
    property real blackout: 0

    // The files belong to root and never change while the screen is up
    settings.watchFiles: false

    Connections {
        function onUnlocked() {
            blackoutAnim.start();
        }

        target: LockState
    }

    SequentialAnimation {
        id: blackoutAnim

        // first the login starts to fade away (LockSurface)
        PauseAnimation {
            duration: 100
        }

        // done a moment before GreeterState starts the session
        NumberAnimation {
            target: shell
            property: "blackout"
            to: 1
            duration: GreeterState.handoverMs - 180
            easing.type: Easing.InOutQuad
        }

    }

    // Still image of the wallpaper of whoever logged in last (greeter/sync.sh copies it, session.sh links it)
    FileView {
        id: walFile

        path: Quickshell.env("HOME") + "/.cache/wal/wal"
        blockLoading: true
        printErrors: false
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: WalColors.color0
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "shiori-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            LockSurface {
                anchors.fill: parent
                wallpaper: walFile.text().trim()
                primary: win.screen && win.screen.name === MachineConfig.activeBarScreen(Quickshell.screens).name
                badge: GreeterState.sessionName.toUpperCase()
                // nf-md-monitor
                badgeGlyph: "󰍹"
                badgeClickable: GreeterState.sessions.length > 1
                hint: "ENTER  log in     ESC  clear" + (GreeterState.users.length > 1 ? "     TAB  account" : "")
                thawOnUnlock: false
                extras: false
                onBadgeClicked: GreeterState.cycleSession()
            }

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: shell.blackout
                visible: opacity > 0
            }

        }

    }

    // The screen is up: tell session.sh, which otherwise falls back to the text login after two failed starts
    Timer {
        interval: 1500
        running: GreeterState.runDir !== ""
        onTriggered: Quickshell.execDetached(["touch", GreeterState.runDir + "/ok"])
    }

}
