.pragma library
// History's data: the recorder's log plus the library's metadata, turned
// into one entry per time a document was opened. Plain JavaScript, so it can
// be tested off the device (tests/history.test.js).

var DAY_MS = 24 * 60 * 60 * 1000;

// "Edited" means the document changed more than this long after it was
// opened: opening alone also touches lastModified.
var EDIT_GRACE_MS = 5000;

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
        if (e.lm > e.lo + EDIT_GRACE_MS) s.lastChange = Math.max(s.lastChange, e.lm);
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

function dayTitle(ms, now) {
    var d = new Date(ms);
    var label = WEEKDAYS[d.getDay()] + " " + d.getDate() + " " + MONTHS[d.getMonth()].substring(0, 3);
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
    if (entry.minutes >= 1) parts.push(entry.minutes + " min");
    if (entry.edited) parts.push("edited");
    return parts.join("  ·  ");
}

// Page index -> thumbnail file, from the document's .content page list.
function thumbnailFor(contentText, dataDir, docId, page) {
    try {
        var content = typeof contentText === "string" ? JSON.parse(contentText) : contentText;
        var pages = (content.cPages && content.cPages.pages) || [];
        var live = [];
        for (var i = 0; i < pages.length; i++) if (!pages[i].deleted) live.push(pages[i]);
        var p = live[Math.min(Math.max(page, 0), live.length - 1)];
        if (p && p.id) return "file://" + dataDir + "/" + docId + ".thumbnails/" + p.id + ".png";
    } catch (e) { /* no content file */ }
    return "";
}

if (typeof module !== "undefined") {
    module.exports = { parseLog: parseLog, parseLibrary: parseLibrary, sessions: sessions,
        dayKey: dayKey, countsByDay: countsByDay, dayTitle: dayTitle, details: details,
        thumbnailFor: thumbnailFor, folderPath: folderPath, startOfDay: startOfDay };
}
