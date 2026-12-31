import QtQuick 2.15
import net.asivery.CommandExecutor 1.0
import "History.js" as H

// History: which documents were opened on a day. Pick the day in a week strip
// (Day) or a calendar (Month); its documents show below as a list or a grid.
// Tap one to reopen it at the page you were on.
Rectangle {
    id: root
    anchors.fill: parent
    color: "white"

    signal close
    function unloading() {}

    // Sized from the short side so things keep their size when the screen turns.
    readonly property real mm: Math.min(width, height) / 91.8
    // Turned sideways: the day picker on the left, the documents on the right.
    readonly property bool landscape: width > height
    readonly property real paneW: landscape ? Math.round(width * 0.45) : width
    readonly property real rightX: landscape ? paneW : 0
    readonly property real rightW: width - rightX
    readonly property real margin: 4 * mm
    readonly property string dataDir: "/home/root/.local/share/remarkable/xochitl"
    readonly property string logFile: "/home/root/.local/share/rmhistory/log.jsonl"
    readonly property string configDir: "/home/root/.config/rmhistory"
    readonly property double dayMs: 86400000

    property var counts: ({})
    property double now: Date.now()
    property string mode: "day"          // day | month
    property string docView: "list"      // list | grid
    property double selectedDay: H.startOfDay(Date.now())
    property bool thumbnails: true
    property string grouping: "once"     // once (each document once a day) | every (every open)
    property string kindFilter: "all"    // all | read | edited
    property var all: []                 // every open, newest first, with cover and kind
    property var shown: []               // all, grouped and filtered as chosen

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
        thumbnails = sh("test -f " + configDir + "/no-thumbnails && echo no").trim() !== "no";
        const saved = sh("cat " + configDir + "/doc-view " + configDir + "/grouping " + configDir + "/filter 2>/dev/null").split("\n");
        for (const v of saved) {
            const w = v.trim();
            if (w === "grid" || w === "list") docView = w;
            if (w === "once" || w === "every") grouping = w;
            if (w === "all" || w === "read" || w === "edited") kindFilter = w;
        }

        const docs = H.parseLibrary(sh("cd " + dataDir + " && for f in *.metadata; do echo \"@@${f%.metadata}\"; cat \"$f\"; echo; done"));
        const list = H.sessions(H.parseLog(sh("cat " + logFile + " 2>/dev/null")), docs, now);
        const ids = [];
        for (const e of list) if (ids.indexOf(e.id) < 0) ids.push(e.id);
        if (ids.length) {
            const contents = H.parseLibrary(sh("cd " + dataDir + " && for id in " + ids.join(" ") +
                                               "; do echo \"@@$id\"; cat \"$id.content\" 2>/dev/null; echo; done"));
            const thumbs = thumbnails ? H.parseThumbLists(sh("cd " + dataDir + " && for id in " + ids.join(" ") +
                                               "; do echo \"$id $(ls $id.thumbnails 2>/dev/null | tr '\\n' ' ')\"; done")) : {};
            for (const e of list) {
                e.kind = H.fileType(contents[e.id] || "");
                e.cover = thumbnails ? H.coverFor(contents[e.id] || "", dataDir, e.id, e.page, thumbs[e.id]) : "";
            }
        }
        all = list;
        refilter();
    }

    function refilter() {
        shown = H.onlyKind(grouping === "once" ? H.oncePerDay(all) : all, kindFilter);
        counts = H.countsByDay(shown);
        showDay(selectedDay);
    }

    function setting(file, value) {
        sh("mkdir -p " + configDir + " && echo " + value + " > " + configDir + "/" + file);
    }

    function showDay(dayStart) {
        selectedDay = H.startOfDay(dayStart);
        selected.clear();
        const key = H.dayKey(selectedDay);
        for (const e of shown) {
            if (H.dayKey(e.opened) !== key) continue;
            selected.append({ docId: e.id, name: e.name, folder: e.folder, page: e.page,
                              details: H.details(e), cover: e.cover || "", kind: e.kind || "" });
        }
        docs.firstRow = 0;
    }

    function setDocView(v) { docView = v; setting("doc-view", v); }
    function setGrouping(v) { grouping = v; setting("grouping", v); refilter(); }
    function setKindFilter(v) { kindFilter = v; setting("filter", v); refilter(); }

    function pageDown() { docs.go(docs.firstRow + docs.step); }   // used by tests/preview

    function openDocument(docId, page) {
        sh("echo 'urmHistoryOpen:" + docId + "," + page + "' > /run/xovi-mb");
        root.close();
    }

    // Monday of the week holding a day.
    function weekStart(dayStart) {
        const d = new Date(dayStart);
        return H.startOfDay(dayStart - ((d.getDay() + 6) % 7) * dayMs + dayMs / 2);
    }

    ListModel { id: selected }

    Component.onCompleted: load()

    // ---------------------------------------------------------------- header
    Item {
        id: header
        x: margin
        y: margin
        width: root.paneW - 2 * margin
        height: 10 * mm

        Row {
            id: back
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2.5 * mm
            Icon { name: "arrow_left"; width: 6 * mm; height: width; anchors.verticalCenter: parent.verticalCenter }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "History"; font.pixelSize: 6 * mm; font.bold: true }
        }
        MouseArea { anchors.fill: back; anchors.margins: -3 * mm; onClicked: root.close() }

        Segmented {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            mm: root.mm
            options: [["day", "Day"], ["month", "Month"]]
            value: root.mode
            onPicked: (v) => root.mode = v
        }
    }

    // -------------------------------------------------- day: the week strip
    Item {
        id: weekBar
        visible: root.mode === "day"
        anchors.top: header.bottom
        anchors.topMargin: 3 * mm
        x: margin
        width: root.paneW - 2 * margin
        height: visible ? 15 * mm : 0

        readonly property double monday: root.weekStart(root.selectedDay)
        readonly property bool thisWeek: monday >= root.weekStart(H.startOfDay(root.now))

        Icon {
            id: prevWeek
            name: "chevron_left"
            width: 6 * mm; height: width
            anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; anchors.margins: -3 * mm
                        onClicked: root.showDay(root.selectedDay - 7 * root.dayMs + root.dayMs / 2) }
        }
        Icon {
            id: nextWeek
            name: "chevron_right"
            width: 6 * mm; height: width
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            opacity: weekBar.thisWeek ? 0.25 : 1
            MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; enabled: !weekBar.thisWeek
                        onClicked: root.showDay(Math.min(H.startOfDay(root.now), root.selectedDay + 7 * root.dayMs + root.dayMs / 2)) }
        }
        Row {
            anchors.left: prevWeek.right
            anchors.right: nextWeek.left
            anchors.leftMargin: 2 * mm
            anchors.rightMargin: 2 * mm
            height: parent.height
            Repeater {
                model: 7
                Item {
                    readonly property double dayStart: H.startOfDay(weekBar.monday + index * root.dayMs + root.dayMs / 2)
                    readonly property int opens: root.counts[H.dayKey(dayStart)] || 0
                    readonly property bool isSelected: dayStart === root.selectedDay
                    readonly property bool isToday: dayStart === H.startOfDay(root.now)
                    readonly property bool future: dayStart > H.startOfDay(root.now)
                    width: parent.width / 7
                    height: parent.height
                    opacity: future ? 0.3 : 1
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "MTWTFSS"[index]
                        font.pixelSize: 2.6 * mm
                        color: "#707070"
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3.6 * mm
                        width: 6.6 * mm
                        height: width
                        radius: width / 2
                        color: isSelected ? "black" : "transparent"
                        border.color: "black"
                        border.width: isToday && !isSelected ? 2 : 0
                        Text {
                            anchors.centerIn: parent
                            text: new Date(dayStart).getDate()
                            font.pixelSize: 3.4 * mm
                            font.bold: isSelected || isToday
                            color: isSelected ? "white" : "black"
                        }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 11.6 * mm
                        spacing: 0.6 * mm
                        Repeater {
                            model: Math.min(opens, 3)
                            Rectangle { width: 1.1 * mm; height: width; radius: width / 2; color: "black" }
                        }
                    }
                    MouseArea { anchors.fill: parent; enabled: !future; onClicked: root.showDay(dayStart) }
                }
            }
        }
    }

    // ----------------------------------------------- month: the calendar
    Item {
        id: monthBar
        objectName: "monthBar"
        visible: root.mode === "month"
        anchors.top: header.bottom
        anchors.topMargin: 3 * mm
        x: margin
        width: root.paneW - 2 * margin
        height: visible ? monthTitle.height + weekdays.height + grid.height + 3 * mm : 0

        readonly property date first: {
            const d = new Date(root.selectedDay);
            return new Date(d.getFullYear(), d.getMonth(), 1);
        }
        readonly property int daysIn: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
        readonly property int lead: (first.getDay() + 6) % 7
        readonly property int rows: Math.ceil((lead + daysIn) / 7)
        // Landscape: shrink the day cells so the whole month fits the height.
        readonly property real cellH: root.landscape
            ? Math.min(10 * mm, (root.height - y - margin - monthTitle.height - weekdays.height - 6 * mm) / rows)
            : 10 * mm
        readonly property bool thisMonth: first.getFullYear() === new Date(root.now).getFullYear() && first.getMonth() === new Date(root.now).getMonth()

        Item {
            id: monthTitle
            width: parent.width
            height: 8 * mm
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ["January","February","March","April","May","June","July","August","September","October","November","December"][monthBar.first.getMonth()] + " " + monthBar.first.getFullYear()
                font.pixelSize: 4.2 * mm
                font.bold: true
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5 * mm
                Icon { name: "chevron_left"; width: 6 * mm; height: width
                       MouseArea { anchors.fill: parent; anchors.margins: -3 * mm
                                   onClicked: root.showDay(new Date(monthBar.first.getFullYear(), monthBar.first.getMonth() - 1, 1).getTime()) } }
                Icon { name: "chevron_right"; width: 6 * mm; height: width; opacity: monthBar.thisMonth ? 0.25 : 1
                       MouseArea { anchors.fill: parent; anchors.margins: -3 * mm; enabled: !monthBar.thisMonth
                                   onClicked: root.showDay(Math.min(H.startOfDay(root.now), new Date(monthBar.first.getFullYear(), monthBar.first.getMonth() + 1, 1).getTime())) } }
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
                model: monthBar.rows * 7
                Item {
                    readonly property int dayNum: index - monthBar.lead + 1
                    readonly property bool inMonth: dayNum >= 1 && dayNum <= monthBar.daysIn
                    readonly property double dayStart: new Date(monthBar.first.getFullYear(), monthBar.first.getMonth(), dayNum).getTime()
                    readonly property int opens: inMonth ? (root.counts[H.dayKey(dayStart)] || 0) : 0
                    readonly property bool future: dayStart > H.startOfDay(root.now)
                    width: grid.width / 7
                    height: monthBar.cellH
                    opacity: future ? 0.3 : 1
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 0.4 * mm
                        color: inMonth && dayStart === root.selectedDay ? "black" : "transparent"
                    }
                    Text {
                        visible: inMonth
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 1.4 * mm
                        text: dayNum
                        font.pixelSize: 3.4 * mm
                        font.bold: dayStart === H.startOfDay(root.now)
                        color: inMonth && dayStart === root.selectedDay ? "white" : "black"
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: monthBar.cellH - 3.4 * mm
                        spacing: 0.6 * mm
                        Repeater {
                            model: Math.min(opens, 4)
                            Rectangle { width: 1.1 * mm; height: width; radius: width / 2
                                        color: dayStart === root.selectedDay ? "white" : "black" }
                        }
                    }
                    MouseArea { anchors.fill: parent; enabled: inMonth && !future; onClicked: root.showDay(dayStart) }
                }
            }
        }
    }

    // ------------------------------------- the selected day's documents
    Rectangle {
        id: rule
        x: root.landscape ? root.paneW : margin
        y: root.landscape ? margin : (root.mode === "day" ? weekBar.y + weekBar.height : monthBar.y + monthBar.height) + 1 * mm
        width: root.landscape ? 1 : parent.width - 2 * margin
        height: root.landscape ? parent.height - 2 * margin : 1
        color: "#d9d9d9"
    }

    Item {
        id: dayHeader
        x: root.rightX + margin
        y: root.landscape ? margin : rule.y + 1
        width: root.rightW - 2 * margin
        height: 10 * mm
        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: viewButtons.left
            anchors.rightMargin: 2 * mm
            elide: Text.ElideRight
            text: H.dayTitle(root.selectedDay, root.now, true) +
                  (selected.count ? "  ·  " + selected.count +
                   (root.grouping === "once" ? (selected.count === 1 ? " document" : " documents")
                                             : (selected.count === 1 ? " open" : " opens")) : "")
            font.pixelSize: 3.2 * mm
            font.bold: true
            color: "#505050"
        }
        Row {
            id: viewButtons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1 * mm
            Repeater {
                model: [["list", "list"], ["grid", "grid"]]
                Rectangle {
                    width: 7 * mm
                    height: width
                    color: root.docView === modelData[0] ? "#e6e6e6" : "transparent"
                    border.color: root.docView === modelData[0] ? "black" : "transparent"
                    border.width: 2
                    Icon { anchors.centerIn: parent; name: modelData[1]; width: 4.6 * mm; height: width }
                    MouseArea { anchors.fill: parent; onClicked: root.setDocView(modelData[0]) }
                }
            }
        }
    }

    Item {
        id: filters
        anchors.top: dayHeader.bottom
        x: root.rightX + margin
        width: root.rightW - 2 * margin
        height: 8 * mm
        Segmented {
            anchors.left: parent.left
            anchors.top: parent.top
            mm: root.mm
            buttonHeight: 5.5
            fontSize: 2.5
            options: [["all", "All", 10], ["read", "Read", 11], ["edited", "Edited", 13]]
            value: root.kindFilter
            onPicked: (v) => root.setKindFilter(v)
        }
        Segmented {
            anchors.right: parent.right
            anchors.top: parent.top
            mm: root.mm
            buttonHeight: 5.5
            fontSize: 2.5
            options: [["once", "Once", 11], ["every", "Every open", 19]]
            value: root.grouping
            onPicked: (v) => root.setGrouping(v)
        }
    }

    Item {
        id: docs
        objectName: "docs"
        anchors.top: filters.bottom
        anchors.bottom: parent.bottom
        anchors.bottomMargin: margin
        x: root.rightX + margin
        width: root.rightW - 2 * margin

        // Paging instead of scrolling: the view shows whole rows only, and
        // Up / Down move 70% of them (at least one), rounded to whole rows.
        readonly property bool gridMode: root.docView === "grid"
        readonly property int perRow: gridMode ? 3 : 1
        readonly property real viewWidth: width - (paging ? pager.width + 2 * mm : 0)
        readonly property real gap: 3 * mm
        readonly property real rowHeight: gridMode ? ((viewWidth - 2 * gap) / 3) * 4 / 3 + 16 * mm + gap : 15 * mm
        readonly property int rows: Math.ceil(selected.count / perRow)
        readonly property int visibleRows: Math.max(1, Math.floor((height + (gridMode ? gap : 0)) / rowHeight))
        readonly property int step: Math.max(1, Math.round(visibleRows * 0.7))
        readonly property int lastFirst: Math.max(0, rows - visibleRows)
        readonly property bool paging: rows > visibleRows
        property int firstRow: 0

        function go(row) { firstRow = Math.max(0, Math.min(lastFirst, row)); }
        onGridModeChanged: firstRow = 0

        Item {
            id: viewport
            width: docs.viewWidth
            height: docs.visibleRows * docs.rowHeight - (docs.gridMode ? docs.gap : 0)
            clip: true

            Column {
                id: rowsView
                visible: !docs.gridMode
                y: -docs.firstRow * docs.rowHeight
                width: parent.width
                Repeater {
                    model: selected
                    DocRow {
                        width: viewport.width
                        mm: root.mm
                        name: model.name
                        folder: model.folder
                        page: model.page
                        details: model.details
                        thumb: model.cover
                        kind: model.kind
                        showThumb: root.thumbnails
                        onTapped: root.openDocument(model.docId, model.page)
                    }
                }
            }

            Flow {
                id: tilesView
                visible: docs.gridMode
                y: -docs.firstRow * docs.rowHeight
                width: parent.width
                spacing: docs.gap
                Repeater {
                    model: selected
                    Tile {
                        width: (viewport.width - 2 * docs.gap) / 3
                        height: docs.rowHeight - docs.gap
                        mm: root.mm
                        name: model.name
                        details: model.details
                        thumb: model.cover
                        kind: model.kind
                        showThumb: root.thumbnails
                        onTapped: root.openDocument(model.docId, model.page)
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: viewport
            property real startX
            property real startY
            onPressed: (m) => { startX = m.x; startY = m.y; }
            onReleased: (m) => {
                const dx = m.x - startX, dy = m.y - startY;
                if (Math.abs(dy) > 8 * mm && Math.abs(dy) > Math.abs(dx)) {
                    if (docs.paging) docs.go(docs.firstRow + (dy < 0 ? docs.step : -docs.step));
                    return;
                }
                if (Math.abs(dx) > 4 * mm || Math.abs(dy) > 4 * mm) return;
                const view = docs.gridMode ? tilesView : rowsView;
                const p = mapToItem(view, m.x, m.y);
                const item = view.childAt(p.x, p.y);
                if (item && item.tapped) item.tapped();
            }
        }

        PageButtons {
            id: pager
            visible: docs.paging
            mm: root.mm
            anchors.right: parent.right
            anchors.top: parent.top
            height: viewport.height
            atStart: docs.firstRow === 0
            atEnd: docs.firstRow >= docs.lastFirst
            position: (docs.firstRow * docs.perRow + 1) + "–" +
                      Math.min(selected.count, (docs.firstRow + docs.visibleRows) * docs.perRow) + "\nof " + selected.count
            onGoTop: docs.go(0)
            onGoUp: docs.go(docs.firstRow - docs.step)
            onGoDown: docs.go(docs.firstRow + docs.step)
            onGoEnd: docs.go(docs.lastFirst)
        }

        Text {
            visible: selected.count === 0
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: !root.all.length ? "Nothing recorded yet.\nOpen a document, then come back here."
                  : root.kindFilter === "read" ? "Nothing only read on this day."
                  : root.kindFilter === "edited" ? "Nothing edited on this day."
                  : "Nothing opened on this day."
            font.pixelSize: 3.4 * mm
            color: "#707070"
        }
    }
}
