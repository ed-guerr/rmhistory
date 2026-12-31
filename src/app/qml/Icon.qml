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

    property bool drawn: false
    readonly property var sources: ["qrc:/ark/icons/" + name, "qrc:/ark/icons/" + name + ".svg"]
    property int attempt: 0

    readonly property bool drawOnly: name === "to_top" || name === "to_end"

    function tryNext() {
        if (drawOnly) { img.source = ""; drawn = true; canvas.requestPaint(); return; }
        if (attempt < sources.length) img.source = sources[attempt];
        else { img.source = ""; drawn = true; canvas.requestPaint(); }
    }
    onNameChanged: { attempt = 0; drawn = false; tryNext(); }
    Component.onCompleted: tryNext()

    Image {
        id: img
        anchors.fill: parent
        visible: !icon.drawn
        sourceSize.width: width
        sourceSize.height: height
        fillMode: Image.PreserveAspectFit
        onStatusChanged: if (status === Image.Error) { icon.attempt += 1; icon.tryNext(); }
    }

    // Fallback shapes, drawn by hand.
    Canvas {
        id: canvas
        anchors.fill: parent
        visible: icon.drawn
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.strokeStyle = icon.color;
            c.fillStyle = icon.color;
            c.lineWidth = Math.max(2, width / 10);
            c.lineCap = "round";
            c.lineJoin = "round";
            const w = width, h = height;
            c.beginPath();
            if (icon.name === "to_top" || icon.name === "chevron_up") {
                const top = icon.name === "to_top";
                c.moveTo(w * 0.2, h * (top ? 0.66 : 0.62)); c.lineTo(w * 0.5, h * (top ? 0.36 : 0.32)); c.lineTo(w * 0.8, h * (top ? 0.66 : 0.62));
                if (top) { c.moveTo(w * 0.2, h * 0.2); c.lineTo(w * 0.8, h * 0.2); }
            } else if (icon.name === "to_end" || icon.name === "chevron_down") {
                const end = icon.name === "to_end";
                c.moveTo(w * 0.2, h * (end ? 0.34 : 0.38)); c.lineTo(w * 0.5, h * (end ? 0.64 : 0.68)); c.lineTo(w * 0.8, h * (end ? 0.34 : 0.38));
                if (end) { c.moveTo(w * 0.2, h * 0.8); c.lineTo(w * 0.8, h * 0.8); }
            } else if (icon.name === "list") {
                for (let i = 0; i < 3; i++) {
                    const y = h * (0.25 + i * 0.25);
                    c.moveTo(w * 0.15, y); c.lineTo(w * 0.85, y);
                }
            } else if (icon.name === "grid") {
                const s = w * 0.3, g = w * 0.12;
                for (let r = 0; r < 2; r++) for (let k = 0; k < 2; k++)
                    c.rect(w * 0.14 + k * (s + g), h * 0.14 + r * (s + g), s, s);
            } else if (icon.name.indexOf("right") >= 0) {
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
