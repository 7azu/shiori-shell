import "../../common"
import "../../services"
import QtQuick

// Image slider (-100..100 %, double click = back to 0). Undo: one step per drag
ValueSlider {
    id: adj

    property string prop: ""
    property var before: null

    from: -1
    to: 1
    zeroAt: 0
    value: ScreenshotEditorState[prop]
    valueText: (value > 0 ? "+" : "") + Math.round(value * 100)
    onMoved: (v) => {
        // Snap at 0: otherwise the neutral position is hard to hit with the mouse
        ScreenshotEditorState[prop] = Math.abs(v) < 0.03 ? 0 : v;
    }
    onGrabbed: before = ScreenshotEditorState.snapshot()
    onReleased: {
        if (before && before[prop] !== ScreenshotEditorState[prop])
            ScreenshotEditorState.pushUndo(before);

        before = null;
    }
    onDoubleClicked: {
        ScreenshotEditorState.pushUndo();
        ScreenshotEditorState[prop] = 0;
    }
}
