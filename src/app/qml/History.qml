import QtQuick 2.15
import net.asivery.CommandExecutor 1.0
import "History.js" as H

// History: which documents were opened each day. Tap one to open it at the
// page you were on. Day list (default) or month calendar.
Rectangle {
    id: root
    anchors.fill: parent
    color: "white"

    signal close
    function unloading() {}

    readonly property real mm: width / 91.8
    readonly property real margin: 4 * mm
    readonly property string dataDir: "/home/root/.local/share/remarkable/xochitl"
    readonly property string logFile: "/home/root/.local/share/rm-history/log.jsonl"

    property var entries: []
    property var counts: ({})
    property double now: Date.now()
    property string mode: "list"
    property double selectedDay: H.startOfDay(Date.now())
    property int monthOffset: 0
    property bool thumbnails: true

    CommandExecutor { id: cmd }

    function sh(script) {
        try {
            return JSON.parse(cmd.executeCommand("/bin/sh", ["-c", script])).stdout;
        } catch (e) {
            return "";
        }
    }

    function load() {
        now = Date.now();
        thumbnails = sh("test -f /home/root/.config/rm-history/no-thumbnails && echo no").trim() !== "no";
        const docs = H.parseLibrary(sh("cd " + dataDir + " && for f in *.metadata; do echo \"@@${f%.metadata}\"; cat \"$f\"; echo; done"));
        const list = H.sessions(H.parseLog(sh("cat " + logFile + " 2>/dev/null")), docs, now);
        if (thumbnails && list.length) {
            const ids = [];
            for (const e of list) if (ids.indexOf(e.id) < 0) ids.push(e.id);
            const contents = H.parseLibrary(sh("cd " + dataDir + " && for id in " + ids.join(" ") +
                                               "; do echo \"@@$id\"; cat \"$id.content\" 2>/dev/null; echo; done"));
            for (const e of list) e.thumb = contents[e.id] ? H.thumbnailFor(contents[e.id], dataDir, e.id, e.page) : "";
        }
        entries = list;
        counts = H.countsByDay(list);
        dayList.clear();
        for (const e of list) {
            dayList.append({ day: H.dayTitle(e.opened, now), dayKey: H.dayKey(e.opened), docId: e.id,
                             name: e.name, folder: e.folder, page: e.page,
                             details: H.details(e), thumb: e.thumb || "" });
        }
        showDay(selectedDay);
    }

    function showDay(dayStart) {
        selectedDay = dayStart;
        selectedList.clear();
        const key = H.dayKey(dayStart);
        for (let i = 0; i < dayList.count; i++) {
            const e = dayList.get(i);
            if (e.dayKey === key) selectedList.append(e);
        }
    }

    function jumpTo(dayStart) {
        showDay(dayStart);
        const key = H.dayKey(dayStart);
        for (let i = 0; i < dayList.count; i++) {
            if (dayList.get(i).dayKey <= key) { listView.positionViewAtIndex(i, ListView.Beginning); return; }
        }
    }

    function openDocument(docId, page) {
        sh("echo 'urmHistoryOpen:" + docId + "," + page + "' > /run/xovi-mb");
        root.close();
    }

    ListModel { id: dayList }
    ListModel { id: selectedList }

    Component.onCompleted: load()

    // ---------------------------------------------------------------- header
    Item {
        id: header
        x: margin
        y: margin
        width: parent.width - 2 * margin
        height: 10 * mm

        Text {
            id: closeButton
            anchors.verticalCenter: parent.verticalCenter
            text: "✕"
            font.pixelSize: 5 * mm
            MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; onClicked: root.close() }
        }
        Text {
            anchors.left: closeButton.right
            anchors.leftMargin: 4 * mm
            anchors.verticalCenter: parent.verticalCenter
            text: "History"
            font.pixelSize: 6 * mm
            font.bold: true
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: [["list", "Day list"], ["month", "Month"]]
                Rectangle {
                    width: 17 * mm
                    height: 6.5 * mm
                    color: root.mode === modelData[0] ? "black" : "white"
                    border.color: "black"
                    border.width: 2
                    Text {
                        anchors.centerIn: parent
                        text: modelData[1]
                        font.pixelSize: 2.8 * mm
                        color: root.mode === modelData[0] ? "white" : "black"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.mode = modelData[0]; if (root.mode === "month") root.monthOffset = 0; }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------ day list
    Item {
        id: listPage
        visible: root.mode === "list"
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        x: margin
        width: parent.width - 2 * margin

        Row {
            id: week
            y: 3 * mm
            width: parent.width
            Repeater {
                model: 9
                Item {
                    readonly property double dayStart: H.startOfDay(H.startOfDay(root.now) - (8 - index) * 86400000 + 43200000)
                    readonly property int count: root.counts[H.dayKey(dayStart)] || 0
                    readonly property bool today: index === 8
                    width: week.width / 9
                    height: 14 * mm
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "SMTWTFS"[new Date(dayStart).getDay()]
                        font.pixelSize: 2.6 * mm
                        color: "#707070"
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3.6 * mm
                        width: 6.4 * mm
                        height: width
                        radius: width / 2
                        color: today ? "black" : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: new Date(dayStart).getDate()
                            font.pixelSize: 3.4 * mm
                            font.bold: today
                            color: today ? "white" : "black"
                        }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 11 * mm
                        spacing: 0.6 * mm
                        Repeater {
                            model: Math.min(count, 3)
                            Rectangle { width: 1.1 * mm; height: width; radius: width / 2; color: "black" }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.jumpTo(dayStart) }
                }
            }
        }

        Rectangle { id: rule; anchors.top: week.bottom; anchors.topMargin: 1 * mm; width: parent.width; height: 1; color: "#d9d9d9" }

        ListView {
            id: listView
            anchors.top: rule.bottom
            anchors.topMargin: 2 * mm
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            model: dayList
            boundsBehavior: Flickable.StopAtBounds
            section.property: "day"
            section.delegate: Text {
                width: listView.width
                height: 8 * mm
                verticalAlignment: Text.AlignBottom
                bottomPadding: 1 * mm
                text: section
                font.pixelSize: 3 * mm
                font.bold: true
                color: "#707070"
            }
            delegate: DocRow {
                width: listView.width
                mm: root.mm
                name: model.name
                folder: model.folder
                page: model.page
                details: model.details
                thumb: model.thumb
                showThumb: root.thumbnails
                onTapped: root.openDocument(model.docId, model.page)
            }
            Text {
                visible: dayList.count === 0
                anchors.centerIn: parent
                width: parent.width * 0.8
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Nothing recorded yet.\nOpen a document, then come back here."
                font.pixelSize: 3.4 * mm
                color: "#707070"
            }
        }
    }

    // --------------------------------------------------------------- month
    Item {
        id: monthPage
        visible: root.mode === "month"
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        x: margin
        width: parent.width - 2 * margin

        readonly property date first: {
            const d = new Date(root.now);
            return new Date(d.getFullYear(), d.getMonth() + root.monthOffset, 1);
        }
        readonly property int daysIn: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
        readonly property int lead: (first.getDay() + 6) % 7

        Item {
            id: monthTitle
            y: 3 * mm
            width: parent.width
            height: 8 * mm
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ["January","February","March","April","May","June","July","August","September","October","November","December"][monthPage.first.getMonth()] + " " + monthPage.first.getFullYear()
                font.pixelSize: 4.2 * mm
                font.bold: true
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5 * mm
                Text { text: "‹"; font.pixelSize: 6 * mm; MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; onClicked: root.monthOffset -= 1 } }
                Text { text: "›"; font.pixelSize: 6 * mm; opacity: root.monthOffset < 0 ? 1 : 0.3
                       MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; onClicked: if (root.monthOffset < 0) root.monthOffset += 1 } }
            }
        }

        Row {
            id: weekdays
            anchors.top: monthTitle.bottom
            anchors.topMargin: 2 * mm
            width: parent.width
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Text { width: weekdays.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 2.6 * mm; color: "#707070" }
            }
        }

        Grid {
            id: grid
            anchors.top: weekdays.bottom
            anchors.topMargin: 1 * mm
            columns: 7
            width: parent.width
            Repeater {
                model: 42
                Item {
                    readonly property int dayNum: index - monthPage.lead + 1
                    readonly property bool inMonth: dayNum >= 1 && dayNum <= monthPage.daysIn
                    readonly property double dayStart: new Date(monthPage.first.getFullYear(), monthPage.first.getMonth(), dayNum).getTime()
                    readonly property int count: inMonth ? (root.counts[H.dayKey(dayStart)] || 0) : 0
                    width: grid.width / 7
                    height: index >= 35 && monthPage.lead + monthPage.daysIn <= 35 ? 0 : 11 * mm
                    visible: height > 0
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 0.4 * mm
                        color: "transparent"
                        border.color: "black"
                        border.width: inMonth && dayStart === root.selectedDay ? 2 : 0
                    }
                    Text {
                        visible: inMonth
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 1.5 * mm
                        text: dayNum
                        font.pixelSize: 3.4 * mm
                        font.bold: dayStart === H.startOfDay(root.now)
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 7 * mm
                        spacing: 0.6 * mm
                        Repeater {
                            model: Math.min(count, 4)
                            Rectangle { width: 1.1 * mm; height: width; radius: width / 2; color: "black" }
                        }
                    }
                    MouseArea { anchors.fill: parent; enabled: inMonth; onClicked: root.showDay(dayStart) }
                }
            }
        }

        Rectangle { id: monthRule; anchors.top: grid.bottom; anchors.topMargin: 2 * mm; width: parent.width; height: 1; color: "#d9d9d9" }

        ListView {
            anchors.top: monthRule.bottom
            anchors.topMargin: 2 * mm
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            model: selectedList
            boundsBehavior: Flickable.StopAtBounds
            header: Text {
                height: 7 * mm
                text: H.dayTitle(root.selectedDay, root.now)
                font.pixelSize: 3 * mm
                font.bold: true
                color: "#707070"
            }
            delegate: DocRow {
                width: monthPage.width
                mm: root.mm
                name: model.name
                folder: model.folder
                page: model.page
                details: model.details
                thumb: model.thumb
                showThumb: root.thumbnails
                onTapped: root.openDocument(model.docId, model.page)
            }
        }
    }
}
