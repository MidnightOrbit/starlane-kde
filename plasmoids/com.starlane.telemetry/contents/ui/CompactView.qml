// Panel readout: ◆ CPU 42°  ◆ GPU 46°  — colour shifts with temperature.
import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors
import org.kde.kirigami as Kirigami

RowLayout {
    id: c
    spacing: 14
    // bound directly on the root so it always follows the live colour scheme
    readonly property color accent: Kirigami.Theme.focusColor
    readonly property color accent2: Kirigami.Theme.neutralTextColor
    readonly property color hot: Kirigami.Theme.negativeTextColor
    readonly property color dim: Kirigami.Theme.disabledTextColor
    function tempColor(t, warm, hotT) {
        if (isNaN(t)) return dim
        if (t <= warm) return accent
        if (t >= hotT) return hot
        const mid = (warm + hotT) / 2
        if (t < mid) return Qt.tint(accent, Qt.rgba(accent2.r, accent2.g, accent2.b, (t - warm) / (mid - warm)))
        return Qt.tint(accent2, Qt.rgba(hot.r, hot.g, hot.b, (t - mid) / (hotT - mid)))
    }
    function loadColor(p) { return p < 70 ? accent : (p < 90 ? accent2 : hot) }
    signal clicked()
    property string gpuId: "gpu/gpu0"

    Sensors.Sensor { id: cpuTemp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuTemp; sensorId: c.gpuId + "/temperature";       updateRateLimit: 2000 }
    Sensors.Sensor { id: cpuLoad; sensorId: "cpu/all/usage";               updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuLoad; sensorId: c.gpuId + "/usage";              updateRateLimit: 2000 }

    Repeater {
        model: [
            { k: "CPU", t: cpuTemp, l: cpuLoad, warm: 65, hot: 85 },
            { k: "GPU", t: gpuTemp, l: gpuLoad, warm: 65, hot: 82 }
        ]
        delegate: RowLayout {
            required property var modelData
            readonly property real temp: Number(modelData.t.value)
            readonly property real load: Number(modelData.l.value)
            spacing: 5
            Rectangle {
                width: 6; height: 6; rotation: 45
                color: c.tempColor(parent.temp, modelData.warm, modelData.hot)
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                text: modelData.k
                color: c.dim
                font.family: "Rajdhani"; font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 1.5
            }
            Text {
                text: isNaN(parent.temp) ? "--" : Math.round(parent.temp) + "°"
                color: c.tempColor(parent.temp, modelData.warm, modelData.hot)
                font.family: "Exo 2"; font.pixelSize: 13; font.weight: Font.Medium
            }
            // tiny load bar
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 26; height: 3
                color: Qt.rgba(1, 1, 1, 0.08)
                Rectangle {
                    width: parent.width * Math.min(1, (isNaN(parent.parent.load) ? 0 : parent.parent.load) / 100)
                    height: parent.height
                    color: c.loadColor(parent.parent.load)
                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    TapHandler { onTapped: c.clicked() }
}
