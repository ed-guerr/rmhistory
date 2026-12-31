import QtQuick 2.15

// A row of joined buttons, one of them chosen (Day | Month).
Row {
    id: seg
    property real mm: 10
    property var options: []      // [[value, label], ...]
    property string value
    signal picked(string value)

    Repeater {
        model: seg.options
        Rectangle {
            width: 15 * seg.mm
            height: 6.5 * seg.mm
            color: seg.value === modelData[0] ? "black" : "white"
            border.color: "black"
            border.width: 2
            Text {
                anchors.centerIn: parent
                text: modelData[1]
                font.pixelSize: 2.9 * seg.mm
                color: seg.value === modelData[0] ? "white" : "black"
            }
            MouseArea { anchors.fill: parent; onClicked: seg.picked(modelData[0]) }
        }
    }
}
