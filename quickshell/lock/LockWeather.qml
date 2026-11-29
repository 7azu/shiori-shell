import "../bar"
import "../services"
import QtQuick

// The weather at the left edge of the lock screen, the counterpart of the vertical date at the right
// edge (LockForeground): big and faint the condition and the temperature in kanji (晴 十二度), beside it
// in the accent color the symbol, the number and a fine line.
// Data: services/LockInfoState.weather. Normally it is there from the first frame (WeatherState keeps its
// last answer on disk) and the column falls in together with the date. Only when the answer arrives after
// the screen is up (the very first lock) it writes itself in from the top, character by character.
Item {
    id: root

    // As in LockForeground: enter = falling in, fade = fading out when unlocking, wake = input visible
    property real enter: 1
    property real fade: 1
    property real wake: 0
    readonly property real s: Math.min(width / 2560, height / 1440) * 0.5 + 0.5
    readonly property var now: LockInfoState.weather
    readonly property bool shown: now !== null
    // What is written, kept while fading out (the data is gone at once when the setting is switched off)
    property string kind: "cloud"
    property bool day: true
    property int temp: 0
    readonly property var conditions: ({
        "clear": "晴",
        "partly": "晴",
        "cloud": "曇",
        "fog": "霧",
        "drizzle": "小雨",
        "rain": "雨",
        "snow": "雪",
        "thunder": "雷"
    })
    // The big column: condition, a gap, temperature
    readonly property var glyphs: (conditions[kind] || "曇").split("").concat([""], degrees(temp).split(""))
    property real presence: shown ? 1 : 0
    // The data came after this was built -> write the column in instead of just showing it
    property bool late: false
    property bool built: false

    function take() {
        if (!now)
            return ;

        if (built && presence < 0.01)
            late = true;

        kind = LockInfoState.weatherKind;
        day = now.day !== false;
        temp = Math.round(now.temp);
    }

    // 12 -> 十二, 104 -> 百四, -3 -> 零下三, 0 -> 零 (the same way the date writes its numbers)
    function kanjiNumber(n) {
        const d = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"];
        if (n === 0)
            return "零";

        if (n < 0)
            return "零下" + kanjiNumber(-n);

        const hundreds = Math.floor(n / 100), tens = Math.floor(n % 100 / 10), ones = n % 10;
        return (hundreds > 0 ? (hundreds > 1 ? d[hundreds] : "") + "百" : "") + (tens > 0 ? (tens > 1 ? d[tens] : "") + "十" : "") + d[ones];
    }

    function degrees(n) {
        return kanjiNumber(n) + "度";
    }

    // Falling in from the top like the date (LockForeground.drop), a little after it
    function drop(d) {
        return Math.max(0, Math.min(1, (enter - d) / (1 - d)));
    }

    onNowChanged: take()
    Component.onCompleted: {
        take();
        built = true;
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 90 * root.s
        anchors.verticalCenter: parent.verticalCenter
        spacing: 26 * root.s
        visible: root.presence > 0.01
        // exactly the date's fall (LockForeground), so both edges arrive as one
        opacity: root.presence * root.fade * root.drop(0.08) * (1 - 0.4 * root.wake)

        transform: Translate {
            y: -(1 - root.drop(0.08)) * 70 * root.s
        }

        // Big line: condition and temperature, like a stamp in the background
        Column {
            spacing: -6 * root.s

            Repeater {
                model: root.glyphs

                delegate: Item {
                    id: cell

                    required property string modelData
                    required property int index
                    // Late data: 0 -> 1 once, staggered from the top, the column writes itself
                    property real ink: root.late ? 0 : 1

                    width: 84 * root.s
                    // the empty entry is the gap between condition and temperature
                    height: modelData === "" ? 30 * root.s : stamp.implicitHeight

                    Text {
                        id: stamp

                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -(1 - cell.ink) * 16 * root.s
                        text: cell.modelData
                        font.family: "Noto Serif CJK JP"
                        font.pixelSize: 84 * root.s
                        font.weight: Font.Light
                        color: WalColors.withAlpha(WalColors.color7, 0.2)
                        opacity: cell.ink
                    }

                    SequentialAnimation {
                        running: root.late

                        PauseAnimation {
                            duration: 120 + cell.index * 90
                        }

                        NumberAnimation {
                            target: cell
                            property: "ink"
                            to: 1
                            duration: 700
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.curves.outQuint
                        }

                    }

                }

            }

        }

        // Small line in the accent color, flush at the top: symbol, number, a fine line
        Column {
            spacing: 10 * root.s

            WeatherGlyph {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 34 * root.s
                kind: root.kind
                day: root.day
                animated: root.presence > 0.5
                ink: WalColors.withAlpha(WalColors.color7, 0.6)
                glow: WalColors.withAlpha(WalColors.color4, 0.9)
                // stands on the frozen wallpaper, not on a card
                backdrop: "transparent"
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.temp + "°"
                font.family: Theme.fontDisplay
                font.pixelSize: 24 * root.s
                font.variableAxes: ({
                    "opsz": 72,
                    "SOFT": 50,
                    "WONK": 0
                })
                font.features: Theme.tabular
                color: WalColors.withAlpha(WalColors.color4, 0.75)
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 1
                height: 120 * root.s
                color: WalColors.withAlpha(WalColors.color4, 0.35)
            }

        }

    }

    Behavior on presence {
        NumberAnimation {
            duration: 900
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.outQuint
        }

    }

}
