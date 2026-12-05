import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: ChronoView {
        Layout.minimumWidth: 380
        Layout.minimumHeight: 180
        Layout.preferredWidth: 460
        Layout.preferredHeight: 200
    }
}
