import QtQuick 2.15
import QtQuick.Window 2.15
// Renders History at the Move's screen size to OUT (env), then quits.
Window {
    readonly property bool land: Qt.application.arguments.indexOf("land") >= 0
    width: land ? 1696 : 954; height: land ? 954 : 1696; visible: true
    Loader {
        id: loader
        anchors.fill: parent
        source: "../../src/app/qml/History.qml"
        onLoaded: {
            if (Qt.application.arguments.indexOf("month") >= 0) item.mode = "month";
            if (Qt.application.arguments.indexOf("grid") >= 0) item.docView = "grid";
            shot.start();
        }
    }
    Timer {
        id: shot; interval: 800
        onTriggered: {
            if (Qt.application.arguments.indexOf("down") >= 0) loader.item.pageDown();
            grab.start();
        }
    }
    Timer {
        id: grab; interval: 300
        onTriggered: loader.item.grabToImage(function (r) { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length - 1]); Qt.quit(); })
    }
}
