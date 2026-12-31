.pragma library
// History's data: the recorder's log plus the library's metadata, turned
// into one entry per time a document was opened. Plain JavaScript, so it can
// be tested off the device (tests/history.test.js).

var DAY_MS = 24 * 60 * 60 * 1000;

// "Edited" comes from the recorder's "edit" entries: a page's ink file
// (.rm: strokes, typed text, highlights) changed. lastModified is not used:
// the tablet moves it seconds after any open, reading included.

function parseLog(text) {
    var events = [];
    var lines = (text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim();
        if (!line) continue;
        try { events.push(JSON.parse(line)); } catch (e) { /* a half-written line */ }
    }
    return events;
}

// Metadata files arrive as one text: "@@<id>\n<json>" blocks.
function parseLibrary(text) {
    var docs = {};
    var blocks = (text || "").split("@@");
    for (var i = 0; i < blocks.length; i++) {
        var block = blocks[i];
        var nl = block.indexOf("\n");
        if (nl < 0) continue;
        var id = block.substring(0, nl).trim();
        var body = block.substring(nl + 1).replace(/,(\s*})/, "$1");
        try { docs[id] = JSON.parse(body); } catch (e) { /* skip */ }
    }
    return docs;
}

function folderPath(docs, parentId) {
    var names = [];
    var seen = {};
    while (parentId && parentId !== "trash" && docs[parentId] && !seen[parentId]) {
        seen[parentId] = true;
        names.unshift(docs[parentId].visibleName || "");
        parentId = docs[parentId].parent;
    }
    return names.length ? names.join(" / ") : "My files";
}

// One entry per open: {id, name, folder, opened, page, edited, minutes}.
// Documents no longer in the library (deleted or trashed) are left out.
function sessions(events, docs, now) {
    var byKey = {};
    var order = [];
    for (var i = 0; i < events.length; i++) {
        var e = events[i];
        if (!e.lo) continue;
        var key = e.id + "@" + e.lo;
        var s = byKey[key];
        if (!s) {
            s = byKey[key] = { id: e.id, opened: e.lo, page: e.p, lastChange: 0, lastTurn: 0, name: e.name };
            order.push(s);
        }
        s.page = e.p;
        if (e.ev === "page") s.lastTurn = Math.max(s.lastTurn, e.t);
        if (e.ev === "edit") s.lastChange = Math.max(s.lastChange, e.t);
        if (e.name) s.name = e.name;
    }
    order.sort(function (a, b) { return b.opened - a.opened; });

    var out = [];
    for (var j = 0; j < order.length; j++) {
        var s2 = order[j];
        var doc = docs[s2.id];
        if (!doc || doc.parent === "trash" || doc.deleted) continue;
        // Open until the last edit or page turn, but never past the next open.
        var next = j > 0 ? order[j - 1].opened : (now || Infinity);
        var end = Math.min(Math.max(s2.lastChange, s2.lastTurn), next);
        var minutes = end > s2.opened ? Math.round((end - s2.opened) / 60000) : 0;
        out.push({
            id: s2.id,
            name: doc.visibleName || s2.name || "Untitled",
            folder: folderPath(docs, doc.parent),
            opened: s2.opened,
            page: s2.page || 0,
            edited: s2.lastChange > 0,
            minutes: minutes
        });
    }
    return out;
}

// One entry per document per day: the latest open's time and page, how many
// times it was opened, the total time, and edited if any open edited it.
function oncePerDay(list) {
    var byKey = {};
    var out = [];
    for (var i = 0; i < list.length; i++) {          // newest first
        var e = list[i];
        var key = dayKey(e.opened) + "/" + e.id;
        var m = byKey[key];
        if (!m) {
            m = byKey[key] = {};
            for (var k in e) m[k] = e[k];
            m.opens = 1;
            out.push(m);
        } else {
            m.opens += 1;
            m.minutes += e.minutes;
            m.edited = m.edited || e.edited;
        }
    }
    return out;
}

// which: "all", "read" (opened, not changed) or "edited".
function onlyKind(list, which) {
    if (which !== "read" && which !== "edited") return list;
    var want = which === "edited";
    return list.filter(function (e) { return !!e.edited === want; });
}

function dayKey(ms) {
    var d = new Date(ms);
    return d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate();
}

function startOfDay(ms) {
    var d = new Date(ms);
    d.setHours(0, 0, 0, 0);
    return d.getTime();
}

// Counts of opens per day key, for the dots.
function countsByDay(list) {
    var counts = {};
    for (var i = 0; i < list.length; i++) {
        var k = dayKey(list[i].opened);
        counts[k] = (counts[k] || 0) + 1;
    }
    return counts;
}

var WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
var MONTHS = ["January", "February", "March", "April", "May", "June", "July",
              "August", "September", "October", "November", "December"];

function dayTitle(ms, now, short) {
    var d = new Date(ms);
    var weekday = WEEKDAYS[d.getDay()];
    var label = (short ? weekday.substring(0, 3) : weekday) + " " + d.getDate() + " " + MONTHS[d.getMonth()].substring(0, 3);
    var day = startOfDay(ms);
    if (day === startOfDay(now)) return "Today · " + label;
    if (day === startOfDay(startOfDay(now) - 1)) return "Yesterday · " + label;
    return label;
}

function clock(ms) {
    var d = new Date(ms);
    var m = d.getMinutes();
    return d.getHours() + ":" + (m < 10 ? "0" : "") + m;
}

function details(entry) {
    var parts = [clock(entry.opened)];
    if (entry.opens > 1) parts.push(entry.opens + " opens");
    if (entry.minutes >= 1) parts.push(entry.minutes + " min");
    parts.push(entry.edited ? "edited" : "read");
    return parts.join("  ·  ");
}

// The picture the library itself shows for a document: its cover setting
// (coverPageNumber 0 = first page, -1 = last page visited, n = page n),
// using that page's thumbnail if one exists, otherwise any thumbnail the
// device has made for it. Both page-list formats are read: cPages (newer)
// and a plain "pages" list of ids (older PDFs).
function pageIds(content) {
    var ids = [];
    if (content.cPages && content.cPages.pages) {
        var pages = content.cPages.pages;
        for (var i = 0; i < pages.length; i++) if (!pages[i].deleted && pages[i].id) ids.push(pages[i].id);
    } else if (content.pages) {
        for (var j = 0; j < content.pages.length; j++) {
            var p = content.pages[j];
            ids.push(typeof p === "string" ? p : (p && p.id) || "");
        }
    }
    return ids;
}

function coverFor(content, dataDir, docId, lastPage, existing) {
    var files = existing || [];
    var base = "file://" + dataDir + "/" + docId + ".thumbnails/";
    try {
        if (typeof content === "string") content = JSON.parse(content);
        var ids = pageIds(content || {});
        var cover = content ? content.coverPageNumber : 0;
        var index = cover === -1 ? lastPage : (cover > 0 ? cover : 0);
        var want = ids[Math.min(Math.max(index || 0, 0), ids.length - 1)];
        if (want && files.indexOf(want + ".png") >= 0) return base + want + ".png";
        if (ids.length && files.indexOf(ids[0] + ".png") >= 0) return base + ids[0] + ".png";
    } catch (e) { /* no or broken content file */ }
    return files.length ? base + files[0] : "";
}

// "<id> a.png b.png" lines -> {id: ["a.png", "b.png"]}
function parseThumbLists(text) {
    var out = {};
    var lines = (text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var parts = lines[i].trim().split(/\s+/);
        if (parts[0]) out[parts[0]] = parts.slice(1).filter(function (f) { return /\.png$/.test(f); });
    }
    return out;
}

function fileType(content) {
    try {
        if (typeof content === "string") content = JSON.parse(content);
        var t = (content && content.fileType) || "";
        return t === "pdf" ? "PDF" : t === "epub" ? "EPUB" : "Notebook";
    } catch (e) { return ""; }
}

if (typeof module !== "undefined") {
    module.exports = { parseLog: parseLog, parseLibrary: parseLibrary, sessions: sessions,
        dayKey: dayKey, countsByDay: countsByDay, dayTitle: dayTitle, details: details,
        oncePerDay: oncePerDay, onlyKind: onlyKind, coverFor: coverFor, parseThumbLists: parseThumbLists, fileType: fileType,
        folderPath: folderPath, startOfDay: startOfDay };
}
