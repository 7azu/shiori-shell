import "../../common"
import "../../services"
import QtQuick

// Part of the screenshot editor (ScreenshotEditor.qml in this folder):
// button for the big view at the image corner and the hint line in
// the big view.
// State and logic stay in the core, reached via editor.
Item {
    required property var editor

    anchors.fill: parent

    // Right next to the top right image corner: on the image it disturbed painting and cropping.
    // With very flat images it keeps a distance to the arrow sitting next to it at half height
    GlassButton {
        x: editor.viewport.x + editor.holder.x + editor.holder.width + 8
        y: Math.min(editor.viewport.y + editor.holder.y, editor.viewport.y + editor.viewport.height / 2 - editor.prevArrow.height / 2 - 8 - height)
        size: Theme.px(30)
        glyph: editor.enlarged ? "\uf066" : "\uf065"
        active: editor.enlarged
        onClicked: editor.enlarged = !editor.enlarged
    }

    // The hints from the tool column: shortcuts ask in the big view too
    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        x: editor.viewport.x
        width: editor.viewport.width
        visible: editor.enlarged && text !== ""
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        text: {
            if (editor.confirmDelete)
                return "Press Del again to move to trash";

            if (editor.confirmOverwrite)
                return "Press again to replace the original. This can't be undone.";

            if (editor.cropping)
                return Math.round(editor.draft.w) + " × " + Math.round(editor.draft.h) + " px · Enter applies, Esc cancels";

            return "";
        }
        color: editor.cropping && !editor.confirmDelete && !editor.confirmOverwrite ? Theme.textDim : Theme.warn
        font.family: Theme.font
        font.pixelSize: Theme.sizeSmall
    }

}
