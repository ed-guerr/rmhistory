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
    property var groups: []          // [{title, items}] for the grid
    property var titleCounts: ({})   // day title -> opens that day
    property int documentCount: 0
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
        const g = [], tc = {}, docsSeen = {};
        for (const e of list) {
            const row = { day: H.dayTitle(e.opened, now), dayKey: H.dayKey(e.opened), docId: e.id,
                          name: e.name, folder: e.folder, page: e.page,
                          details: H.details(e), thumb: e.thumb || "" };
            dayList.append(row);
            if (!g.length || g[g.length - 1].title !== row.day) g.push({ title: row.day, dayKey: row.dayKey, items: [] });
            g[g.length - 1].items.push(row);
            tc[row.day] = (tc[row.day] || 0) + 1;
            docsSeen[e.id] = true;
        }
        groups = g;
        titleCounts = tc;
        documentCount = Object.keys(docsSeen).length;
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
        if (mode === "grid") {
            for (let i = 0; i < groups.length; i++) {
                if (groups[i].dayKey <= key) { gridView.contentY = gridRepeater.itemAt(i).y; return; }
            }
            return;
        }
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

        Row {
            id: back
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2.5 * mm
            Icon {
                name: "arrow_left"
                width: 6 * mm
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "History"
                font.pixelSize: 6 * mm
                font.bold: true
            }
        }
        MouseArea {
            anchors.fill: back
            anchors.margins: -3 * mm
            onClicked: root.close()
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: [["list", "List"], ["grid", "Grid"], ["month", "Month"]]
                Rectangle {
                    width: 13 * mm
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
        visible: root.mode === "list" || root.mode === "grid"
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

        Text {
            id: summary
            anchors.top: rule.bottom
            anchors.topMargin: 2 * mm
            text: dayList.count + (dayList.count === 1 ? " open" : " opens") + "  ·  " +
                  root.documentCount + (root.documentCount === 1 ? " document" : " documents")
            font.pixelSize: 2.8 * mm
            color: "#707070"
            visible: dayList.count > 0
        }

        ListView {
            id: listView
            visible: root.mode === "list"
            anchors.top: summary.bottom
            anchors.topMargin: 1 * mm
            anchors.bottom: parent.bottom
            anchors.right: listBar.left
            anchors.rightMargin: 1 * mm
            anchors.left: parent.left
            clip: true
            model: dayList
            boundsBehavior: Flickable.StopAtBounds
            section.property: "day"
            section.delegate: Item {
                width: listView.width
                height: 8 * mm
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1 * mm
                    text: section
                    font.pixelSize: 3 * mm
                    font.bold: true
                    color: "#707070"
                }
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1 * mm
                    anchors.right: parent.right
                    text: root.titleCounts[section] || ""
                    font.pixelSize: 3 * mm
                    color: "#707070"
                }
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

        Flickable {
            id: gridView
            visible: root.mode === "grid"
            anchors.top: summary.bottom
            anchors.topMargin: 1 * mm
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: listBar.left
            anchors.rightMargin: 1 * mm
            clip: true
            contentHeight: gridColumn.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: gridColumn
                width: gridView.width
                Repeater {
                    id: gridRepeater
                    model: root.groups
                    Column {
                        width: gridColumn.width
                        Item {
                            width: parent.width
                            height: 8 * mm
                            Text {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 1.5 * mm
                                text: modelData.title
                                font.pixelSize: 3 * mm
                                font.bold: true
                                color: "#707070"
                            }
                            Text {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 1.5 * mm
                                anchors.right: parent.right
                                text: modelData.items.length
                                font.pixelSize: 3 * mm
                                color: "#707070"
                            }
                        }
                        Flow {
                            width: parent.width
                            spacing: 3 * mm
                            Repeater {
                                model: modelData.items
                                Tile {
                                    width: (gridColumn.width - 2 * 3 * mm) / 3
                                    mm: root.mm
                                    name: modelData.name
                                    details: modelData.details
                                    thumb: modelData.thumb
                                    showThumb: root.thumbnails
                                    onTapped: root.openDocument(modelData.docId, modelData.page)
                                }
                            }
                        }
                    }
                }
            }
        }

        ScrollBar {
            id: listBar
            mm: root.mm
            anchors.top: summary.bottom
            anchors.topMargin: 1 * mm
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            target: root.mode === "grid" ? gridView : listView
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
                Icon { name: "chevron_left"; width: 6 * mm; height: width
                       MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; onClicked: root.monthOffset -= 1 } }
                Icon { name: "chevron_right"; width: 6 * mm; height: width; opacity: root.monthOffset < 0 ? 1 : 0.3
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
            id: monthList
            anchors.top: monthRule.bottom
            anchors.topMargin: 2 * mm
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: monthBar.left
            anchors.rightMargin: 1 * mm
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
                width: monthList.width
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
    
        ScrollBar {
            id: monthBar
            mm: root.mm
            anchors.top: monthRule.bottom
            anchors.topMargin: 2 * mm
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            target: monthList
        }
    }
}
