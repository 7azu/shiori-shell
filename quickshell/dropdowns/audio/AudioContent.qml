import "../../services"
import "../../common/Format.js" as Fmt
import ".."
import QtQuick

// Audio dropdown: header with the source, cover with a cava ring, title (marquee),
// controls incl. shuffle/repeat and volume.
// Playing time: progress arc on the record's rim (drag = seek, the record turns along),
// times in the free corners below the ring.
// Parts in this folder (each gets `audio` = this core): AudioHeader, AudioCover, AudioTrackInfo,
// AudioControls; building blocks SwitchArrow, CtrlButton.
Item {
    id: dropdown

    readonly property bool isCurrent: DropdownState.current === "audio"
    property bool heightAnimOn: isCurrent
    readonly property real cornerRadius: 20
    readonly property real menuWidth: 270
    readonly property real innerW: menuWidth - 2 * Theme.padX
    readonly property real coverSize: 120
    // ---- Visualizer (data: CavaService, runs permanently while music plays) ----
    readonly property int cavaBars: CavaService.bars
    readonly property int barCount: cavaBars * 2
    readonly property real barWidth: 3.5
    readonly property real barGap: 3
    readonly property real barMinLen: 4 // resting ring: bars never disappear completely (no "bald spot")
    readonly property real barMaxLen: 36
    // Ring slides in/out only when opening/closing the dropdown (pause leaves the resting ring standing)
    // Starts at 0; the binding only comes after loading (otherwise the start value would not be animated)
    property real vizIn: 0
    // ---- Lower part ----
    readonly property var player: AudioState.activePlayer
    // Average loudness from cava (0..1): lets the play button breathe along
    readonly property real energy: {
        const l = CavaService.levels || [];
        if (!AudioState.isPlaying || l.length === 0)
            return 0;

        let s = 0;
        for (let i = 0; i < l.length; i++) s += l[i]
        return Math.min(1, s / l.length * 1.6);
    }
    // Source: name + symbol of the player
    readonly property string sourceName: {
        if (!player)
            return "";

        const id = (player.identity || "").toLowerCase();
        if (AudioState.isMpd)
            return "Music";

        if (AudioState.siteName !== "")
            return AudioState.siteName;

        return player.identity || "Player";
    }
    readonly property string sourceGlyph: {
        const n = sourceName.toLowerCase();
        if (n === "music")
            return "󰝚";

        if (n.indexOf("spotify") >= 0)
            return "󰓇";

        if (n === "youtube")
            return "󰗃";

        if (n === "twitch")
            return "󰕃";

        if (n.indexOf("firefox") >= 0 || n.indexOf("zen") >= 0)
            return "󰈹";

        if (n.indexOf("chrom") >= 0)
            return "";

        return "󰎆";
    }
    // Fade in when opening: sections one after another
    property real intro: 0
    // Switching between players: cover + title glide out to the side and back in from the other edge
    readonly property real slideDist: 36
    property real slideX: 0
    property real slideFade: 1
    property int slideDir: 1
    property bool switching: false
    // When the dropdown opened: do not glide when opening, simply show the current player
    property double shownAt: Date.now()
    // ---- Playing time on the record's rim ----
    readonly property real rimRadius: coverSize / 2 - 3 // middle of the rim between cover and record
    property bool scrubbing: false // the rim is being dragged
    property bool scrubHover: false // the mouse lies on the rim
    property real scrubFrac: 0 // position under the mouse (0..1)
    // After release/mouse wheel: hold the target position until the player reports it (otherwise the arc jumps back)
    property real holdFrac: -1
    readonly property real playFrac: AudioState.length > 0 ? Math.max(0, Math.min(1, AudioState.position / AudioState.length)) : 0
    readonly property real shownFrac: scrubbing ? scrubFrac : (holdFrac >= 0 ? holdFrac : playFrac)
    // The arc glides between the 250 ms reports; while dragging it follows the mouse directly
    property real arcFrac: shownFrac
    // 0..1: rim highlighted (hover/drag) -> thicker arc, handle + time visible in the cover
    property real scrubK: (scrubbing || scrubHover) && AudioState.canSeek ? 1 : 0
    // Right time: total length or (after a click) remaining time
    property bool showRemaining: false
    // ---- Bridges: ids that moved into parts, under their old names ----
    readonly property var coverMask: coverPart.coverMaskItem

    function fmtTime(sec) {
        return Fmt.clock(sec);
    }

    function seekToFrac(f) {
        holdFrac = Math.max(0, Math.min(1, f));
        holdTimer.restart();
        AudioState.seekTo(holdFrac * AudioState.length);
    }

    // Arrow clicked: out -> switch the player -> in
    function switchPlayer(dir) {
        if (AudioState.players.length < 2)
            return ;

        slideDir = dir;
        switching = true;
        slideInAnim.stop();
        slideAnim.restart();
    }

    function stagger(i) {
        return Math.max(0, Math.min(1, intro * 4 - i * 0.45));
    }

    // The player changed by itself (another one starts playing): only glide in.
    // Not right after opening (there the player reports itself once as "changed" while building)
    onPlayerChanged: {
        if (!switching && isCurrent && !slideAnim.running && Date.now() - shownAt > 600)
            slideInAnim.restart();

    }
    onIsCurrentChanged: {
        if (!isCurrent)
            return ;

        shownAt = Date.now();
        holdFrac = -1;
        slideAnim.stop();
        slideInAnim.stop();
        switching = false;
        slideX = 0;
        slideFade = 1;
    }
    implicitWidth: menuWidth + 2 * cornerRadius
    implicitHeight: content.implicitHeight
    Component.onCompleted: {
        vizIn = Qt.binding(() => {
            return isCurrent ? 1 : 0;
        });
        introAnim.start();
    }

    Timer {
        id: holdTimer

        interval: 700
        onTriggered: dropdown.holdFrac = -1
    }

    Behavior on arcFrac {
        enabled: !dropdown.scrubbing

        NumberAnimation {
            duration: 250
        }

    }

    Behavior on scrubK {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }

    }

    NumberAnimation {
        id: introAnim

        target: dropdown
        property: "intro"
        from: 0
        to: 1
        duration: 800
        easing.type: Easing.OutCubic
    }

    Column {
        id: content

        width: dropdown.innerW
        spacing: Theme.gap
        topPadding: Theme.padTop
        bottomPadding: Theme.padBottom

        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
        }

        // ---------- Header: source with a mini equalizer ----------
        AudioHeader {
            id: headerPart

            audio: dropdown
        }

        // Cover with ring; if several players play, arrows left/right to switch
        AudioCover {
            id: coverPart

            audio: dropdown
        }

        // ---------- Title (marquee if too long) + artist · album ----------
        AudioTrackInfo {
            id: trackPart

            audio: dropdown
        }

        // ---------- Controls: shuffle · back · play · next · repeat ----------
        AudioControls {
            id: controlsPart

            audio: dropdown
        }

        // ---------- Volume ----------
        PillSlider {
            readonly property bool muted: value <= 0.01

            width: parent.width
            visible: AudioState.hasPlayer
            opacity: dropdown.stagger(4)
            value: Math.max(0, Math.min(AudioState.volume, 1))
            glyph: muted ? "󰖁" : (value < 0.5 ? "󰕿" : "󰕾")
            // Muted only dimmed instead of red: the crossed-out symbol already shows it
            glyphColor: muted ? Theme.textFaint : Theme.text
            label: "volume"
            onMoved: (v) => {
                return AudioState.setVolume(v);
            }
            onStepped: (d) => {
                return AudioState.setVolume(Math.max(0, Math.min(1, value + d)));
            }
            onIconClicked: AudioState.setVolume(muted ? 0.5 : 0)
        }

    }

    SequentialAnimation {
        id: slideAnim

        ParallelAnimation {
            NumberAnimation {
                target: dropdown
                property: "slideX"
                to: -dropdown.slideDir * dropdown.slideDist
                duration: 140
                easing.type: Easing.InCubic
            }

            NumberAnimation {
                target: dropdown
                property: "slideFade"
                to: 0
                duration: 140
                easing.type: Easing.InCubic
            }

        }

        ScriptAction {
            script: AudioState.cyclePlayer(dropdown.slideDir)
        }

        PropertyAction {
            target: dropdown
            property: "slideX"
            value: dropdown.slideDir * dropdown.slideDist
        }

        ParallelAnimation {
            NumberAnimation {
                target: dropdown
                property: "slideX"
                to: 0
                duration: Appearance.anim.durations.normal
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: dropdown
                property: "slideFade"
                to: 1
                duration: 240
                easing.type: Easing.OutCubic
            }

        }

        ScriptAction {
            script: dropdown.switching = false
        }

    }

    SequentialAnimation {
        id: slideInAnim

        PropertyAction {
            target: dropdown
            property: "slideX"
            value: dropdown.slideDist
        }

        PropertyAction {
            target: dropdown
            property: "slideFade"
            value: 0
        }

        ParallelAnimation {
            NumberAnimation {
                target: dropdown
                property: "slideX"
                to: 0
                duration: Appearance.anim.durations.normal
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: dropdown
                property: "slideFade"
                to: 1
                duration: 240
                easing.type: Easing.OutCubic
            }

        }

    }

    // The cover turns while music plays (45 degrees/s) and stops on pause.
    // FrameAnimation runs at the frame rate; the 16 ms timer before ran beside the frame timing and stuttered slightly.
    FrameAnimation {
        running: AudioState.isPlaying && dropdown.isCurrent && coverMask.visible && !dropdown.scrubbing
        onTriggered: coverMask.rotation = (coverMask.rotation + 45 * frameTime) % 360
    }

    // Opening: grow out softly; closing: back into the cover quickly
    Behavior on vizIn {
        NumberAnimation {
            duration: dropdown.isCurrent ? 520 : 240
            easing.type: dropdown.isCurrent ? Easing.OutCubic : Easing.InCubic
        }

    }

}
