pragma ComponentBehavior: Bound

import "../../common"
import "../../services"
import QtQuick
import QtQuick.Effects

// Dropdown of the wallhaven filter bar: a pill shows the current choice, a click opens the card with
// all choices below it. Two kinds of content:
// - options (list of { key, label }) with current -> rows, picked(key) on a click
// - anything else as children (the color swatches), placed in the card below the rows
// Who is open decides the filter bar (only one at a time), the dropdown only reports toggled().
Item {
    id: dd

    property string glyph: ""
    property string label: ""
    // A color dot in place of the glyph (color filter with a chosen color)
    property bool dotShown: false
    property color dotColor: "transparent"
    // Differs from the default -> label in the accent color
    property bool changed: false
    property bool open: false
    property var options: []
    property string current: ""
    default property alias content: extra.data
    // 0 = card closed, 1 = open
    property real openT: open ? 1 : 0
    // All rows as wide as the longest label (bold, so the active row does not change the width)
    readonly property real rowW: {
        let m = 0;
        for (const o of options) m = Math.max(m, labelMetrics.advanceWidth(o.label))
        return Math.ceil(m) + 58;
    }
    property int hoverIndex: -1
    // Last hovered row: the pill stays there while it fades out. Moving from row to row reports
    // "left" (-1) before "entered", the pill must not jump to the top in between.
    property int hoverRow: 0

    signal toggled()
    signal picked(string key)

    width: pill.width
    height: 30
    // Above the neighbors in the bar, so the card of the left dropdown is not covered
    z: openT > 0.01 ? 2 : 0
    onHoverIndexChanged: {
        if (hoverIndex >= 0)
            hoverRow = hoverIndex;

    }
    onOpenChanged: hoverIndex = -1

    FontMetrics {
        id: labelMetrics

        font.family: Theme.fontUi
        font.pixelSize: Theme.sizeBody
        font.bold: true
    }

    Rectangle {
        id: pill

        // Whole pixels, so the neighbors in the bar do not land on half pixels
        width: Math.ceil(pillRow.implicitWidth) + 6
        height: dd.height
        radius: height / 2
        color: dd.open ? Theme.accentSoft : WalColors.withAlpha(WalColors.color7, pillMouse.containsMouse ? 0.12 : 0.08)
        border.width: 1
        border.color: dd.open || pillMouse.containsMouse ? Theme.tint(Theme.accent, 0.45) : WalColors.withAlpha(WalColors.color2, 0.22)

        Row {
            id: pillRow

            x: 3
            height: parent.height

            Item {
                width: 30
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    visible: !dd.dotShown
                    text: dd.glyph
                    font.family: Theme.font
                    font.pixelSize: 14
                    color: WalColors.withAlpha(WalColors.color7, 0.45)
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: dd.dotShown
                    width: 12
                    height: 12
                    radius: 6
                    color: dd.dotColor
                    border.width: 1
                    border.color: WalColors.withAlpha(WalColors.color7, 0.35)
                }

            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: dd.label
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
                color: dd.changed || dd.open ? Theme.accent : (pillMouse.containsMouse ? Theme.text : Theme.textDim)

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.durations.fast
                    }

                }

            }

            Item {
                width: 26
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    text: "󰅀"
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: WalColors.withAlpha(WalColors.color7, 0.45)
                    rotation: 180 * dd.openT
                }

            }

        }

        MouseArea {
            id: pillMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: dd.toggled()
        }

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.anim.durations.fast
            }

        }

    }

    // ==== Card with the choices ====
    Item {
        id: card

        width: Math.max(optionColumn.width, extra.width) + 12
        height: body.height + 12
        x: Math.round((pill.width - width) / 2)
        y: pill.height + 8
        visible: dd.openT > 0.01
        opacity: dd.openT
        scale: 0.94 + 0.06 * dd.openT
        transformOrigin: Item.Top

        RectangularShadow {
            anchors.fill: box
            radius: box.radius
            offset: Qt.vector2d(0, 4)
            blur: 20
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        Rectangle {
            id: box

            anchors.fill: parent
            radius: Theme.radiusM
            // Opaque: the card lies over the wallpaper tiles
            color: WalColors.color0
            border.width: 1
            border.color: Theme.stroke
        }

        // The tiles below must not react to hover or clicks through the card
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: body

            x: 6
            y: 6
            spacing: optionColumn.height > 0 && extra.height > 0 ? 6 : 0

            Item {
                id: optionColumn

                width: dd.options.length > 0 ? dd.rowW : 0
                height: dd.options.length * 30

                // Hover is the selection: one pill glides behind the rows
                Rectangle {
                    id: hoverPill

                    width: parent.width
                    height: 30
                    radius: height / 2
                    y: dd.hoverRow * 30
                    color: WalColors.withAlpha(WalColors.color4, 0.13)
                    opacity: dd.hoverIndex >= 0 ? 1 : 0

                    Behavior on y {
                        // Appearing: start at the row instead of gliding in from the last one
                        enabled: hoverPill.opacity > 0.5

                        Springy {
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.anim.durations.fast
                        }

                    }

                }

                Repeater {
                    model: dd.options

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool on: modelData.key === dd.current

                        y: index * 30
                        width: optionColumn.width
                        height: 30

                        Text {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.label
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            font.bold: row.on
                            color: row.on ? Theme.accent : (dd.hoverIndex === row.index ? Theme.text : Theme.textDim)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                        }

                        // Sparkle = this one is on
                        Sparkle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            size: 4
                            color: Qt.lighter(WalColors.color7, 1.1)
                            glowColor: WalColors.vividAccent
                            twinkle: 0.8
                            opacity: row.on ? 1 : 0
                            visible: opacity > 0.01

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Appearance.anim.durations.fast
                                }

                            }

                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: dd.hoverIndex = row.index
                            onExited: {
                                if (dd.hoverIndex === row.index)
                                    dd.hoverIndex = -1;

                            }
                            onClicked: dd.picked(row.modelData.key)
                        }

                    }

                }

            }

            Column {
                id: extra
            }

        }

        transform: Translate {
            y: (1 - dd.openT) * -6
        }

    }

    Behavior on openT {
        NumberAnimation {
            duration: dd.open ? Appearance.anim.durations.normal : Appearance.anim.durations.fast
            easing.type: Easing.BezierSpline
            easing.bezierCurve: dd.open ? Appearance.anim.curves.outQuint : Appearance.anim.curves.accelerate
        }

    }

}
