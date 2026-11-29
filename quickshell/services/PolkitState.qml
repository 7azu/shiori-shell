pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit

// Password prompt of the shell (polkit agent): when an app asks for administrator rights (pkexec,
// GParted, mounting a disk ...), windows/polkit/PolkitDialog shows the question in the look of the shell
// instead of hyprpolkitagent's own window.
//
// Only one agent can answer in a session, so the shell first hands hyprpolkitagent over to a small
// watcher (scripts/polkit_agent.sh takeover) and registers afterwards. When the shell ends, the
// watcher starts hyprpolkitagent again. Setting "polkit.ownDialog" false = hyprpolkitagent answers.
//
// The flow of one request (AuthFlow of Quickshell.Services.Polkit): message, inputPrompt,
// responseVisible (echo the input or not), supplementaryMessage, submit(), cancelAuthenticationRequest(),
// signals authenticationSucceeded / authenticationFailed.
Singleton {
    id: root

    readonly property bool enabled: Settings.get("polkit.ownDialog") !== false
    // The handover is done and the agent may register
    property bool handedOver: false
    readonly property var agent: agentLoader.item
    readonly property bool registered: !!agent && agent.isRegistered
    readonly property var flow: agent ? agent.flow : null
    // A request is being shown; stays true a moment after success, for the confirmation
    readonly property bool showing: (flow !== null && !flow.isCompleted) || holdTimer.running
    // Waiting for polkit's answer after the password was sent
    property bool checking: false
    // Wrong password: counts up, so the dialog can shake on every failure
    property int failures: 0
    property bool succeeded: false
    property int registerTries: 0

    // ---- What the dialog reads (same names as in AskpassState, the dialog shows either) ----
    readonly property string mode: "password"
    readonly property string title: "Authentication required"
    readonly property string successTitle: "Unlocked"
    readonly property string allowLabel: "Unlock"
    readonly property string cancelLabel: "Cancel"
    // The texts keep their last values when the request ends (flow -> null), so the card does not lose
    // its message (and height) during the confirmation and while it closes
    property string message: ""
    property string inputPrompt: "Password"
    property bool echo: false
    // Name of the account whose password is asked (usually your own)
    property string who: ""
    readonly property string footnote: who !== "" ? "AS " + who.toUpperCase() : ""
    readonly property string errorMessage: flow && flow.supplementaryIsError && flow.supplementaryMessage ? String(flow.supplementaryMessage) : ""
    // PAM's notes for this request, e.g. "The account is locked due to 3 failed logins." and
    // "(4 minutes left to unlock)" from pam_faillock. Without them a locked account looked like a
    // wrong password. Collected per attempt: the notes after a new question start a new list.
    property string notice: ""
    property bool noticeRenew: false

    Binding on message {
        when: root.flow !== null
        value: String(root.flow ? root.flow.message || "" : "")
        restoreMode: Binding.RestoreNone
    }

    Binding on inputPrompt {
        when: root.flow !== null
        value: {
            const p = root.flow ? String(root.flow.inputPrompt || "").trim().replace(/:$/, "") : "";
            return p !== "" ? p : "Password";
        }
        restoreMode: Binding.RestoreNone
    }

    Binding on echo {
        when: root.flow !== null
        value: !!root.flow && root.flow.responseVisible
        restoreMode: Binding.RestoreNone
    }

    Binding on who {
        when: root.flow !== null
        value: {
            const id = root.flow ? root.flow.selectedIdentity : null;
            return id ? String(id.displayName || id.name || "") : "";
        }
        restoreMode: Binding.RestoreNone
    }

    function submit(text) {
        if (!flow || checking || !flow.isResponseRequired)
            return ;

        checking = true;
        flow.submit(text);
    }

    function cancel() {
        if (flow && !flow.isCompleted)
            flow.cancelAuthenticationRequest();

    }

    onEnabledChanged: {
        if (enabled) {
            registerTries = 0;
            takeover.running = true;
        } else {
            handedOver = false;
            release.running = true;
        }
    }
    Component.onCompleted: {
        if (enabled)
            takeover.running = true;

    }

    // A new request starts fresh
    onFlowChanged: {
        checking = false;
        notice = "";
        noticeRenew = false;
        if (flow) {
            succeeded = false;
            failures = 0;
        }
    }

    Process {
        id: takeover

        command: [Qt.resolvedUrl("../scripts/polkit_agent.sh").toString().replace("file://", ""), "takeover"]
        onExited: root.handedOver = true
    }

    Process {
        id: release

        command: [Qt.resolvedUrl("../scripts/polkit_agent.sh").toString().replace("file://", ""), "release"]
    }

    LazyLoader {
        id: agentLoader

        active: root.enabled && root.handedOver

        PolkitAgent {
        }

    }

    // The old agent may need a moment to let go: if registering fails, try again a few times
    // Not registered: another agent answers. On a fresh login hyprpolkitagent can start a moment after
    // the handover (graphical-session.target pulls it in, measured ~1 s late), so hand over again
    // (stops it) and register anew; a few tries.
    Timer {
        interval: 1500
        running: root.enabled && root.handedOver && !!root.agent && !root.agent.isRegistered && root.registerTries < 5
        onTriggered: {
            root.registerTries++;
            root.handedOver = false;
            takeover.running = true;
        }
    }

    Connections {
        function onAuthenticationFailed() {
            root.checking = false;
            root.failures++;
        }

        function onAuthenticationSucceeded() {
            root.checking = false;
            root.succeeded = true;
            holdTimer.restart();
        }

        function onIsResponseRequiredChanged() {
            // A new question (after a wrong password polkit asks again)
            if (root.flow && root.flow.isResponseRequired) {
                root.checking = false;
                // The next notes belong to the next attempt
                root.noticeRenew = true;
            }
        }

        function onSupplementaryMessageChanged() {
            const msg = root.flow ? String(root.flow.supplementaryMessage || "").trim() : "";
            if (msg === "" || root.flow.supplementaryIsError)
                return ;

            if (root.noticeRenew) {
                root.notice = "";
                root.noticeRenew = false;
            }
            root.notice = root.notice === "" ? msg : root.notice + " " + msg;
        }

        target: root.flow
        ignoreUnknownSignals: true
    }

    // Keeps the dialog on screen for the confirmation after a correct password
    Timer {
        id: holdTimer

        interval: 1100
    }

    IpcHandler {
        // qs ipc call polkit state -> registered / waiting / off
        function state(): string {
            if (!root.enabled)
                return "off";

            return root.registered ? "registered" : "waiting";
        }

        target: "polkit"
    }

}
