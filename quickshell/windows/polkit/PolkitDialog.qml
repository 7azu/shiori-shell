import "../../common"
import "../../services"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Password prompt of the shell: a small card in the middle of the focused monitor over a dimmed,
// blurred background, like the settings window: the card on "quickshell:polkit-card", dimming + blur in
// the backdrop "quickshell:polkit" below (common/ModalBackdrop, blur rule in hypr/modules/windows.lua).
// Opens and closes like the settings window: rises with a small spring bounce, on closing the card
// evaporates (common/Evaporate) while the backdrop fades. Enter sends, Esc cancels.
//
// Two sources with the same interface (`auth`): services/PolkitState (apps that want administrator
// rights) and services/AskpassState (ssh / git ask for a passphrase). Whichever asks first is shown;
// the other one waits until the card has closed. AskpassState also has yes/no questions (mode
// "confirm": no field, Deny / Allow) and notes (mode "notice": only Dismiss).
//
// The look follows the visual language of the shell (star = done, orbiting dot = busy):
// - the lock sits in a ring of fine dots; a bright head runs around it like a comet, slowly while
//   waiting for the password, fast while polkit checks
// - every typed character becomes a small star that pops into a row instead of a bullet
// - wrong password: the ring flashes red, the stars fall and fade, the card shakes
// - right password: the stars rise into the lock, the ring lights up all the way round, the lock
//   opens and the star fires on it
PanelWindow {
    id: win

    // ==== Bridges: the id that lives in a part (polkit/*.qml) under its old name, and the core ids the
    // parts need (kick, ring) under new names ====
    readonly property var field: fieldBoxPart.input
    readonly property var kickAnim: kick
    readonly property var ringItem: ring

    // The source of the question shown (PolkitState or AskpassState); changes only while the card is away
    property var auth: PolkitState
    readonly property bool asking: auth.mode === "password"
    // Opening like the settings window: reveal 0 -> 1 (slide up, fade, 95 -> 100 %), pop = spring scale
    // on top that overshoots briefly
    property real reveal: 0
    property real pop: 1
    // Own clock for the ring, which draws itself while the card arrives (see part()). Everything else
    // is there with the card at once, like in the settings window: parts that faded in one after another
    // left an empty card for a moment and made the opening feel slow.
    property real intro: 1
    // Small swell of the card on success
    property real swell: 0
    // The question is shown, a moment after it came (see `arrival`)
    property bool due: false
    // The monitor that had the focus when the request came; it stays there
    property string screenName: ""
    readonly property string prompt: auth.inputPrompt
    readonly property string errorText: {
        // Quiet while the answer is checked and after success
        if (auth.checking || auth.succeeded)
            return "";

        if (auth.errorMessage !== "")
            return auth.errorMessage;

        return auth.failures > 0 ? (auth === AskpassState ? "Wrong passphrase. Try again." : "Wrong password. Try again.") : "";
    }
    readonly property bool echo: auth.echo
    // Stars that were sent: shown while polkit checks and while they fall or rise afterwards
    property int sentCount: 0
    // 0..1: the sent stars fall away (wrong) or rise into the lock (right)
    property real fall: 0
    property real rise: 0
    // Brightness kick of the lock and ring on every key press
    property real keyKick: 0
    readonly property color tone: win.auth.failures > 0 && !win.auth.succeeded && !win.auth.checking ? Theme.bad : Theme.accent

    function send() {
        if (auth.checking || auth.succeeded)
            return ;

        // Yes/no question: Enter or the button allows
        if (!asking) {
            auth.submit("");
            return ;
        }
        if (field.text === "")
            return ;

        sentCount = Math.min(field.text.length, 24);
        fall = 0;
        rise = 0;
        auth.submit(field.text);
        field.text = "";
    }

    // Part of the ring's drawing: starts at `from` (0..1 of intro), takes 0.5 of it
    function part(from) {
        const k = Math.max(0, Math.min(1, (intro - from) / 0.5));
        return 1 - Math.pow(1 - k, 3);
    }

    function snapTexts() {
        titleText.snap();
        footText.snap();
    }

    // Shows whichever source asks; never switches while the card is there (also not while it closes)
    function pickAuth() {
        if (ev.held)
            return ;

        const next = PolkitState.showing ? PolkitState : (AskpassState.showing ? AskpassState : null);
        if (!next)
            return ;

        screenName = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        auth = next;
    }

    screen: Quickshell.screens.find((s) => {
        return s.name === win.screenName;
    }) || Quickshell.screens[0]
    visible: ev.held
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:polkit-card"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: visible && !ev.closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        item: card
    }
    onVisibleChanged: {
        opening.stop();
        if (visible)
            win.playOpening();

    }

    function playOpening() {
        reveal = 0;
        pop = 0.88;
        intro = 0;
        swell = 0;
        swellAnim.stop();
        sentCount = 0;
        fall = 0;
        rise = 0;
        // What the last request left behind: after a right password the ring stayed lit and the star
        // stood on the lock, and the next request of the session opened like that
        riseAnim.stop();
        fallAnim.stop();
        ring.reset();
        star.reset();
        opening.restart();
        // The texts already changed to the new question (the source may have switched just now); a new
        // card shows them at once instead of blending over from the last one
        snapTexts();
        Qt.callLater(snapTexts);
        field.text = "";
        // Yes/no questions have no field: the keys go to busyKeys (Enter allows, Esc denies)
        if (asking)
            field.forceActiveFocus();
        else
            busyKeys.forceActiveFocus();
    }

    // The card comes 180 ms after the question. A command typed in a terminal (pkexec, ssh-add) asks
    // at once, while its Enter is still held; around the release the whole shell stood still for
    // ~60 ms, right in the middle of the opening (measured; not with `sleep 1;` before the command,
    // not with the field or the keyboard out of the game, not without a key). Waiting puts that
    // moment before the card, where nothing moves yet.
    Timer {
        id: arrival

        interval: 180
        onTriggered: win.due = win.auth.showing
    }

    Connections {
        function onShowingChanged() {
            if (!win.auth.showing)
                win.due = false;
            else if (!win.due)
                arrival.restart();
        }

        target: win.auth
    }

    // A switch to the other source happens while it already asks: its showingChanged is already past
    onAuthChanged: {
        due = false;
        if (auth.showing)
            arrival.restart();

    }

    Evaporate {
        id: ev

        window: win
        open: win.auth.showing && win.due
        // A new request while the last one evaporates: start over
        onReopened: win.playOpening()
        // Gone: the other source may have been waiting
        onHeldChanged: {
            if (!held)
                win.pickAuth();

        }
    }

    Connections {
        function onShowingChanged() {
            win.pickAuth();
        }

        target: PolkitState
    }

    Connections {
        function onShowingChanged() {
            win.pickAuth();
        }

        target: AskpassState
    }

    // While the answer is checked, the field is disabled and has lost the keyboard, so its Esc never
    // came. This item holds the keyboard for that time and hands it back when the field is usable
    // again. It also takes the keys of a yes/no question (no field there).
    Item {
        id: busyKeys

        Keys.onEscapePressed: win.auth.cancel()
        Keys.onReturnPressed: {
            if (!win.asking)
                win.send();

        }
        Keys.onEnterPressed: {
            if (!win.asking)
                win.send();

        }

        Connections {
            function onCheckingChanged() {
                if (win.auth.checking) {
                    busyKeys.forceActiveFocus();
                    return ;
                }
                // Later: the field is only enabled again once its own binding has run
                Qt.callLater(() => {
                    if (!win.auth.checking && !win.auth.succeeded && win.asking)
                        win.field.forceActiveFocus();

                });
            }

            target: win.auth
        }

    }

    Connections {
        function onFailuresChanged() {
            if (win.auth.failures > 0) {
                shake.restart();
                fallAnim.restart();
                ring.flash();
            }
        }

        function onSucceededChanged() {
            if (win.auth.succeeded) {
                riseAnim.restart();
                ring.complete();
                swellAnim.restart();
            }
        }

        target: win.auth
    }

    // Same opening as the settings window (settings/SettingsWindow)
    ParallelAnimation {
        id: opening

        NumberAnimation {
            target: win
            property: "reveal"
            from: 0
            to: 1
            duration: Appearance.anim.durations.slow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.outQuint
        }

        NumberAnimation {
            target: win
            property: "pop"
            from: 0.88
            to: 1
            duration: Appearance.anim.durations.spring
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.spring
        }

        NumberAnimation {
            target: win
            property: "intro"
            from: 0
            to: 1
            duration: 600
        }

    }

    NumberAnimation {
        id: swellAnim

        target: win
        property: "swell"
        from: 0
        to: 1
        duration: 300
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: fallAnim

        NumberAnimation {
            target: win
            property: "fall"
            from: 0
            to: 1
            duration: 520
            easing.type: Easing.InCubic
        }

        ScriptAction {
            script: {
                win.sentCount = 0;
                win.fall = 0;
            }
        }

    }

    SequentialAnimation {
        id: riseAnim

        NumberAnimation {
            target: win
            property: "rise"
            from: 0
            to: 1
            duration: 420
            easing.type: Easing.InCubic
        }

        ScriptAction {
            script: star.play()
        }

    }

    NumberAnimation {
        id: kick

        target: win
        property: "keyKick"
        from: 1
        to: 0
        duration: 420
        easing.type: Easing.OutCubic
    }

    // As in the pickers: alpha via ignore_alpha on the whole screen, so Hyprland blurs the background
    // outside the card too. A click next to the card does nothing (it is caught here): a password
    // question should not vanish by accident.
    // The dimming fades in with Hyprland's layer animation (like the settings window); changing its
    // color every frame would redraw the whole blurred screen on every frame of the opening.
    ModalBackdrop {
        screen: win.screen
        name: "quickshell:polkit"
        shown: win.auth.showing && win.due
        dim: WalColors.withAlpha(WalColors.color0, 0.45)
    }

    Item {
        id: card

        property real shakeX: 0

        anchors.centerIn: parent
        anchors.verticalCenterOffset: Theme.px(20) * (1 - win.reveal)
        width: Theme.px(392)
        height: body.implicitHeight + Theme.px(60)
        // No Behavior here: these values change every frame of the opening and closing, and a
        // Behavior would restart on each of them (the card lagged behind and moved unevenly)
        scale: (0.95 + 0.05 * win.reveal) * win.pop * ev.scale * (1 + 0.012 * win.swell)
        opacity: win.reveal * ev.opacity
        enabled: !ev.closing
        layer.enabled: ev.closing

        transform: Translate {
            x: card.shakeX
        }

        layer.effect: MultiEffect {
            autoPaddingEnabled: true
            blurEnabled: true
            blur: ev.blur
            blurMax: 64
            blurMultiplier: 0.6
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusXL
            color: WalColors.color0
            border.width: 1
            border.color: Theme.glass
        }

        PolkitGlow {
            dialog: win
        }

        Column {
            id: body

            x: Theme.px(30)
            y: Theme.px(30)
            width: parent.width - 2 * x
            spacing: 0

            // ---- The lock in its ring ----
            Item {
                id: emblem

                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(84)
                height: Theme.px(84)

                Ring {
                    id: ring

                    dialog: win
                    anchors.fill: parent
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.px(46)
                    height: width
                    radius: width / 2
                    color: Theme.tint(win.tone, 0.13 + 0.07 * win.keyKick)

                    Behavior on color {
                        ColorAnimation {
                            duration: 260
                        }

                    }

                }

                Text {
                    id: lockGlyph

                    property real bounce: 0

                    anchors.centerIn: parent
                    text: win.auth.succeeded ? "󰿆" : "󰌾"
                    color: win.tone
                    font.family: Theme.font
                    font.pixelSize: Theme.px(20)
                    scale: 1 + 0.12 * win.keyKick + 0.22 * bounce

                    SequentialAnimation {
                        running: win.auth.succeeded

                        NumberAnimation {
                            target: lockGlyph
                            property: "bounce"
                            from: 0
                            to: 1
                            duration: 140
                            easing.type: Easing.OutCubic
                        }

                        NumberAnimation {
                            target: lockGlyph
                            property: "bounce"
                            to: 0
                            duration: 420
                            easing.type: Easing.OutBack
                            easing.overshoot: 2
                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 260
                        }

                    }

                }

                StarBurst {
                    id: star

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -Theme.px(22)
                    size: Theme.px(6)
                }

            }

            Item {
                width: 1
                height: Theme.px(18)
            }

            // ---- Title and what the app wants ----
            Column {
                id: heading

                width: parent.width
                spacing: Theme.px(8)

                CrossText {
                    id: titleText

                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: win.auth.succeeded ? win.auth.successTitle : win.auth.title
                    color: Theme.text
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.px(23)
                    font.weight: 380
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    // ssh's host key question needs up to ~7 lines
                    maximumLineCount: win.asking ? 4 : 8
                    elide: Text.ElideRight
                    text: win.auth.message
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeLabel
                    lineHeight: 1.15
                }

                // PAM's notes, e.g. that the account is locked for a few minutes (services/PolkitState)
                Text {
                    width: parent.width
                    visible: win.auth.notice !== ""
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: win.auth.notice
                    color: Theme.bad
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                    lineHeight: 1.15
                }

            }

            Item {
                width: 1
                height: Theme.px(24)
            }

            // ---- Password: the typed characters as stars ----
            // Stays built for yes/no questions (the core uses its input), just not shown
            PolkitField {
                id: fieldBoxPart

                dialog: win
                visible: win.asking
            }

            // Error or whose password; keeps its place, so the card does not jump
            Item {
                width: parent.width
                height: Theme.px(34)

                CrossText {
                    id: footText

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: win.errorText !== "" ? win.errorText : (win.auth.checking ? "CHECKING" : win.auth.footnote)
                    color: win.errorText !== "" ? Theme.bad : Theme.textFaint
                    travel: 0.25
                    font.pixelSize: win.errorText !== "" ? Theme.sizeSmall : Theme.sizeMicro
                    font.weight: win.errorText !== "" ? Font.Normal : Font.Bold
                    font.letterSpacing: win.errorText !== "" ? 0 : 1.6
                }

            }

            // ---- Buttons ----
            Row {
                id: buttons

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)
                // Step back once it is done; the card closes a moment later
                opacity: win.auth.succeeded ? 0.35 : 1

                Pill {
                    text: win.auth.cancelLabel
                    animate: win.visible && !opening.running
                    filled: false
                    onClicked: win.auth.cancel()
                }

                // A note (touch your security key) has only Dismiss
                Pill {
                    visible: win.auth.mode !== "notice"
                    animate: win.visible && !opening.running
                    text: win.auth.checking ? "Checking" : win.auth.allowLabel
                    glyph: "󰁔"
                    filled: true
                    busy: win.auth.checking
                    onClicked: win.send()
                }

            }

        }

        SequentialAnimation {
            id: shake

            NumberAnimation {
                target: card
                property: "shakeX"
                to: -10
                duration: 55
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: card
                property: "shakeX"
                to: 8
                duration: 85
                easing.type: Easing.InOutQuad
            }

            NumberAnimation {
                target: card
                property: "shakeX"
                to: -5
                duration: 80
                easing.type: Easing.InOutQuad
            }

            NumberAnimation {
                target: card
                property: "shakeX"
                to: 2
                duration: 70
                easing.type: Easing.InOutQuad
            }

            NumberAnimation {
                target: card
                property: "shakeX"
                to: 0
                duration: 90
                easing.type: Easing.OutQuad
            }

        }

    }
}
