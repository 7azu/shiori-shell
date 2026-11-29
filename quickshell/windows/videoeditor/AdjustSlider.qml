import "../../common"
import "../../services"
import QtQuick

// Image slider (-100..100 %, double click = back to 0)
ValueSlider {
    property string prop: ""

    from: -1
    to: 1
    zeroAt: 0
    value: VideoEditorState[prop]
    valueText: (value > 0 ? "+" : "") + Math.round(value * 100)
    onMoved: (v) => {
        // Snap at 0: otherwise the neutral position is hard to hit with the mouse
        VideoEditorState[prop] = Math.abs(v) < 0.03 ? 0 : v;
    }
    onDoubleClicked: VideoEditorState[prop] = 0
}
