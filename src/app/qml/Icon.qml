import QtQuick 2.15

// One of the reMarkable's own icons (qrc:/ark/icons/NAME). If that can't be
// loaded, the .svg name is tried, and failing that a plain drawn shape, so a
// button is never a blank or a box.
Item {
    id: icon
    property string name
    property color color: "black"
    width: 24
    height: 24

    property int attempt: 0
    readonly property var sources: ["qrc:/ark/icons/" + name, "qrc:/ark/icons/" + name + ".svg", ":/ark/icons/" + name + ".svg"]

    Image {
        id: img
        anchors.fill: parent
        source: icon.attempt < icon.sources.length ? icon.sources[icon.attempt] : ""
        sourceSize.width: width
        sourceSize.height: height
        fillMode: Image.PreserveAspectFit
        onStatusChanged: if (status === Image.Error) icon.attempt += 1
    }

    // Fallback: arrows and chevrons drawn by hand.
    Canvas {
        anchors.fill: parent
        visible: icon.attempt >= icon.sources.length
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.strokeStyle = icon.color;
            c.lineWidth = Math.max(2, width / 10);
            c.lineCap = "round";
            c.lineJoin = "round";
            const w = width, h = height;
            c.beginPath();
            if (icon.name.indexOf("right") >= 0) {
                c.moveTo(w * 0.38, h * 0.2); c.lineTo(w * 0.68, h * 0.5); c.lineTo(w * 0.38, h * 0.8);
            } else if (icon.name === "arrow_left") {
                c.moveTo(w * 0.45, h * 0.22); c.lineTo(w * 0.18, h * 0.5); c.lineTo(w * 0.45, h * 0.78);
                c.moveTo(w * 0.18, h * 0.5); c.lineTo(w * 0.85, h * 0.5);
            } else {
                c.moveTo(w * 0.62, h * 0.2); c.lineTo(w * 0.32, h * 0.5); c.lineTo(w * 0.62, h * 0.8);
            }
            c.stroke();
        }
    }
}
