import QtQuick
import QtQml
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

Item {
    id: view
    implicitWidth: 340
    implicitHeight: 560
    // lives in the visual tree so it inherits the live colour scheme
    Theme { id: liveTheme }
    property Theme theme: liveTheme
    property int rate: 2000
    property bool showFrame: true
    property string gpuId: "gpu/gpu0"
    property string diskTempId: ""
    property var fanIds: []

    // ---------------------------------------------------------------- sensors
    Sensors.Sensor { id: cpuLoad;  sensorId: "cpu/all/usage";               updateRateLimit: view.rate }
    Sensors.Sensor { id: cpuTemp;  sensorId: "cpu/all/averageTemperature";  updateRateLimit: view.rate }
    Sensors.Sensor { id: cpuFreq;  sensorId: "cpu/all/averageFrequency";    updateRateLimit: view.rate }
    Sensors.Sensor { id: gpuLoad;  sensorId: view.gpuId + "/usage";              updateRateLimit: view.rate }
    Sensors.Sensor { id: gpuTemp;  sensorId: view.gpuId + "/temperature";        updateRateLimit: view.rate }
    Sensors.Sensor { id: gpuPower; sensorId: view.gpuId + "/power";              updateRateLimit: view.rate }
    Sensors.Sensor { id: gpuFreq;  sensorId: view.gpuId + "/coreFrequency";      updateRateLimit: view.rate }
    Sensors.Sensor { id: memPct;   sensorId: "memory/physical/usedPercent"; updateRateLimit: view.rate }
    Sensors.Sensor { id: memUsed;  sensorId: "memory/physical/used";        updateRateLimit: view.rate }
    Sensors.Sensor { id: memTotal; sensorId: "memory/physical/total";       updateRateLimit: 60000 }
    Sensors.Sensor { id: vramPct;  sensorId: view.gpuId + "/usedPercent";        updateRateLimit: view.rate }
    Sensors.Sensor { id: vramUsed; sensorId: view.gpuId + "/usedVram";           updateRateLimit: view.rate }
    Sensors.Sensor { id: vramTot;  sensorId: view.gpuId + "/totalVram";          updateRateLimit: 60000 }
    Sensors.Sensor { id: nvmeTemp; sensorId: view.diskTempId; updateRateLimit: 3000 }
    // any number of fan sensors; the readout shows the fastest one
    Instantiator {
        id: fans
        model: view.fanIds
        delegate: Sensors.Sensor { required property string modelData; sensorId: modelData; updateRateLimit: 3000 }
    }
    property int fanTick: 0
    Timer { interval: 3000; running: view.visible && view.fanIds.length > 0; repeat: true; onTriggered: view.fanTick++ }
    function maxFan() {
        fanTick // re-evaluate periodically
        let f = 0
        for (let i = 0; i < fans.count; ++i) { const o = fans.objectAt(i); if (o) f = Math.max(f, Number(o.value) || 0) }
        return f
    }
    Sensors.Sensor { id: netDown;  sensorId: "network/all/download";        updateRateLimit: view.rate }
    Sensors.Sensor { id: netUp;    sensorId: "network/all/upload";          updateRateLimit: view.rate }
    Sensors.Sensor { id: uptime;   sensorId: "os/system/uptime";            updateRateLimit: 30000 }

    function num(s) { const v = Number(s.value); return isNaN(v) ? NaN : v }
    function fmtUptime(sec) {
        if (isNaN(sec)) return "--"
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
        return (d > 0 ? d + "d " : "") + h + "h " + (m < 10 ? "0" : "") + m + "m"
    }
    function fmtRate(b) {
        if (isNaN(b)) return "--"
        const u = ["B/s", "KiB/s", "MiB/s", "GiB/s"]; let i = 0
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++ }
        return (b < 10 && i > 0 ? b.toFixed(1) : Math.round(b)) + " " + u[i]
    }
    function fmtGiB(bytes) { return isNaN(bytes) ? "--" : (bytes / 1073741824).toFixed(1) }

    Timer {
        interval: view.rate; running: view.visible; repeat: true; triggeredOnStart: true
        onTriggered: {
            netGraph.push([Math.max(0, num(netDown) || 0), Math.max(0, num(netUp) || 0)])
            loadGraph.push([Math.max(0, num(cpuLoad) || 0), Math.max(0, num(gpuLoad) || 0)])
            blip.restart()
        }
    }

    HudFrame { anchors.fill: parent; visible: view.showFrame; theme: view.theme }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        anchors.topMargin: 14
        spacing: 10

        // ---- header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                id: dot
                width: 7; height: 7; radius: 3.5
                color: view.theme.teal
                SequentialAnimation on opacity {
                    id: blip; running: false
                    NumberAnimation { to: 1; duration: 60 }
                    NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.OutQuad }
                }
            }
            Text {
                text: "SYSTEM TELEMETRY"
                color: view.theme.text
                font.family: view.theme.labelFont; font.pixelSize: 16; font.weight: Font.DemiBold; font.letterSpacing: 3
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "UP " + view.fmtUptime(view.num(uptime))
                color: view.theme.dim
                font.family: view.theme.labelFont; font.pixelSize: 13; font.letterSpacing: 1.5
            }
        }
        Rectangle {
            Layout.fillWidth: true; height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(view.theme.teal, 0.55) }
                GradientStop { position: 1; color: Qt.alpha(view.theme.teal, 0.0) }
            }
        }

        // ---- gauges
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 16
            spacing: 12
            RingGauge {
                Layout.fillWidth: true; Layout.preferredHeight: 138
                title: "CPU"
                load: view.num(cpuLoad) || 0
                temp: view.num(cpuTemp)
                warm: 65; hot: 85; tempMax: 95
                subtitle: isNaN(view.num(cpuFreq)) ? "" : (view.num(cpuFreq) / 1000).toFixed(2) + " GHz"
                theme: view.theme
            }
            RingGauge {
                Layout.fillWidth: true; Layout.preferredHeight: 138
                title: "GPU"
                load: view.num(gpuLoad) || 0
                temp: view.num(gpuTemp)
                warm: 65; hot: 82; tempMax: 95
                subtitle: (isNaN(view.num(gpuPower)) ? "" : Math.round(view.num(gpuPower)) + " W")
                          + (isNaN(view.num(gpuFreq)) ? "" : "  ·  " + Math.round(view.num(gpuFreq)) + " MHz")
                theme: view.theme
            }
        }

        // ---- memory bars
        BarMeter {
            Layout.fillWidth: true
            label: "MEMORY"
            percent: view.num(memPct) || 0
            valueText: view.fmtGiB(view.num(memUsed)) + " / " + view.fmtGiB(view.num(memTotal)) + " GiB"
            theme: view.theme
        }
        BarMeter {
            Layout.fillWidth: true
            label: "VRAM"
            percent: view.num(vramPct) || 0
            valueText: view.fmtGiB(view.num(vramUsed)) + " / " + view.fmtGiB(view.num(vramTot)) + " GiB"
            theme: view.theme
        }

        // ---- small stat tiles
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8
            Repeater {
                model: [
                    { k: "DISK", v: isNaN(view.num(nvmeTemp)) ? "--" : Math.round(view.num(nvmeTemp)) + "°C",
                      c: view.theme.tempColor(view.num(nvmeTemp), 55, 70) },
                    { k: "FANS", v: view.fanIds.length === 0 ? "--" : (function () { const f = Math.round(view.maxFan())
                                                   return f > 0 ? f + " rpm" : "idle" })(),
                      c: view.theme.text },
                    { k: "GPU PWR", v: isNaN(view.num(gpuPower)) ? "--" : Math.round(view.num(gpuPower)) + " W",
                      c: view.theme.text }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 46
                    color: Qt.alpha(view.theme.teal, 0.05)
                    border.color: Qt.alpha(view.theme.teal, 0.14)
                    border.width: 1
                    Column {
                        anchors.centerIn: parent
                        spacing: -2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.k
                            color: view.theme.dim
                            font.family: view.theme.labelFont; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 2
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.v
                            color: modelData.c
                            font.family: view.theme.numberFont; font.pixelSize: 16
                        }
                    }
                }
            }
        }

        // ---- load history
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            Text { text: "LOAD"; color: view.theme.dim; font.family: view.theme.labelFont; font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 2 }
            Item { Layout.fillWidth: true }
            Text { text: "● CPU"; color: view.theme.teal; font.family: view.theme.labelFont; font.pixelSize: 12 }
            Text { text: "● GPU"; color: view.theme.amber; font.family: view.theme.labelFont; font.pixelSize: 12 }
        }
        Sparkline {
            id: loadGraph
            Layout.fillWidth: true; Layout.preferredHeight: 44
            maxValue: 100
            colors: [view.theme.teal, view.theme.amber]
            accent: view.theme.teal
        }

        // ---- network
        RowLayout {
            Layout.fillWidth: true
            Text { text: "NETWORK"; color: view.theme.dim; font.family: view.theme.labelFont; font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 2 }
            Item { Layout.fillWidth: true }
            Text { text: "↓ " + view.fmtRate(view.num(netDown)); color: view.theme.teal; font.family: view.theme.numberFont; font.pixelSize: 13 }
            Text { text: "↑ " + view.fmtRate(view.num(netUp)); color: view.theme.amber; font.family: view.theme.numberFont; font.pixelSize: 13; Layout.leftMargin: 8 }
        }
        Sparkline {
            id: netGraph
            Layout.fillWidth: true; Layout.preferredHeight: 44
            colors: [view.theme.teal, view.theme.amber]
            accent: view.theme.teal
        }
        Item { Layout.fillHeight: true }
    }
}
