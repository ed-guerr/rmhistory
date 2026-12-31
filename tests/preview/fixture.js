.pragma library
// Made-up library and log for previews. Days are relative to now.
var DAY = 86400000;
function at(daysAgo, h, m) { var d = new Date(); d.setHours(h, m, 0, 0); return d.getTime() - daysAgo * DAY; }
var docs = [
  ["d1", "Q1 planning", "f1", "notebook"], ["d2", "The Design of Everyday Things", "f2", "pdf"],
  ["d3", "Morning news 2026-12-30", "f3", "pdf"], ["d4", "Bookshelf design notes", "f4", "pdf"],
  ["d5", "Journal December", "f5", "pdf"], ["d6", "Sketches", "", "notebook"], ["d7", "Meeting notes", "f1", "notebook"]];
// A long day today, for paging: ten more documents.
["Interview prep", "Reading list", "Budget 2027", "Trip notes", "Chess openings", "Recipes",
 "Paper: attention", "Garden plan", "Car service", "Gift ideas"].forEach(function (n, i) {
  docs.push(["x" + i, n, i % 2 ? "f1" : "", i % 3 ? "pdf" : "notebook"]);
});
var folders = [["f1", "Work"], ["f2", "Books"], ["f3", "Papers"], ["f4", "Projects"], ["f5", "Journal"]];
var opens = [["d2", 0, 11, 40, 141, 0], ["d1", 0, 10, 12, 7, 25], ["d2", 0, 9, 50, 140, 0], ["d3", 0, 8, 40, 1, 0], ["d5", 0, 7, 5, 29, 12], ["d7", 0, 6, 30, 2, 0],
  ["x0", 0, 5, 50, 2, 3], ["x1", 0, 5, 40, 11, 0], ["x2", 0, 5, 30, 1, 0], ["x3", 0, 5, 20, 6, 9],
  ["x4", 0, 5, 10, 0, 0], ["x5", 0, 5, 0, 3, 0], ["x6", 0, 4, 50, 8, 0], ["x7", 0, 4, 40, 1, 4],
  ["x8", 0, 4, 30, 0, 0], ["x9", 0, 4, 20, 2, 0],
  ["d2", 1, 21, 30, 139, 0], ["d4", 1, 14, 2, 3, 18], ["d6", 2, 16, 45, 14, 32], ["d1", 3, 9, 15, 4, 40]];
function answer(script) {
  if (script.indexOf("log.jsonl") >= 0) {
    return opens.map(function (o) {
      var lo = at(o[1], o[2], o[3]);
      var open = JSON.stringify({ t: lo + 60000, ev: "open", id: o[0], lo: lo, lm: lo + 9000, p: o[4] });
      return o[5] ? open + "\n" + JSON.stringify({ t: lo + o[5] * 60000, ev: "edit", id: o[0], lo: lo, lm: lo + o[5] * 60000, p: o[4] }) : open;
    }).join("\n") + "\n";
  }
  if (script.indexOf("*.metadata") >= 0) {
    var out = "";
    docs.forEach(function (d) { out += "@@" + d[0] + "\n" + JSON.stringify({ visibleName: d[1], parent: d[2], type: "DocumentType" }) + "\n"; });
    folders.forEach(function (f) { out += "@@" + f[0] + "\n" + JSON.stringify({ visibleName: f[1], parent: "", type: "CollectionType" }) + "\n"; });
    return out;
  }
  if (script.indexOf(".content") >= 0) {
    var c = "";
    docs.forEach(function (d) { c += "@@" + d[0] + "\n" + JSON.stringify({ fileType: d[3], coverPageNumber: 0, pages: ["p1"] }) + "\n"; });
    return c;
  }
  return "";
}
