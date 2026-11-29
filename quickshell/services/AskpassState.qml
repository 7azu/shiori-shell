pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// SSH asks for a passphrase in the shell's password dialog (windows/polkit/PolkitDialog), the same card
// as for polkit. ssh / ssh-add / git start $SSH_ASKPASS (hypr/scripts/ssh-askpass), which hands the
// question to scripts/askpass.py; that connects to the socket below, sends one JSON line and waits for
// the answer line. Without the shell (socket missing) ssh-askpass falls back to pinentry-qt.
//
// Request:  {"prompt": "...", "kind": "" | "confirm" | "none", "app": "git"}
//   kind = $SSH_ASKPASS_PROMPT: "" asks for text, "confirm" is a yes/no question (ssh-add -c),
//   "none" only informs (touch your security key) and ssh ends it itself.
// Answer:   {"ok": true, "text": "..."} or {"ok": false} (cancelled)
//
// ssh gives no feedback whether the passphrase was right. It just asks again when it was wrong, so
// after an answer the dialog waits a moment (`checking`): a new question in that time = wrong, none =
// right (the dialog confirms and closes).
//
// Shares the setting "polkit.ownDialog" with the polkit dialog (Desktop -> Password prompt): off =
// pinentry-qt asks. Same interface as PolkitState, so the dialog can show either.
Singleton {
    id: root

    readonly property bool enabled: Settings.get("polkit.ownDialog") !== false
    // A test instance sets SHIORI_ASKPASS_SOCKET, so it never takes the real socket away
    readonly property string socketPath: Quickshell.env("SHIORI_ASKPASS_SOCKET") || ((Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/shiori-askpass.sock")
    // Waiting questions: {socket, prompt, kind, app}
    property var queue: []
    // The question that waits for an answer right now (null while checking and afterwards)
    property var current: null
    // What the card shows; stays after the answer, so the texts do not vanish while it closes
    property var shown: null
    property bool checking: false
    property int failures: 0
    property bool succeeded: false
    // After an answer: waiting whether ssh asks again, then the confirmation. Own flags (set in a fixed
    // order) instead of the timers' `running`: `showing` must never drop to false for a moment in
    // between, or the card would start to close and pop up again.
    property bool waiting: false
    property bool holding: false
    readonly property bool showing: current !== null || waiting || holding

    // ---- What the dialog reads (same names as in PolkitState) ----
    readonly property string mode: shown ? shown.mode : "password"
    readonly property string title: shown ? shown.title : ""
    readonly property string successTitle: "Unlocked"
    readonly property string message: shown ? shown.message : ""
    readonly property string inputPrompt: shown ? shown.inputPrompt : "Passphrase"
    readonly property bool echo: !!shown && shown.echo
    readonly property string footnote: shown ? shown.footnote : ""
    readonly property string errorMessage: ""
    readonly property string notice: ""
    readonly property string allowLabel: shown && shown.mode === "confirm" ? "Allow" : "Unlock"
    readonly property string cancelLabel: shown && shown.mode === "confirm" ? "Deny" : (shown && shown.mode === "notice" ? "Dismiss" : "Cancel")

    function submit(text) {
        if (!current || checking)
            return ;

        const req = current;
        if (req.mode === "confirm") {
            // Host key question: ssh wants the word; ssh-add -c: exit 0 is enough
            reply(req, {
                "ok": true,
                "text": req.yesWord
            });
            advance();
            return ;
        }
        if (req.mode === "notice")
            return cancel();

        reply(req, {
            "ok": true,
            "text": String(text)
        });
        waiting = true;
        checking = true;
        current = null;
        waitTimer.restart();
    }

    function cancel() {
        if (!current)
            return ;

        const req = current;
        reply(req, req.mode === "confirm" && req.noWord !== "" ? {
            "ok": true,
            "text": req.noWord
        } : {
            "ok": false
        });
        checking = false;
        advance();
    }

    function reply(req, answer) {
        if (!req.socket || !req.socket.connected)
            return ;

        req.socket.write(JSON.stringify(answer) + "\n");
        req.socket.flush();
    }

    // This question is done: the card closes. A waiting question comes after a short gap, so it opens
    // as a fresh card (and not inside the old one, with its stars and lit ring).
    function advance() {
        current = null;
        if (queue.length > 0)
            gapTimer.restart();

    }

    function next() {
        if (queue.length === 0 || current !== null || waiting || holding)
            return ;

        const q = queue.slice();
        const req = q.shift();
        queue = q;
        failures = req.retry ? 1 : 0;
        succeeded = false;
        checking = false;
        show(req);
    }

    function show(req) {
        shown = req;
        current = req;
    }

    function arrived(socket, line) {
        let data;
        try {
            data = JSON.parse(line);
        } catch (e) {
            socket.write(JSON.stringify({
                "ok": false
            }) + "\n");
            socket.flush();
            return ;
        }
        const req = describe(String(data.prompt || ""), String(data.kind || ""), String(data.app || ""));
        req.socket = socket;
        if (current !== null || holding || gapTimer.running) {
            // Another ssh asks while this one is open (or confirms): after it
            queue = queue.concat([req]);
            return ;
        }
        if (waiting) {
            // ssh asks again right after the answer: it was wrong. Show it first, then end the wait.
            waitTimer.stop();
            failures++;
            show(req);
            waiting = false;
            checking = false;
            return ;
        }
        failures = req.retry ? 1 : 0;
        succeeded = false;
        checking = false;
        show(req);
    }

    // The client went away (ssh ended it, or it was killed) before it got an answer
    function dropped(socket) {
        if (current && current.socket === socket) {
            checking = false;
            advance();
        } else {
            queue = queue.filter((r) => {
                return r.socket !== socket;
            });
        }
    }

    function tilde(path) {
        const home = Quickshell.env("HOME") || "";
        return home !== "" && path.indexOf(home + "/") === 0 ? "~" + path.slice(home.length) : path;
    }

    // Turns ssh's prompt into title, text and kind of input
    function describe(prompt, kind, app) {
        const p = prompt.trim();
        const who = app !== "" ? app : "ssh";
        const req = {
            "mode": "password",
            "title": "Authentication required",
            "message": p,
            "inputPrompt": "Password",
            "echo": false,
            "footnote": "",
            "retry": false,
            "yesWord": "yes",
            "noWord": ""
        };
        if (kind === "confirm") {
            req.mode = "confirm";
            req.title = "Confirm";
            return req;
        }
        if (kind === "none") {
            req.mode = "notice";
            req.title = "Security key";
            return req;
        }
        // First connection to a host: "Are you sure you want to continue connecting (yes/no/[fingerprint])?"
        if (/\(yes\/no(\/\[fingerprint\])?\)\?$/.test(p)) {
            req.mode = "confirm";
            req.title = "Unknown host";
            req.noWord = "no";
            return req;
        }
        let m = p.match(/^(Bad passphrase, try again for|Enter passphrase for)( key)? '?(.+?)'?( \(.*\))?:$/);
        if (m) {
            const path = m[3];
            req.title = "Unlock SSH key";
            req.message = who + " wants to use the key " + tilde(path) + ".";
            req.inputPrompt = "Passphrase";
            req.footnote = "SSH KEY " + path.split("/").pop().toUpperCase();
            req.retry = m[1].indexOf("Bad") === 0;
            return req;
        }
        m = p.match(/^(\S+)'s password:$/);
        if (m) {
            req.title = "SSH login";
            req.message = who + " wants to log in to " + m[1] + ".";
            req.footnote = "AS " + m[1].split("@")[0].toUpperCase();
            return req;
        }
        // git over https
        m = p.match(/^(Username|Password) for '(.+)':$/);
        if (m) {
            req.title = "Sign in";
            req.message = who + " wants to sign in to " + m[2].replace(/^https?:\/\//, "").replace(/^[^@\/]+@/, "") + ".";
            req.inputPrompt = m[1];
            req.echo = m[1] === "Username";
            return req;
        }
        m = p.match(/^Enter PIN for (.+?):?$/);
        if (m) {
            req.title = "Security key";
            req.message = who + " wants to use " + m[1] + ".";
            req.inputPrompt = "PIN";
            return req;
        }
        // Anything else: the prompt itself as the question
        const short = p.replace(/:$/, "");
        if (short.length <= 28) {
            req.message = who + " asks for an answer.";
            req.inputPrompt = short;
        }
        return req;
    }

    // After an answer: does ssh ask again? (then it was wrong)
    Timer {
        id: waitTimer

        interval: 700
        onTriggered: {
            root.holding = true;
            root.waiting = false;
            root.checking = false;
            root.succeeded = true;
            holdTimer.restart();
        }
    }

    // Keeps the card for the confirmation, like PolkitState
    Timer {
        id: holdTimer

        interval: 900
        onTriggered: {
            root.holding = false;
            if (root.queue.length > 0)
                gapTimer.restart();

        }
    }

    // Between two questions: long enough for the card to evaporate (common/Evaporate, 280 ms)
    Timer {
        id: gapTimer

        interval: 400
        onTriggered: root.next()
    }

    SocketServer {
        active: root.enabled
        path: root.socketPath

        handler: Socket {
            id: client

            onConnectedChanged: {
                if (!connected)
                    root.dropped(client);

            }

            parser: SplitParser {
                onRead: (line) => {
                    return root.arrived(client, line);
                }
            }

        }

    }

}
