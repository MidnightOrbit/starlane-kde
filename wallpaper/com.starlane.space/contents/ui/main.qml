import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

WallpaperItem {
    id: root

    // soft teal accent for "accent colour from wallpaper"
    accentColor: Kirigami.Theme.focusColor

    SpaceScene {
        anchors.fill: parent
        speed: root.configuration.Speed / 100
        nebulaIntensity: root.configuration.NebulaIntensity / 100
        starDensity: root.configuration.StarDensity / 100
        showPlanet: root.configuration.ShowPlanet
        showStarlane: root.configuration.ShowStarlane
        hyperJumps: root.configuration.HyperJumps
        fps: root.configuration.Fps
        panoOffset: root.configuration.PanoramaOffset
        panoSpan: root.configuration.PanoramaSpan
        accentA: Kirigami.Theme.focusColor
        accentB: Kirigami.Theme.neutralTextColor
        accentC: Kirigami.Theme.visitedLinkColor
        running: !(root.configuration.PauseWhenCovered && watcher.item && watcher.item.covered)
    }

    // Loaded separately so that if the task-manager module is unavailable
    // (e.g. in the lock screen greeter) the wallpaper itself still works.
    Loader {
        id: watcher
        active: root.configuration.PauseWhenCovered
        source: "WindowWatcher.qml"
    }
}
