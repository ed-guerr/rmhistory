// node tests/history.test.js — checks History.js's data logic off the device.
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const src = fs.readFileSync(path.join(__dirname, "../src/app/qml/History.js"), "utf8").replace(".pragma library", "");
const m = { exports: {} };
new Function("module", src)(m);
const H = m.exports;

const MIN = 60000;
const t0 = new Date(2026, 11, 29, 9, 0).getTime();          // Tue 29 Dec 09:00
const library = [
  "@@doc1\n" + JSON.stringify({ visibleName: "Q1 planning", parent: "fold", type: "DocumentType" }),
  "@@fold\n" + JSON.stringify({ visibleName: "Work", parent: "", type: "CollectionType" }),
  "@@doc2\n" + '{\n "visibleName": "Report",\n "parent": "",\n "type": "DocumentType",\n}',
  "@@gone\n" + JSON.stringify({ visibleName: "Old", parent: "trash", type: "DocumentType" }),
].join("\n");
const docs = H.parseLibrary(library);
assert.strictEqual(docs.doc2.visibleName, "Report", "trailing comma tolerated");

const log = [
  { t: t0 + 1 * MIN, ev: "open", id: "doc1", lo: t0, lm: t0 - 1000, p: 3, name: "Q1 planning" },
  { t: t0 + 10 * MIN, ev: "change", id: "doc1", lo: t0, lm: t0 + 10 * MIN, p: 6 },   // lastModified alone: not an edit
  { t: t0 + 19 * MIN, ev: "edit", id: "doc1", lo: t0, lm: t0 + 19 * MIN, p: 7 },
  { t: t0 + 30 * MIN, ev: "open", id: "doc2", lo: t0 + 29 * MIN, lm: t0 + 29 * MIN + 9000, p: 0 },  // touched 9 s after opening
  { t: t0 + 40 * MIN, ev: "open", id: "gone", lo: t0 + 39 * MIN, lm: 0, p: 0 },
].map(JSON.stringify).join("\n") + "\n{half-written";
const events = H.parseLog(log);
assert.strictEqual(events.length, 5, "broken line skipped");

const list = H.sessions(events, docs, t0 + 60 * MIN);
assert.deepStrictEqual(list.map(s => s.id), ["doc2", "doc1"], "newest first, trashed left out");
const q1 = list[1];
assert.strictEqual(q1.folder, "Work");
assert.strictEqual(q1.page, 7, "latest page");
assert.strictEqual(q1.edited, true);
assert.strictEqual(q1.minutes, 19, "open until its last change");
assert.strictEqual(list[0].edited, false, "opening alone is not an edit");
assert.strictEqual(list[0].folder, "My files");

const now = new Date(2026, 11, 30, 10, 0).getTime();
assert.ok(H.dayTitle(t0, now).startsWith("Yesterday · Tuesday 29 Dec"));
assert.ok(H.dayTitle(now, now).startsWith("Today"));
assert.strictEqual(H.details(q1), "9:00  ·  19 min  ·  edited");
assert.strictEqual(H.details(list[0]), "9:29  ·  read");

// Once per day: three opens of one document become one entry.
const again = [
  { id: "a", opened: t0 + 120 * MIN, page: 9, minutes: 5, edited: false, name: "A" },
  { id: "b", opened: t0 + 90 * MIN, page: 1, minutes: 0, edited: false, name: "B" },
  { id: "a", opened: t0 + 60 * MIN, page: 4, minutes: 10, edited: true, name: "A" },
  { id: "a", opened: t0 - 20 * 60 * MIN, page: 2, minutes: 3, edited: false, name: "A" },  // the day before
];
const once = H.oncePerDay(again);
assert.deepStrictEqual(once.map(e => [e.id, e.opens]), [["a", 2], ["b", 1], ["a", 1]]);
assert.strictEqual(once[0].page, 9, "latest open's page");
assert.strictEqual(once[0].minutes, 15, "times added up");
assert.strictEqual(once[0].edited, true, "edited if any open edited");
assert.ok(H.details(once[0]).includes("2 opens"));
assert.deepStrictEqual(H.onlyKind(once, "edited").map(e => e.id), ["a"]);
assert.deepStrictEqual(H.onlyKind(once, "read").map(e => e.id), ["b", "a"]);
assert.strictEqual(H.onlyKind(once, "all").length, 3);
assert.deepStrictEqual(H.countsByDay(list), { 20261229: 2 });

// Covers: the library's rule, newer and older page-list formats, fallbacks.
const B = "file:///d/doc1.thumbnails/";
const newer = { coverPageNumber: -1, cPages: { pages: [{ id: "p0" }, { id: "px", deleted: { value: 1 } }, { id: "p1" }] } };
assert.strictEqual(H.coverFor(newer, "/d", "doc1", 1, ["p0.png", "p1.png"]), B + "p1.png", "last visited; deleted pages skipped");
assert.strictEqual(H.coverFor({ ...newer, coverPageNumber: 0 }, "/d", "doc1", 1, ["p0.png", "p1.png"]), B + "p0.png", "first page");
const older = JSON.stringify({ coverPageNumber: 0, fileType: "pdf", pages: ["a", "b", "c"] });
assert.strictEqual(H.coverFor(older, "/d", "doc1", 2, ["a.png"]), B + "a.png", "older pages list");
assert.strictEqual(H.coverFor(older, "/d", "doc1", 2, ["zz.png"]), B + "zz.png", "any existing picture");
assert.strictEqual(H.coverFor(older, "/d", "doc1", 2, []), "", "none at all");
assert.strictEqual(H.coverFor("", "/d", "doc1", 0, ["q.png"]), B + "q.png", "no content file");
assert.deepStrictEqual(H.parseThumbLists("doc1 a.png b.png\ndoc2\n"), { doc1: ["a.png", "b.png"], doc2: [] });
assert.strictEqual(H.fileType(older), "PDF");
console.log("history.test.js: all passed");
