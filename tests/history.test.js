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
  { t: t0 + 20 * MIN, ev: "change", id: "doc1", lo: t0, lm: t0 + 19 * MIN, p: 7 },
  { t: t0 + 30 * MIN, ev: "open", id: "doc2", lo: t0 + 29 * MIN, lm: t0 + 29 * MIN, p: 0 },
  { t: t0 + 40 * MIN, ev: "open", id: "gone", lo: t0 + 39 * MIN, lm: 0, p: 0 },
].map(JSON.stringify).join("\n") + "\n{half-written";
const events = H.parseLog(log);
assert.strictEqual(events.length, 4, "broken line skipped");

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
assert.deepStrictEqual(H.countsByDay(list), { 20261229: 2 });

const content = JSON.stringify({ cPages: { pages: [{ id: "p0" }, { id: "px", deleted: { value: 1 } }, { id: "p1" }] } });
assert.strictEqual(H.thumbnailFor(content, "/d", "doc1", 1), "file:///d/doc1.thumbnails/p1.png", "deleted pages skipped");
assert.strictEqual(H.thumbnailFor("", "/d", "doc1", 1), "");
console.log("history.test.js: all passed");
