import "../../common"
import "../../services"
import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Round or rounded-square cover with a "♪" fallback
Item {
    id: thumb

    property string source: ""
    property real corner: width / 2
    property real glyphSize: width * 0.45

    ClippingRectangle {
        anchors.fill: parent
        radius: thumb.corner
        color: "transparent"
        visible: thumbImg.status === Image.Ready

        Image {
            id: thumbImg

            anchors.fill: parent
            source: thumb.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(Math.max(thumb.width, 1) * 2, Math.max(thumb.height, 1) * 2)
        }

    }

    Rectangle {
        anchors.fill: parent
        radius: thumb.corner
        color: WalColors.withAlpha(WalColors.color2, 0.16)
        visible: thumbImg.status !== Image.Ready

        Text {
            anchors.centerIn: parent
            text: "♪"
            font.pixelSize: thumb.glyphSize
            color: WalColors.color2
        }

    }

}
