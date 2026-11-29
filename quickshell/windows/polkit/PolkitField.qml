import "../../common"
import "../../services"
import QtQuick

// Part of the polkit dialog (PolkitDialog.qml in this folder): the password field, the typed
// characters as a row of stars. State and logic stay in the core, reached via dialog.
Item {
    id: fieldBox

    required property var dialog
    // The real input, for the core (send, opening)
    property alias input: field
    readonly property bool focused: field.activeFocus

    width: parent.width
    height: Theme.px(52)

    // Soft glow around the field while it has the keyboard
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Theme.px(4)
        radius: Theme.px(20)
        color: "transparent"
        border.width: Theme.px(4)
        border.color: Theme.tint(dialog.tone, 0.12)
        opacity: fieldBox.focused && !dialog.auth.succeeded ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 260
            }

        }

    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.px(16)
        color: fieldMouse.containsMouse ? Theme.cardHover : Theme.card
        border.width: 1
        border.color: dialog.errorText !== "" ? Theme.tint(Theme.bad, 0.55) : (fieldBox.focused ? Theme.tint(dialog.tone, 0.55) : Theme.stroke)

        Behavior on border.color {
            ColorAnimation {
                duration: 220
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 160
            }

        }

    }

    MouseArea {
        id: fieldMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onClicked: field.forceActiveFocus()
    }

    // The real input, invisible: what shows is the row of stars (or the text when the
    // question allows to see it)
    TextInput {
        id: field

        anchors.fill: parent
        opacity: 0
        focus: true
        enabled: !dialog.auth.checking && !dialog.auth.succeeded
        echoMode: dialog.echo ? TextInput.Normal : TextInput.Password
        onTextChanged: {
            if (text.length > 0)
                dialog.kickAnim.restart();

        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                dialog.send();
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape) {
                dialog.auth.cancel();
                event.accepted = true;
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: dialog.prompt
        color: Theme.textFaint
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeLabel
        opacity: field.text === "" && dialog.sentCount === 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }

        }

    }

    // Visible text, only for questions that are not secret
    Text {
        anchors.centerIn: parent
        width: parent.width - Theme.px(40)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideLeft
        visible: dialog.echo
        text: field.text
        color: Theme.text
        font.family: Theme.fontUi
        font.pixelSize: Theme.px(15)
    }

    Row {
        id: stars

        readonly property int count: dialog.sentCount > 0 ? dialog.sentCount : Math.min(field.text.length, 24)
        // Narrower spacing for long passwords, so the row stays inside the field
        readonly property real gap: count > 16 ? Theme.px(5) : Theme.px(9)

        anchors.centerIn: parent
        spacing: gap
        visible: !dialog.echo

        Behavior on spacing {
            NumberAnimation {
                duration: 200
            }

        }

        Repeater {
            model: stars.count

            delegate: Item {
                id: dot

                required property int index
                // Arrival: from nothing with a little overshoot
                property real pop: 0
                // While polkit checks a wave of brightness runs along the row
                readonly property real wave: dialog.auth.checking ? 0.5 + 0.5 * Math.sin(dialog.ringItem.head * 2 * Math.PI * 3 - index * 0.7) : 1
                // Falling or rising one after the other, from the left
                readonly property real out: dialog.fall > 0 ? dialog.fall : dialog.rise
                readonly property real stagger: Math.max(0, Math.min(1, stars.count > 1 ? out * 1.6 - index / (stars.count - 1) * 0.6 : out))

                width: Theme.px(8)
                height: Theme.px(8)
                Component.onCompleted: popAnim.start()

                Sparkle {
                    anchors.centerIn: parent
                    size: Theme.px(3.2)
                    rays: 2.2
                    color: dialog.tone
                    twinkle: 0.4 + 0.6 * dot.wave
                    opacity: dot.pop * (0.45 + 0.55 * dot.wave) * (1 - dot.stagger)
                    scale: dot.pop

                    transform: Translate {
                        // Falling down (wrong) or rising towards the lock (right)
                        y: dialog.fall > 0 ? dot.stagger * Theme.px(18) : -dot.stagger * Theme.px(70)
                        x: dialog.rise > 0 ? -(dot.x + dot.width / 2 - stars.width / 2) * dot.stagger * 0.9 : 0
                    }

                }

                NumberAnimation {
                    id: popAnim

                    target: dot
                    property: "pop"
                    from: 0
                    to: 1
                    duration: 260
                    easing.type: Easing.OutBack
                    easing.overshoot: 2.2
                }

            }

        }

    }

    // The caret after the last star
    Rectangle {
        x: stars.x + stars.width + Theme.px(7)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.px(2)
        height: Theme.px(18)
        radius: 1
        color: dialog.tone
        visible: fieldBox.focused && !dialog.echo && !dialog.auth.checking && !dialog.auth.succeeded && dialog.sentCount === 0 && field.text !== ""

        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: fieldBox.focused

            NumberAnimation {
                to: 0.15
                duration: 520
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                to: 1
                duration: 520
                easing.type: Easing.InOutSine
            }

        }

        Behavior on x {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }

        }

    }

}
