import QtQuick 2.15

// Instead of scrolling: Top, Up, where you are, Down, End, down the side.
// Up and Down move about 70% of a screen, whole rows at a time, so part of
// what you saw stays in view. Each tap is one redraw.
Item {
    id: col
    property real mm: 10
    property bool atStart: true
    property bool atEnd: true
    property string position          // e.g. "8–14 of 23"
    signal goTop
    signal goUp
    signal goDown
    signal goEnd

    width: 9 * mm
    // Too short for four buttons (the month view): just Up and Down.
    readonly property bool compact: height < 4 * width * 1.15 + 6 * mm

    component PageButton: Rectangle {
        id: b
        property string iconName
        property bool enabledButton: true
        signal hit
        width: col.width
        height: col.width * 1.15
        color: "white"
        border.color: enabledButton ? "black" : "#c8c8c8"
        border.width: 2
        radius: 1 * col.mm
        Icon {
            anchors.centerIn: parent
            name: b.iconName
            width: 5.5 * col.mm
            height: width
            opacity: b.enabledButton ? 1 : 0.25
        }
        MouseArea { anchors.fill: parent; enabled: b.enabledButton; onClicked: b.hit() }
    }

    Column {
        id: topPair
        anchors.top: parent.top
        width: parent.width
        spacing: 2 * col.mm
        PageButton { iconName: "to_top"; visible: !col.compact; enabledButton: !col.atStart; onHit: col.goTop() }
        PageButton { iconName: "chevron_up"; enabledButton: !col.atStart; onHit: col.goUp() }
    }

    Text {
        anchors.centerIn: parent
        visible: col.height > 4 * col.width * 1.15 + 4 * col.mm + 2 * implicitHeight
        width: parent.width + 2 * col.mm
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: col.position
        font.pixelSize: 2.4 * col.mm
        lineHeight: 1.1
        color: "#505050"
    }

    Column {
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 2 * col.mm
        PageButton { iconName: "chevron_down"; enabledButton: !col.atEnd; onHit: col.goDown() }
        PageButton { iconName: "to_end"; visible: !col.compact; enabledButton: !col.atEnd; onHit: col.goEnd() }
    }
}
