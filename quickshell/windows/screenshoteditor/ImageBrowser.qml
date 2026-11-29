import ".."
import QtQuick

// Part of the screenshot editor (ScreenshotEditor.qml in this folder):
// the folder browser over the card (B / folder button).
// State and logic stay in the core, reached via editor.
MediaBrowser {
    id: browser

    required property var editor

    objectName: "mediaBrowser"
    anchors.fill: parent
    currentPath: editor.st.shownPath
    onPicked: (path, kind) => {
        return editor.openFromBrowser(path, kind);
    }
    onDismissed: editor.closeBrowser(true)
    // After unlocking (or leaving) a vault: keys back to the editor
    onWantsKeys: editor.keyScopeItem.forceActiveFocus()

    Connections {
        function onIsOpenChanged() {
            if (!editor.st.isOpen)
                browser.open = false;

        }

        target: editor.st
    }

}
