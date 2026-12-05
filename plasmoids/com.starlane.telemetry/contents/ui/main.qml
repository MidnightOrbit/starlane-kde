import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property bool onDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
                                      || Plasmoid.formFactor === PlasmaCore.Types.MediaCenter
    Plasmoid.backgroundHints: onDesktop ? PlasmaCore.Types.NoBackground : PlasmaCore.Types.DefaultBackground
    preferredRepresentation: onDesktop ? fullRepresentation : compactRepresentation
    toolTipMainText: "Starlane Telemetry"
    toolTipSubText: "Click for full readout"

    compactRepresentation: CompactView {
        gpuId: Plasmoid.configuration.GpuSensor
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        onClicked: root.expanded = !root.expanded
    }
    fullRepresentation: TelemetryView {
        showFrame: root.onDesktop
        gpuId: Plasmoid.configuration.GpuSensor
        diskTempId: Plasmoid.configuration.DiskTempSensor
        fanIds: Plasmoid.configuration.FanSensors.split(",").filter(x => x.length > 0)
        Layout.minimumWidth: 300
        Layout.minimumHeight: 500
        Layout.preferredWidth: 340
        Layout.preferredHeight: 560
    }
}
