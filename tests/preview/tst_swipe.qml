import QtQuick 2.15
import QtTest 1.15

// Swipes page the day's documents; a tap still opens one.
Item {
    id: screen
    width: 954; height: 1696
    Loader { id: loader; anchors.fill: parent; source: "../../src/app/qml/History.qml" }
    SignalSpy { id: closed; target: loader.item; signalName: "close" }

    TestCase {
        name: "swipe"; when: windowShown
        function find(item, name) {
            if (item.objectName === name) return item;
            for (let i = 0; i < item.children.length; i++) {
                const f = find(item.children[i], name); if (f) return f;
            }
            return null;
        }
        function findDocs(item) { return find(item, "docs"); }
        function init() {
            screen.width = 954; screen.height = 1696;
            loader.item.mode = "day";
            wait(300);
            loader.item.docView = "list";
            findDocs(loader.item).go(0);
            closed.clear();
            wait(200);
        }
        function test_swipe() {
            const docs = findDocs(loader.item);
            verify(docs && docs.paging, "a long day pages");
            const x = docs.x + 300, y = docs.y + 500;
            compare(docs.firstRow, 0);
            mouseDrag(loader.item, x, y, 0, -300);            // swipe up: next
            compare(docs.firstRow, docs.step, "swipe up moves down");
            mouseDrag(loader.item, x, y, 0, 300);             // swipe down: back
            compare(docs.firstRow, 0, "swipe down moves up");
            mouseDrag(loader.item, x, y, 0, 300);             // at the start: stays
            compare(docs.firstRow, 0);
            mouseDrag(loader.item, x, y, 300, -60);           // sideways: nothing
            compare(docs.firstRow, 0);
            compare(closed.count, 0, "no swipe opened a document");
            mouseClick(loader.item, x, y);                    // tap opens
            compare(closed.count, 1, "a tap opens the document");
        }
        function test_grid() {
            loader.item.docView = "grid";
            wait(300);
            const docs = findDocs(loader.item);
            const x = docs.x + 150, y = docs.y + 200;
            mouseDrag(loader.item, x, y, 0, -300);
            compare(docs.firstRow, docs.step, "grid: swipe up moves down");
            mouseClick(loader.item, x, y);
            compare(closed.count, 1, "grid: a tap opens the cover");
        }
        // Turned sideways: same sizes, documents on the right, whole month fits.
        function test_landscape() {
            const h = loader.item, mmPortrait = h.mm;
            screen.width = 1696; screen.height = 954;
            wait(300);
            verify(h.landscape);
            compare(h.mm, mmPortrait, "things keep their size");
            const docs = findDocs(h);
            verify(docs.x > h.width * 0.4, "documents on the right");
            verify(docs.visibleRows >= 3, "at least 3 rows show: " + docs.visibleRows);
            h.mode = "month";
            wait(300);
            const month = find(h, "monthBar");
            verify(month.y + month.height <= h.height, "the whole month fits");
            verify(month.x + month.width <= docs.x, "calendar left of the documents");
            const x = docs.x + 300, y = docs.y + 200;
            mouseDrag(h, x, y, 0, -300);
            compare(docs.firstRow, docs.step, "landscape: swipe pages");
            mouseClick(h, x, y);
            compare(closed.count, 1, "landscape: a tap opens");
        }
    }
}
