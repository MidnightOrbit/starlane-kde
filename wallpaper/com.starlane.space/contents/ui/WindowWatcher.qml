// Reports whether a maximised or fullscreen window is covering the desktop,
// so the wallpaper can stop animating and save GPU time.
import QtQuick
import QtQml
import QtQuick.Window
import org.kde.kwindowsystem
import org.kde.taskmanager as TaskManager

Item {
    id: watcher
    // true only when a maximised/fullscreen window covers THIS screen and
    // the desktop isn't being shown
    readonly property bool covered: coveringCount > 0 && !KWindowSystem.showingDesktop
    property int coveringCount: 0

    TaskManager.VirtualDesktopInfo { id: vdInfo }
    TaskManager.ActivityInfo { id: actInfo }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        filterByScreen: true
        screenGeometry: Qt.rect(watcher.Screen.virtualX, watcher.Screen.virtualY, watcher.Screen.width, watcher.Screen.height)
        virtualDesktop: vdInfo.currentDesktop
        activity: actInfo.currentActivity
    }

    function recount() {
        let n = 0
        for (let i = 0; i < inst.count; ++i) {
            const o = inst.objectAt(i)
            if (o && o.covers) n++
        }
        coveringCount = n
    }

    Instantiator {
        id: inst
        model: tasks
        delegate: QtObject {
            readonly property bool covers: (model.IsMaximized === true || model.IsFullScreen === true)
                                           && model.IsMinimized !== true
            onCoversChanged: Qt.callLater(watcher.recount)
        }
        onObjectAdded: Qt.callLater(watcher.recount)
        onObjectRemoved: Qt.callLater(watcher.recount)
    }
}
