import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
pragma Singleton

// Logic of the login screen (greeter.qml, its own qs instance, started by greetd as the user "greeter").
// The screen itself is the lock screen (lock/LockSurface): this service plugs into LockState as its
// backend, so a password goes to greetd instead of PAM, and "unlocking" starts the session.
// Accounts and sessions come from greeter/list.sh. Without greetd (started by hand to look at it) every
// password is accepted and the screen just closes.
Singleton {
    id: root

    // [{ name, shell }]
    property var users: []
    property int userIndex: 0
    // [{ id, name, exec, desktops }] from /usr/share/wayland-sessions
    property var sessions: []
    property int sessionIndex: 0
    readonly property var user: users[userIndex] || null
    readonly property var session: sessions[sessionIndex] || null
    readonly property string sessionName: session ? session.name : "No session"
    // Started by hand, outside greetd: nothing is checked or started
    readonly property bool demo: !Greetd.available
    // Per account: wallpaper, colors and picture, copied there by greeter/sync.sh (the login screen cannot
    // read the home folders)
    readonly property string dataDir: Quickshell.env("SHIORI_GREETER_DATA") || "/var/lib/shiori-greeter"
    // Owned by "greeter": who logged in last
    readonly property string stateDir: Quickshell.env("SHIORI_GREETER_STATE") || ""
    readonly property string runDir: Quickshell.env("SHIORI_GREETER_RUN") || ""
    readonly property var loginShells: ["bash", "zsh", "fish", "sh", "dash", "ksh"]
    // From the accepted password to the start of the session: greeter.qml fades to black in this time
    readonly property int handoverMs: 700

    // LockState.backend: called by LockState.submit() with the password in LockState.buffer
    function start() {
        if (!user) {
            LockState.fail("No account to log in to");
            return ;
        }
        if (!session) {
            LockState.fail("No session installed (/usr/share/wayland-sessions)");
            return ;
        }
        if (demo) {
            demoTimer.start();
            return ;
        }
        Greetd.createSession(user.name);
    }

    function cycleUser(step) {
        if (users.length < 2 || LockState.checking || LockState.unlocking)
            return ;

        userIndex = (userIndex + step + users.length) % users.length;
        LockState.buffer = "";
        LockState.message = "";
        LockState.poke();
    }

    function cycleSession() {
        if (sessions.length < 2 || LockState.checking || LockState.unlocking)
            return ;

        sessionIndex = (sessionIndex + 1) % sessions.length;
    }

    function quote(text) {
        return "'" + text.replace(/'/g, "'\\''") + "'";
    }

    // greetd joins the list with spaces and hands it to `sh -c` (after sourcing /etc/profile and
    // ~/.profile), so this is ONE command line, quoted here.
    // The session runs through the login shell of the account, as after a login on the console: PATH and
    // the like from ~/.bash_profile or ~/.zprofile apply. stdin is not a terminal, so a line there that
    // starts Hyprland on tty1 (install.sh writes one) stays quiet and the chosen session starts.
    // The output is dropped: under greetd it would land on the console, and what Hyprland prints while
    // starting (its logo, debug lines) flashed up between the login screen and the desktop. The line
    // in the profile drops it too, and Hyprland keeps its own log in $XDG_RUNTIME_DIR/hypr.
    function launchCommand() {
        const shell = user.shell;
        const quiet = " </dev/null >/dev/null 2>&1";
        if (loginShells.indexOf(shell.split("/").pop()) < 0)
            return [session.exec + quiet];

        return [quote(shell) + " -l -c " + quote("exec " + session.exec) + quiet];
    }

    function launch() {
        if (stateDir !== "")
            lastFile.setText(user.name + "\n" + session.id + "\n");

        if (demo) {
            console.log("demo: would start", JSON.stringify(launchCommand()));
            Qt.quit();
            return ;
        }
        const desktops = session.desktops;
        const env = ["XDG_SESSION_TYPE=wayland"];
        if (desktops.length > 0) {
            env.push("XDG_CURRENT_DESKTOP=" + desktops.join(":"));
            env.push("XDG_SESSION_DESKTOP=" + desktops[0]);
        }
        Greetd.launch(launchCommand(), env, true);
    }

    function parseList(text) {
        const us = [], ss = [];
        let lastUser = "", lastSession = "";
        text.split("\n").forEach((line) => {
            const f = line.split("\t");
            if (f[0] === "user")
                us.push({
                "name": f[1],
                "shell": f[2] || "/bin/sh"
            });
            else if (f[0] === "session")
                ss.push({
                "id": f[1],
                "name": f[2],
                "exec": f[3],
                "desktops": (f[4] || "").split(";").filter((d) => {
                    return d !== "";
                })
            });
            else if (f[0] === "last") {
                lastUser = f[1] || "";
                lastSession = f[2] || "";
            }
        });
        users = us;
        sessions = ss;
        userIndex = Math.max(0, us.findIndex((u) => {
            return u.name === lastUser;
        }));
        // Without an earlier choice: plain Hyprland, which is what shiori-shell is made for
        let si = ss.findIndex((s) => {
            return s.id === lastSession;
        });
        if (si < 0)
            si = ss.findIndex((s) => {
            return s.id === "hyprland";
        });

        sessionIndex = Math.max(0, si);
    }

    Component.onCompleted: {
        LockState.backend = root;
        // the login screen starts with the input open, there is nothing else to do on it
        LockState.poke();
    }

    Binding {
        target: LockState
        property: "userName"
        value: root.user ? root.user.name : ""
    }

    Binding {
        target: LockState
        property: "facePath"
        value: root.user ? root.dataDir + "/" + root.user.name + "/face" : ""
    }

    Binding {
        target: LockState
        property: "canSwitchUser"
        value: root.users.length > 1
    }

    Connections {
        function onSwitchUser(step) {
            root.cycleUser(step);
        }

        // Once the screen has faded to black (greeter.qml) -> hand over to the session
        function onUnlocked() {
            launchTimer.start();
        }

        target: LockState
    }

    Connections {
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                Greetd.respond(LockState.buffer);
                return ;
            }
            // Notes from PAM (e.g. faillock: "account locked"); Quickshell acknowledges them itself
            if (message !== "") {
                LockState.message = message.trim();
                LockState.messageIsError = error;
            }
        }

        function onAuthFailure(message) {
            // A note from PAM shown just before (faillock) says more than the general text
            const pamMsg = LockState.messageIsError && LockState.message !== "" ? LockState.message : "";
            LockState.fail(pamMsg !== "" ? pamMsg : "Wrong password");
        }

        function onReadyToLaunch() {
            LockState.succeed();
        }

        function onError(error) {
            // After a wrong password Quickshell cancels the session, and greetd answers that with an error
            // of its own ("unable to send message"): only an error while we wait for an answer counts
            if (LockState.checking)
                LockState.fail("Login error: " + error);
            else
                console.log("greetd:", error);
        }

        target: Greetd
    }

    Timer {
        id: launchTimer

        interval: root.handoverMs
        onTriggered: root.launch()
    }

    Timer {
        id: demoTimer

        interval: 700
        onTriggered: LockState.succeed()
    }

    Process {
        command: [Qt.resolvedUrl("../greeter/list.sh").toString().replace("file://", ""), root.stateDir]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.parseList(text)
        }

    }

    FileView {
        id: lastFile

        path: root.stateDir !== "" ? root.stateDir + "/last" : ""
        blockWrites: true
        printErrors: false
    }

}
