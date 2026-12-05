// Starlane Control — colour schemes, performance presets and scene options.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import "palettes.js" as Palettes

PlasmoidItem {
    id: root
    toolTipMainText: "Starlane Control"
    toolTipSubText: "Colour schemes, presets and scene options"
    Plasmoid.icon: "starlane"

    readonly property string ctl: decodeURIComponent(Qt.resolvedUrl("../code/starlane-ctl").toString().replace("file://", ""))
    readonly property color accent: Kirigami.Theme.focusColor
    readonly property color accent2: Kirigami.Theme.neutralTextColor
    readonly property color dim: Kirigami.Theme.disabledTextColor

    // --------------------------------------------------------------- state
    property string scheme: ""
    property bool warp: true
    property var wall: ({})
    property bool busy: false
    function wallVal(k, def) {
        const v = wall[k]
        if (v === undefined || v === "") return def
        if (v === "true") return true
        if (v === "false") return false
        const n = Number(v); return isNaN(n) ? v : n
    }
    readonly property string preset: {
        const f = wallVal("Fps", 30)
        return f >= 50 ? "cinematic" : (f <= 20 ? "eco" : "balanced")
    }

    // --------------------------------------------------------------- shell runner
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        property var callbacks: ({})
        onNewData: (source, data) => {
            const cb = callbacks[source]
            delete callbacks[source]
            disconnectSource(source)
            if (cb) cb(data["stdout"] || "")
        }
        function run(cmd, cb) {
            // make each command unique so repeated clicks still run
            const src = cmd + " #" + Date.now() + Math.random()
            callbacks[src] = cb
            connectSource(src)
        }
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function ctlRun(args, cb) { exec.run("bash " + q(ctl) + " " + args, cb) }
    function refresh() {
        ctlRun("get", out => {
            try {
                const o = JSON.parse(out.trim())
                scheme = o.scheme; warp = o.warp; wall = o.wall || {}
            } catch (e) { console.warn("starlane-ctl get:", e, out) }
        })
    }
    function setWall(k, v) {
        const w = Object.assign({}, wall); w[k] = String(v); wall = w
        ctlRun("wall " + k + " " + v)
    }

    onExpandedChanged: if (expanded) refresh()
    Component.onCompleted: refresh()

    // --------------------------------------------------------------- compact
    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.85; height: width
            source: "starlane"
            active: parent.containsMouse
        }
    }

    // --------------------------------------------------------------- popup
    fullRepresentation: Item {
        Layout.preferredWidth: 440
        Layout.preferredHeight: 610
        Layout.minimumWidth: 400
        Layout.minimumHeight: 560

        component SectionLabel: RowLayout {
            property alias text: lbl.text
            Layout.fillWidth: true
            Layout.topMargin: 6
            spacing: 8
            Rectangle { width: 6; height: 6; rotation: 45; color: root.accent }
            Text {
                id: lbl
                color: root.dim
                font.family: "Rajdhani"; font.pixelSize: 14; font.weight: Font.DemiBold; font.letterSpacing: 3
            }
            Rectangle {
                Layout.fillWidth: true; height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(root.accent, 0.4) }
                    GradientStop { position: 1; color: Qt.alpha(root.accent, 0) }
                }
            }
        }

        component HudToggle: RowLayout {
            property alias text: t.text
            property bool checked: false
            signal toggled(bool on)
            Layout.fillWidth: true
            Text {
                id: t; Layout.fillWidth: true
                color: Kirigami.Theme.textColor
                font.family: "Exo 2"; font.pixelSize: 14
            }
            PC3.Switch {
                checked: parent.checked
                onToggled: parent.toggled(checked)
            }
        }

        component HudSlider: ColumnLayout {
            property alias text: t.text
            property alias from: s.from
            property alias to: s.to
            property real value: 100
            property string suffix: "%"
            signal moved(real v)
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Text { id: t; Layout.fillWidth: true; color: Kirigami.Theme.textColor; font.family: "Exo 2"; font.pixelSize: 14 }
                Text { text: Math.round(s.value) + parent.parent.suffix; color: root.accent; font.family: "Exo 2"; font.pixelSize: 13 }
            }
            PC3.Slider {
                id: s
                Layout.fillWidth: true
                stepSize: 5
                value: parent.value
                onPressedChanged: if (!pressed) parent.moved(value)
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 8

            // ---- header
            RowLayout {
                spacing: 10
                Kirigami.Icon { source: "starlane"; Layout.preferredWidth: 34; Layout.preferredHeight: 34 }
                ColumnLayout {
                    spacing: -4
                    Text { text: "STARLANE"; color: Kirigami.Theme.textColor; font.family: "Orbitron"; font.pixelSize: 18; font.letterSpacing: 6 }
                    Text { text: "CONTROL"; color: root.accent; font.family: "Rajdhani"; font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 5 }
                }
            }

            // ---- colour schemes
            SectionLabel { text: "COLOUR SCHEME" }
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: Palettes.palettes
                    delegate: Rectangle {
                        id: tile
                        required property var modelData
                        readonly property bool current: root.scheme === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        color: modelData.background
                        border.width: current ? 2 : 1
                        border.color: current ? modelData.primary : (ma.containsMouse ? Qt.alpha(modelData.primary, 0.6) : Qt.alpha(modelData.primary, 0.22))
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        // mini nebula: three soft blobs in the palette colours
                        Repeater {
                            model: [ { c: tile.modelData.primary, x: 0.18, y: 0.30, s: 34 },
                                     { c: tile.modelData.tertiary, x: 0.55, y: 0.18, s: 26 },
                                     { c: tile.modelData.secondary, x: 0.80, y: 0.45, s: 18 } ]
                            Rectangle {
                                required property var modelData
                                x: tile.width * modelData.x - width / 2; y: tile.height * modelData.y - height / 2
                                width: modelData.s; height: width; radius: width / 2
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.alpha(modelData.c, 0.0) }
                                    GradientStop { position: 0.5; color: Qt.alpha(modelData.c, 0.55) }
                                    GradientStop { position: 1; color: Qt.alpha(modelData.c, 0.0) }
                                }
                            }
                        }
                        Text {
                            anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 7
                            text: tile.modelData.name.toUpperCase()
                            color: "#e6eef5"
                            font.family: "Rajdhani"; font.pixelSize: 14; font.weight: Font.DemiBold; font.letterSpacing: 2
                        }
                        Rectangle {
                            visible: tile.current
                            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
                            width: 7; height: 7; rotation: 45; color: tile.modelData.primary
                        }
                        MouseArea {
                            id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.scheme = tile.modelData.id; root.ctlRun("scheme " + tile.modelData.id) }
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignRight
                text: syncMa.busy ? "SYNCING…" : "▸ APPLY PALETTE TO LOGIN SCREEN"
                color: syncMa.containsMouse ? root.accent : root.dim
                font.family: "Rajdhani"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 2
                MouseArea {
                    id: syncMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    property bool busy: false
                    onClicked: { busy = true; root.ctlRun("login-sync", () => busy = false) }
                }
            }

            // ---- performance
            SectionLabel { text: "PERFORMANCE" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [ { id: "cinematic", t: "CINEMATIC", s: "60 fps" },
                             { id: "balanced",  t: "BALANCED",  s: "30 fps" },
                             { id: "eco",       t: "ECO",       s: "15 fps · calm" } ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool on: root.preset === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        color: on ? Qt.alpha(root.accent, 0.18) : (pma.containsMouse ? Qt.alpha(root.accent, 0.08) : "transparent")
                        border.width: 1
                        border.color: on ? root.accent : Qt.alpha(root.accent, 0.25)
                        Column {
                            anchors.centerIn: parent
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t
                                   color: on ? root.accent : Kirigami.Theme.textColor
                                   font.family: "Rajdhani"; font.pixelSize: 14; font.weight: Font.DemiBold; font.letterSpacing: 2 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.s
                                   color: root.dim; font.family: "Exo 2"; font.pixelSize: 11 }
                        }
                        MouseArea {
                            id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const fps = { cinematic: 60, balanced: 30, eco: 15 }[modelData.id]
                                const w = Object.assign({}, root.wall)
                                w.Fps = String(fps); w.HyperJumps = modelData.id === "eco" ? "false" : "true"
                                root.wall = w
                                root.ctlRun("preset " + modelData.id)
                            }
                        }
                    }
                }
            }

            // ---- scene
            SectionLabel { text: "SCENE" }
            HudToggle { text: "Planets and moons"; checked: root.wallVal("ShowPlanet", true); onToggled: on => root.setWall("ShowPlanet", on) }
            HudToggle { text: "Starlane traffic"; checked: root.wallVal("ShowStarlane", true); onToggled: on => root.setWall("ShowStarlane", on) }
            HudToggle { text: "Hyperspace arrivals"; checked: root.wallVal("HyperJumps", true); onToggled: on => root.setWall("HyperJumps", on) }
            HudSlider { text: "Nebula brightness"; from: 0; to: 200; value: root.wallVal("NebulaIntensity", 100); onMoved: v => root.setWall("NebulaIntensity", Math.round(v)) }
            HudSlider { text: "Animation speed"; from: 0; to: 300; value: root.wallVal("Speed", 100); onMoved: v => root.setWall("Speed", Math.round(v)) }

            // ---- effects
            SectionLabel { text: "EFFECTS" }
            HudToggle { text: "Warp window animation"; checked: root.warp
                        onToggled: on => { root.warp = on; root.ctlRun("warp " + (on ? "on" : "off")) } }
            HudToggle { text: "Pause scene behind maximised windows"; checked: root.wallVal("PauseWhenCovered", true)
                        onToggled: on => root.setWall("PauseWhenCovered", on) }

            Item { Layout.fillHeight: true }
        }
    }
}
