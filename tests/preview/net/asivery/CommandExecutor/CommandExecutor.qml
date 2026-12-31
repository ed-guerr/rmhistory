import QtQuick 2.15
// Stand-in for the tablet's command module: answers History's shell
// commands with made-up documents (tests/preview/fixture.js).
import "../../../fixture.js" as F
QtObject {
    function executeCommand(cmd, args) {
        return JSON.stringify({ stdout: F.answer(args[1] || ""), stderr: "" });
    }
}
