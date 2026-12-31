import QtQuick 2.15

// One opened document: thumbnail, name, folder and page, time and duration.
Item {
    id: row
    property real mm: 10
    property string name
    property string folder
    property int page
    property string details
    property string thumb
    property bool showThumb: true
    property string kind          // shown when there is no picture: PDF, EPUB, Notebook
    signal tapped

    height: 15 * mm

    Rectangle {
        id: box
        x: 0
        y: (row.height - height) / 2
        width: 9 * row.mm
        height: 12 * row.mm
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
            text: row.kind
            font.pixelSize: 2 * row.mm
            color: "#9a9a9a"
        }
        Image {
            id: pic
            anchors.fill: parent
            anchors.margins: 1
            visible: row.showThumb && row.thumb !== "" && status === Image.Ready
            source: row.showThumb ? row.thumb : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: width
        }
    }

    Column {
        anchors.left: box.right
        anchors.leftMargin: 3 * row.mm
        anchors.right: chevron.left
        anchors.rightMargin: 2 * row.mm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0.6 * row.mm

        Text {
            width: parent.width
            text: row.name
            font.pixelSize: 3.4 * row.mm
            font.bold: true
            elide: Text.ElideRight
            color: "black"
        }
        Text {
            width: parent.width
            text: row.folder + "  ·  page " + (row.page + 1)
            font.pixelSize: 2.6 * row.mm
            elide: Text.ElideRight
            color: "#707070"
        }
        Text {
            width: parent.width
            text: row.details
            font.pixelSize: 2.6 * row.mm
            color: "#707070"
        }
    }

    Icon {
        id: chevron
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        name: "chevron_right"
        width: 4 * row.mm
        height: width
        opacity: 0.6
    }

    MouseArea {
        anchors.fill: parent
        onClicked: row.tapped()
    }
}
