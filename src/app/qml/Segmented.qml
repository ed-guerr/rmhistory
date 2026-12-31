import QtQuick 2.15

// A row of joined buttons, one of them chosen (Day | Month).
Row {
    id: seg
    property real mm: 10
    property var options: []      // [[value, label, width in mm (optional)], ...]
    property real buttonWidth: 15
    property real buttonHeight: 6.5
    property real fontSize: 2.9
    property string value
    signal picked(string value)

    Repeater {
        model: seg.options
        Rectangle {
            width: (modelData[2] || seg.buttonWidth) * seg.mm
            height: seg.buttonHeight * seg.mm
            color: seg.value === modelData[0] ? "black" : "white"
            border.color: "black"
            border.width: 2
            Text {
                anchors.centerIn: parent
                text: modelData[1]
                font.pixelSize: seg.fontSize * seg.mm
                color: seg.value === modelData[0] ? "white" : "black"
            }
            MouseArea { anchors.fill: parent; onClicked: seg.picked(modelData[0]) }
        }
    }
}
