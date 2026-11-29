import "../../services"
import QtQuick
import Quickshell

// Part of the notification center (bar/notifications/NotificationPanel): the list with one entry
// per app, its wheel glide and soft edges, and the empty state.
Item {
    id: listBox

    // The panel (core)
    required property var host
    // For the core: it sizes the bar's surface by the height of the empty state
    property alias emptyStateItem: emptyState

    width: parent.width
    // childrenRect in addition to contentHeight: that one gets stuck when a card grows
    // afterwards. But only at rest: during transitions it fidgets along with the sliding and
    // fading cards, the height would then get a new target every frame.
    readonly property bool listSettled: !historyRemove.running && !historyDisplaced.running
    // Height of the whole content once every group has arrived where it is heading (see
    // host.groupHeights); -1 while a group has not reported yet (just created)
    readonly property real targetContentH: {
        const keys = listBox.host.groups.keys;
        const hs = listBox.host.groupHeights;
        let sum = 0;
        for (let i = 0; i < keys.length; i++) {
            const h = hs[keys[i]];
            if (h === undefined)
                return -1;

            sum += h;
        }
        return sum + historyList.spacing * Math.max(0, keys.length - 1);
    }

    // Mouse wheel: where the list is gliding to (see wheelBy), and how far one notch goes
    property real glideTo: 0
    // The exact place of the glide; the list itself only ever stands on whole pixels
    property real glidePos: 0
    readonly property real wheelStep: 110
    // The glide never gets slower than this (px/s): the last pixels arrive instead of creeping in
    readonly property real glideMinSpeed: 120

    function clampY(y) {
        const minY = historyList.originY;
        return Math.max(minY, Math.min(Math.max(minY, minY + historyList.contentHeight - historyList.height), y));
    }

    // Wheel notches (down = positive). Several notches add up to one glide instead of
    // restarting it, so fast scrolling stays even.
    function wheelBy(notches) {
        if (!glide.running)
            glidePos = historyList.contentY;

        glideTo = clampY((glide.running ? glideTo : historyList.contentY) + notches * wheelStep);
        glide.running = true;
    }

    height: NotificationState.count > 0 ? Math.min(listBox.host.maxListH, targetContentH >= 0 ? targetContentH : (listSettled ? Math.max(historyList.contentHeight, historyList.contentItem.childrenRect.height) : historyList.contentHeight)) : emptyState.height

    Behavior on height {
        enabled: listBox.host.shown

        // Same curve and duration as the groups (fanning out, folding) and the moving up of the
        // cards (displaced): they start in the same moment, so edge and content run together.
        NumberAnimation {
            duration: 380
            easing.type: Easing.OutCubic
        }

    }

    ListView {
        id: historyList

        anchors.fill: parent
        clip: true
        spacing: 8
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        // Every group stays built (one per app, so only a few). Otherwise the ListView estimates the
        // height of the ones outside the view from the built ones; with one fanned-out stack of dozens
        // of cards the estimate was off by thousands of pixels, and the list jumped while scrolling.
        cacheBuffer: 1e+06
        visible: NotificationState.count > 0
        // Dragging or flicking takes over from a wheel glide
        onMovementStarted: glide.running = false

        // One entry per app: a single card or a stack (NotificationGroup)
        model: ScriptModel {
            values: listBox.host.groups.keys
        }

        delegate: NotificationGroup {
            width: historyList.width
            host: listBox.host
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Appearance.anim.durations.normal
                }

                NumberAnimation {
                    property: "scale"
                    from: 0.94
                    to: 1
                    duration: 380
                    easing.type: Easing.OutBack
                }

            }

        }

        remove: Transition {
            id: historyRemove

            NumberAnimation {
                property: "opacity"
                to: 0
                duration: 160
            }

        }

        // Always finish an interrupted fade-in (two almost at the same time)
        displaced: Transition {
            id: historyDisplaced

            NumberAnimation {
                property: "y"
                duration: 380
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                properties: "opacity,scale"
                to: 1
                duration: 200
            }

        }

    }

    // Mouse wheel: the list glides to its new place. Left to the ListView, one notch moved it by
    // about 19 px within a single frame and then stood still (measured in a recording), which
    // looked like stutter. Own MouseArea that only takes the wheel, so hover, clicks and swipes
    // still reach the cards; a WheelHandler for PointerDevice.Mouse never fires with some mice.
    MouseArea {
        anchors.fill: historyList
        acceptedButtons: Qt.NoButton
        enabled: historyList.visible && historyList.interactive
        onWheel: (wheel) => {
            // A touchpad (it reports a scroll phase) keeps the native, finger-following scroll
            if (wheel.phase !== Qt.NoScrollPhase) {
                glide.running = false;
                wheel.accepted = false;
                return ;
            }
            if (wheel.angleDelta.y !== 0)
                listBox.wheelBy(-wheel.angleDelta.y / 120);

        }
    }

    // Closes a fixed share of the remaining distance per time: fast start, soft landing, and a
    // new notch just moves the goal. Two things keep the landing clean: a lowest speed (without it the
    // last pixels took over 200 ms at less than half a pixel per frame) and whole pixels for the list.
    FrameAnimation {
        id: glide

        running: false
        onTriggered: {
            const goal = Math.round(listBox.clampY(listBox.glideTo));
            const rest = goal - listBox.glidePos;
            const dt = Math.min(frameTime, 0.05);
            const move = Math.max(Math.abs(rest) * (1 - Math.exp(-dt * 13)), listBox.glideMinSpeed * dt);
            if (Math.abs(rest) <= move) {
                listBox.glidePos = goal;
                historyList.contentY = goal;
                running = false;
                return ;
            }
            listBox.glidePos += (rest > 0 ? move : -move);
            historyList.contentY = Math.round(listBox.glidePos);
        }
    }

    // Soft edges where the list goes on: cards dissolve into the panel instead of being cut off
    // in the middle. Only on the side that has more to show.
    Repeater {
        model: 2

        delegate: Rectangle {
            id: edgeFade

            required property int index
            readonly property bool lower: index === 1

            width: listBox.width
            height: 44
            y: lower ? listBox.height - height : 0
            visible: historyList.visible
            opacity: historyList.interactive && !(lower ? historyList.atYEnd : historyList.atYBeginning) ? 1 : 0

            gradient: Gradient {
                GradientStop {
                    position: edgeFade.lower ? 0 : 1
                    color: WalColors.withAlpha(WalColors.color0, 0)
                }

                GradientStop {
                    position: edgeFade.lower ? 1 : 0
                    color: WalColors.withAlpha(WalColors.color0, 1)
                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.anim.durations.fast
                }

            }

        }

    }

    NotificationEmptyState {
        id: emptyState

        host: listBox.host
    }

}
