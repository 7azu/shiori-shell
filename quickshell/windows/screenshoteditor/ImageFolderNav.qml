import "../../common"
import QtQuick

// Part of the screenshot editor (ScreenshotEditor.qml in this folder):
// the strip with the other images of the folder and the arrows left and right
// of the image.
// State and logic stay in the core, reached via editor.
Item {
    required property var editor
    property alias mediaStrip: strip
    property alias prevArrowButton: prevArrow

    anchors.fill: parent

    MediaStrip {
        id: strip

        x: 20
        y: 20
        height: parent.height - 40
        targetHeight: (editor.enlarged ? editor.cardItem.bigH : editor.cardItem.normalH) - 40
        visible: editor.browsing
        paths: editor.st.gallery
        currentIndex: editor.st.currentIndex
        currentPath: editor.st.imagePath
        sourceFor: (path) => {
            return editor.st.fileUrl(path);
        }
        unsavedFor: (path) => {
            return editor.st.isUnsaved(path);
        }
        onPicked: (path) => {
            editor.showImage(path);
        }
    }

    GlassButton {
        id: prevArrow

        x: editor.viewport.x - editor.arrowGutter + (editor.arrowGutter - width) / 2
        y: editor.viewport.y + (editor.viewport.height - height) / 2
        visible: editor.browsing
        glyph: "\uf053"
        dimmed: editor.st.currentIndex <= 0
        onClicked: editor.stepImage(-1)
    }

    GlassButton {
        x: editor.viewport.x + editor.viewport.width + (editor.arrowGutter - width) / 2
        y: editor.viewport.y + (editor.viewport.height - height) / 2
        visible: editor.browsing
        glyph: "\uf054"
        dimmed: editor.st.currentIndex >= editor.st.gallery.length - 1
        onClicked: editor.stepImage(1)
    }

}
