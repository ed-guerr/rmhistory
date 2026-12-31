import QtQuick 2.15

// Grid view: one opened document as a large thumbnail with its name below.
Item {
    id: tile
    property real mm: 10
    property string name
    property string details
    property string thumb
    property bool showThumb: true
    property string kind          // shown when there is no picture: PDF, EPUB, Notebook
    signal tapped

    height: thumbBox.height + 16 * mm

    Rectangle {
        id: thumbBox
        width: parent.width
        height: width * 4 / 3
        color: "#efefef"
        border.color: "#d9d9d9"
        border.width: 1
        Text {
            anchors.centerIn: parent
            visible: !pic.visible
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            text: tile.kind
            font.pixelSize: 2.8 * tile.mm
            color: "#9a9a9a"
        }
        Image {
            id: pic
            anchors.fill: parent
            anchors.margins: 1
            visible: tile.showThumb && tile.thumb !== "" && status === Image.Ready
            source: tile.showThumb ? tile.thumb : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: width
        }
    }
    Text {
        id: title
        anchors.top: thumbBox.bottom
        anchors.topMargin: 1.5 * tile.mm
        width: parent.width
        text: tile.name
        font.pixelSize: 3 * tile.mm
        font.bold: true
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    Text {
        anchors.top: title.bottom
        anchors.topMargin: 0.5 * tile.mm
        width: parent.width
        text: tile.details
        font.pixelSize: 2.4 * tile.mm
        color: "#707070"
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    MouseArea { anchors.fill: parent; onClicked: tile.tapped() }
}
