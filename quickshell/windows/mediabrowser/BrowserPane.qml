import "../../common"
import "../../services"
import QtQuick

// Part of the folder browser (MediaBrowser.qml in this folder): the pane under the header:
// grid (tiles in BrowserTile.qml, GridView transitions), "empty" text, password prompt of a locked vault,
// and the grid's ListModel (synced by the core's syncModel).
// State and logic stay in the core, reached via browser.
Item {
    id: pane

    required property var browser
    property alias gridView: grid
    property alias gridListModel: gridModel
    property alias passwordField: pw
    property alias shakeAnimation: shake

    y: browser.topBar.y + browser.topBar.height + Theme.px(16)
    width: parent.width
    height: browser.footer.y - y - Theme.px(8)

    GridView {
        id: grid

        objectName: "browserGrid"

        readonly property int cols: Math.max(1, Math.floor(width / Theme.px(200)))

        visible: !browser.st.locked
        x: Theme.px(20)
        width: parent.width - 2 * x
        height: parent.height
        cellWidth: width / cols
        cellHeight: (cellWidth - Theme.px(16)) * 0.64 + Theme.px(62)
        model: gridModel
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        highlightFollowsCurrentItem: false
        currentIndex: 0
        // Room for the ring and the enlargement of the top row
        topMargin: Theme.px(6)
        bottomMargin: Theme.px(6)

        // Gone: shrinks and fades out; the others glide into the free places; new: grows in
        remove: Transition {
            enabled: browser.animateModel

            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    to: 0
                    duration: 200
                    easing.type: Easing.InCubic
                }

                NumberAnimation {
                    property: "scale"
                    to: 0.82
                    duration: 240
                    easing.type: Easing.InCubic
                }

            }

        }

        add: Transition {
            enabled: browser.animateModel

            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 260
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    property: "scale"
                    from: 0.85
                    to: 1
                    duration: 340
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.1
                }

            }

        }

        displaced: Transition {
            enabled: browser.animateModel

            NumberAnimation {
                properties: "x,y"
                duration: 380
                easing.type: Easing.OutCubic
            }

            // Finish an interrupted fade-in cleanly (fast deleting in a row)
            NumberAnimation {
                properties: "opacity,scale"
                to: 1
                duration: 200
            }

        }

        move: Transition {
            enabled: browser.animateModel

            NumberAnimation {
                properties: "x,y"
                duration: 380
                easing.type: Easing.OutCubic
            }

        }

        delegate: BrowserTile {
            browser: pane.browser
        }

    }

    Text {
        anchors.centerIn: parent
        visible: browser.entries.length === 0 && !browser.st.loading && !browser.st.locked && !(browser.searchActive && (browser.st.searchBusy || browser.st.resultsFor !== browser.query.trim()))
        text: browser.query !== "" ? "No matches for “" + browser.query + "”" : "No photos or videos here"
        color: Theme.textFaint
        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeLarge
    }

    // ---------- Locked vault: password prompt ----------
    Column {
        id: lockSheet

        property real shakeX: 0

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: shakeX
        anchors.verticalCenterOffset: -Theme.px(30)
        width: Theme.px(300)
        spacing: Theme.px(14)
        visible: browser.st.locked

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(68)
            height: width
            radius: width / 2
            color: Theme.tint(Theme.accent, 0.16)

            Text {
                anchors.centerIn: parent
                text: "\uf023"
                color: Theme.accent
                font.family: Theme.font
                font.pixelSize: Theme.px(28)
            }

        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: browser.st.dir.substring(browser.st.dir.lastIndexOf("/") + 1) + " is locked"
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeTitleLarge
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: VaultService.error === "wrong" ? "Wrong password, try again" : (VaultService.error !== "" ? VaultService.error : "Enter the password to unlock")
            color: VaultService.error !== "" ? Theme.bad : Theme.textDim
            wrapMode: Text.WordWrap
            font.family: Theme.fontUi
            font.pixelSize: Theme.sizeBody
        }

        Rectangle {
            width: parent.width
            height: Theme.px(44)
            radius: Theme.px(12)
            color: Theme.groupFill
            border.width: pw.activeFocus ? 2 : 1
            border.color: VaultService.error === "wrong" ? Theme.bad : (pw.activeFocus ? Theme.tint(Theme.accent, 0.7) : Theme.separator)

            TextInput {
                id: pw

                x: Theme.px(14)
                width: parent.width - 2 * x
                anchors.verticalCenter: parent.verticalCenter
                echoMode: TextInput.Password
                passwordCharacter: "\u2022"
                enabled: !VaultService.unlocking
                color: Theme.text
                selectionColor: Theme.tint(Theme.accent, 0.4)
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeLead
                font.letterSpacing: 2
                clip: true
                onAccepted: browser.unlock()
                onTextChanged: {
                    if (text !== "" && VaultService.error !== "")
                        VaultService.error = "";

                }
                // Esc and Ctrl+H go back (the editor does not pass them on while the field has the focus)
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape || ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_H)) {
                        browser.up();
                        event.accepted = true;
                    }
                }
            }

            Text {
                x: pw.x
                anchors.verticalCenter: parent.verticalCenter
                visible: pw.text === ""
                text: "Password"
                color: Theme.textFaint
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeLead
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onPressed: (mouse) => {
                    pw.forceActiveFocus();
                    mouse.accepted = false;
                }
            }

        }

        IosButton {
            width: parent.width
            glyph: VaultService.unlocking ? "" : "\uf09c"
            text: VaultService.unlocking ? "Unlocking\u2026" : "Unlock"
            dimmed: pw.text === "" && !VaultService.unlocking
            onClicked: browser.unlock()
        }

        // Wrong password: shake briefly like iOS
        SequentialAnimation {
            id: shake

            NumberAnimation { target: lockSheet; property: "shakeX"; to: -14; duration: 50 }
            NumberAnimation { target: lockSheet; property: "shakeX"; to: 12; duration: 70 }
            NumberAnimation { target: lockSheet; property: "shakeX"; to: -8; duration: 70 }
            NumberAnimation { target: lockSheet; property: "shakeX"; to: 5; duration: 60 }
            NumberAnimation { target: lockSheet; property: "shakeX"; to: 0; duration: 60 }
        }

    }

    ListModel {
        id: gridModel
    }

}
