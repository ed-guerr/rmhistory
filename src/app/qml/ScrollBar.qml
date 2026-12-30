import QtQuick 2.15

// A thin bar on the right of a list: where you are and how much there is.
// Drag it to jump. Hidden when everything fits on the screen.
Item {
    id: bar
    property Flickable target
    property real mm: 10
    width: 3 * mm
    visible: target && target.visibleArea.heightRatio < 1

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 0.5 * bar.mm
        height: parent.height
        color: "#e2e2e2"
    }
    Rectangle {
        id: handle
        anchors.horizontalCenter: parent.horizontalCenter
        width: 1.2 * bar.mm
        radius: width / 2
        color: "black"
        height: Math.max(6 * bar.mm, bar.height * (bar.target ? bar.target.visibleArea.heightRatio : 1))
        y: bar.target ? Math.min(bar.height - height, bar.target.visibleArea.yPosition * bar.height) : 0
    }
    MouseArea {
        anchors.fill: parent
        anchors.leftMargin: -2 * bar.mm
        function jump(y) {
            const t = bar.target;
            const frac = Math.max(0, Math.min(1, (y - handle.height / 2) / (bar.height - handle.height)));
            t.contentY = t.originY + frac * Math.max(0, t.contentHeight - t.height);
        }
        onPressed: (m) => jump(m.y)
        onPositionChanged: (m) => jump(m.y)
    }
}
