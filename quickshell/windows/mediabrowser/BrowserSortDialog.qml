import "../../common"
import "../../services"
import QtQuick

// Part of the folder browser (MediaBrowser.qml in this folder): "Sort by Date" dialog
// (dimming + card: date sources, mode switch, result text, Cancel/Sort).
// State and logic stay in the core, reached via browser.
Item {
    required property var browser

    anchors.fill: parent
    z: 10
    visible: browser.sortK > 0.01
    opacity: browser.sortK

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusXL
        color: Qt.rgba(0, 0, 0, 0.35)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: browser.closeSort()
            onWheel: (wheel) => {
                wheel.accepted = true;
            }
        }

    }

    Rectangle {
        id: sortCard

        readonly property var plan: browser.st.sortPlan
        readonly property var counts: plan ? plan.counts : ({})
        // Sources for the list, in the order of their reliability; estimates of earlier
        // sorts (estimated, download time ...) count as "Saved in list"
        readonly property var rows: {
            if (!plan)
                return [];

            const known = ["meta", "stream", "tiktok", "name", "mtime", "upload-id", "unbekannt"];
            let saved = 0;
            for (const k of Object.keys(counts)) {
                if (known.indexOf(k) < 0)
                    saved += counts[k];

            }
            const out = [{
                "glyph": "\uf030",
                "title": "Recording date",
                "sub": "From the file's metadata",
                "n": (counts.meta || 0) + (counts.stream || 0)
            }, {
                "glyph": "\uf1e0",
                "title": "TikTok upload date",
                "sub": "From the video ID",
                "n": counts.tiktok || 0
            }, {
                "glyph": "\uf15c",
                "title": "Date in file name",
                "sub": "Current or original name",
                "n": counts.name || 0
            }, {
                "glyph": "\uf0ca",
                "title": "Saved in list",
                "sub": "From an earlier sort, may be estimated",
                "n": saved
            }, {
                "glyph": "\uf017",
                "title": "File date",
                "sub": "Less reliable",
                "n": counts.mtime || 0
            }, {
                "glyph": "\uf0cb",
                "title": "Upload order",
                "sub": "No date, ordered by upload ID",
                "n": counts["upload-id"] || 0
            }, {
                "glyph": "\uf128",
                "title": "No date",
                "sub": "Stays at the start, order kept",
                "n": counts.unbekannt || 0
            }];
            return out.filter((r) => {
                return r.n > 0;
            });
        }

        anchors.centerIn: parent
        width: Theme.px(400)
        height: sortBody.height + Theme.px(40)
        radius: Theme.radiusXL
        color: Qt.tint(WalColors.color0, WalColors.withAlpha(WalColors.color7, 0.08))
        border.width: 1
        border.color: Theme.stroke
        scale: 0.94 + 0.06 * browser.sortK

        // Clicks on the card do not close
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: sortBody

            x: Theme.px(20)
            y: Theme.px(20)
            width: parent.width - 2 * x
            spacing: Theme.px(14)

            Column {
                width: parent.width
                spacing: Theme.px(4)

                Text {
                    text: "Sort by Date"
                    color: Theme.text
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeTitle
                    font.weight: Font.DemiBold
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: {
                        const n = browser.st.files.length;
                        const name = browser.st.dir.substring(browser.st.dir.lastIndexOf("/") + 1);
                        if (browser.st.sortMode === "new")
                            return "Names only the files in \u201c" + name + "\u201d that don't follow the naming pattern yet. Files that already do stay as they are.";

                        return "Renames all " + n + " files in \u201c" + name + "\u201d so the oldest comes first.";
                    }
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeBody
                }

            }

            // Only new ones (default) or sort everything anew; switching reads again
            IosSegmented {
                width: parent.width
                enabled: !browser.st.sortApplying
                items: [{
                    "text": "New Files Only"
                }, {
                    "text": "Re-sort All"
                }]
                currentIndex: browser.st.sortMode === "new" ? 0 : 1
                onActivated: (i) => {
                    browser.st.setSortMode(i === 0 ? "new" : "all");
                }
            }

            // Still reading: progress over all files (videos need ffprobe)
            IosGroup {
                width: parent.width
                visible: browser.st.sortChecking

                IosRow {
                    divider: false
                    glyph: "\uf073"
                    title: "Reading dates"
                    trailing: Math.round(browser.st.sortProgress * 100) + " %"
                    progress: browser.st.sortProgress
                }

            }

            IosGroup {
                width: parent.width
                visible: sortCard.plan !== null && !browser.st.sortChecking
                title: "Dates found"

                Repeater {
                    model: sortCard.rows

                    IosRow {
                        required property var modelData
                        required property int index

                        divider: index > 0
                        glyph: modelData.glyph
                        title: modelData.title
                        subtitle: modelData.sub
                        trailing: String(modelData.n)
                    }

                }

            }

            Text {
                width: parent.width
                visible: text !== ""
                wrapMode: Text.WordWrap
                text: {
                    if (browser.st.sortError !== "")
                        return browser.st.sortError;

                    if (browser.sortBlocker !== "")
                        return browser.sortBlocker;

                    const p = sortCard.plan;
                    if (!p || browser.st.sortChecking)
                        return "";

                    if (p.blocked && p.blocked.length > 0)
                        return "\u201c" + p.blocked[0] + "\u201d is in the way. Rename or move it first.";

                    if (p.mode === "new" && p.fresh === 0)
                        return "All " + p.total + " files already follow the naming pattern (" + p.scheme + " \u2026). Nothing to rename.";

                    if (p.renameCount === 0)
                        return "Already sorted. Nothing to rename.";

                    const range = p.first === p.last ? p.first : p.first + " \u2026 " + p.last;
                    if (p.mode === "new" && p.kept > 0)
                        return (p.fresh === 1 ? "1 new file goes" : p.fresh + " new files go") + " after " + p.lastKept + " in date order (" + range + "). The other " + p.kept + " stay as they are. Old names stay listed in .alte_namen.tsv.";

                    return (p.renameCount === 1 ? "1 file gets" : p.renameCount + " files get") + " a new name (" + range + "). Old names stay listed in .alte_namen.tsv.";
                }
                color: browser.st.sortError !== "" || browser.sortBlocker !== "" || (sortCard.plan && sortCard.plan.blocked && sortCard.plan.blocked.length > 0) ? Theme.warn : Theme.textDim
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall
            }

            Row {
                width: parent.width
                spacing: Theme.px(10)

                IosButton {
                    width: (parent.width - parent.spacing) / 2
                    kind: "tinted"
                    tone: Theme.textDim
                    text: "Cancel"
                    dimmed: browser.st.sortApplying
                    onClicked: browser.closeSort()
                }

                IosButton {
                    readonly property var plan: sortCard.plan

                    width: (parent.width - parent.spacing) / 2
                    glyph: browser.st.sortApplying ? "" : "\uf160"
                    text: {
                        if (browser.st.sortApplying)
                            return "Sorting " + Math.round(browser.st.sortProgress * 100) + " %";

                        if (plan && plan.renameCount > 0)
                            return "Sort " + plan.renameCount + (plan.renameCount === 1 ? " File" : " Files");

                        return "Sort";
                    }
                    dimmed: !plan || plan.renameCount === 0 || browser.st.sortChecking || browser.st.sortApplying || browser.sortBlocker !== "" || (plan.blocked && plan.blocked.length > 0)
                    onClicked: browser.confirmSort()
                }

            }

        }

    }

    Behavior on opacity {
        enabled: false
    }

}
