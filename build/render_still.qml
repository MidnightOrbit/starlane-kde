// Renders one still frame of the Starlane scene at an exact size.
// Used by build/render_stills.py:  qml render_still.qml -- <scene dir> <out> <w> <h> <accentA> <accentB> <accentC>
import QtQuick
import QtQuick.Window

Window {
    id: win
    width: 320; height: 180
    visible: true
    color: "black"

    readonly property var args: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)

    Loader {
        id: loader
        source: win.args[0] + "/SpaceScene.qml"
        onLoaded: {
            item.width = Number(win.args[2])
            item.height = Number(win.args[3])
            item.accentA = win.args[4]
            item.accentB = win.args[5]
            item.accentC = win.args[6]
            item.speed = 0            // frozen at startTime, identical at every size
            item.running = false
            item.hyperJumps = false
            grabber.start()
        }
    }

    // give the cached bg/planet passes a few frames to render first
    Timer {
        id: grabber
        interval: 1500
        onTriggered: loader.item.grabToImage(function (r) {
            if (!r.saveToFile(win.args[1])) { console.error("save failed"); Qt.exit(1) }
            Qt.exit(0)
        }, Qt.size(Number(win.args[2]), Number(win.args[3])))
    }
}
