// Starlane — self-contained animated space scene (no Plasma imports, so it can
// be reused by the wallpaper, the login screen and the splash screen).
//
// Rendering is split into three passes to keep the GPU cool:
//   bg      nebula + background   -> cached texture, refreshed ~2x per second
//   planets planets and moons     -> cached texture, refreshed ~2x per second
//   fg      stars, starlane traffic, compositing   -> every frame (cheap), cached
// Everything, including hyperspace arrivals, is driven by one timer at `fps`,
// so nothing forces renders at the monitor's full refresh rate.
import QtQuick
import QtQuick.Shapes

Item {
    id: scene

    property real speed: 1.0            // time multiplier
    property real nebulaIntensity: 1.0
    property real starDensity: 1.0
    property bool showPlanet: true
    property bool showStarlane: true
    property bool hyperJumps: true
    property int fps: 30
    property bool running: true
    property real panoOffset: 0
    property real panoSpan: 1
    // accent palette (the wallpaper binds these to the active colour scheme)
    property color accentA: "#4fc3d0"
    property color accentB: "#f0a64a"
    property color accentC: "#a58be0"
    property real startTime: 600        // nice-looking starting point
    property url shaderDir: Qt.resolvedUrl("../shaders/")
    property int slowInterval: 500      // ms between nebula/planet refreshes

    readonly property real now: startTime + (clock.ms / 1000 * speed) % 36000
    property real slowTime: startTime

    Rectangle { anchors.fill: parent; color: "#03050b" }

    // ---- uniforms shared by all passes
    component Pass: ShaderEffect {
        property real time: scene.now
        property real nebulaIntensity: scene.nebulaIntensity
        property real starDensity: scene.starDensity
        property real planetEnabled: scene.showPlanet ? 1.0 : 0.0
        property real laneEnabled: scene.showStarlane ? 1.0 : 0.0
        property real panoOffset: scene.panoOffset
        property real panoSpan: scene.panoSpan
        property color accentA: scene.accentA
        property color accentB: scene.accentB
        property color accentC: scene.accentC
        property vector2d resolution: Qt.vector2d(width, height)
    }

    Pass {
        id: bgPass
        anchors.fill: parent
        time: scene.slowTime
        fragmentShader: scene.shaderDir + "space_bg.frag.qsb"
    }
    ShaderEffectSource {
        id: bgSrc
        sourceItem: bgPass
        hideSource: true
        visible: false
        format: ShaderEffectSource.RGBA16F
    }

    Pass {
        id: planetPass
        anchors.fill: parent
        time: scene.slowTime
        fragmentShader: scene.shaderDir + "space_planets.frag.qsb"
    }
    ShaderEffectSource {
        id: planetSrc
        sourceItem: planetPass
        hideSource: true
        visible: false
        format: ShaderEffectSource.RGBA16F
    }

    Pass {
        id: fg
        anchors.fill: parent
        property var bgTex: bgSrc
        property var planetTex: planetSrc
        fragmentShader: scene.shaderDir + "space_fg.frag.qsb"
        // cached, so desktop animations elsewhere only re-composite a texture
        layer.enabled: true
    }

    // ---- the one clock
    QtObject { id: clock; property real ms: Date.now() }
    Timer {
        interval: Math.max(8, Math.round(1000 / Math.max(1, scene.fps)))
        repeat: true
        running: scene.running && scene.visible
        // wall-clock based so every monitor stays in lockstep
        onTriggered: {
            clock.ms = Date.now()
            if (clock.ms - slowClock.last >= scene.slowInterval) {
                slowClock.last = clock.ms
                scene.slowTime = scene.now
            }
            if (jump.active) jump.step(interval / 1000)
        }
    }
    QtObject { id: slowClock; property real last: 0 }
    Component.onCompleted: { clock.ms = Date.now(); slowTime = now }

    // ---- occasional ship dropping out of hyperspace (stepped by the clock above)
    Timer {
        interval: 25000
        repeat: true
        running: scene.hyperJumps && scene.running && scene.visible
        onTriggered: {
            interval = 40000 + Math.random() * 80000
            scene.triggerJump()
        }
    }

    Item {
        id: jump
        visible: active && scene.hyperJumps
        width: 1; height: 1
        property bool active: false
        property real t: 0
        property real len: 0
        readonly property real maxLen: scene.width * 0.35

        function start() {
            x = scene.width * (0.18 + Math.random() * 0.45)
            y = scene.height * (0.12 + Math.random() * 0.35)
            rotation = -12 + Math.random() * 24
            t = 0; active = true; step(0)
        }
        function ease(x) { return 1 - Math.pow(1 - Math.max(0, Math.min(1, x)), 3) }
        function step(dt) {
            t += dt
            // streak: 0.00-0.09s grows, 0.09-0.35s collapses into the ship
            len = t < 0.09 ? maxLen * (t / 0.09) : maxLen * Math.max(0, 1 - Math.pow((t - 0.09) / 0.26, 2))
            // flash: 0.27-0.87s
            const ft = (t - 0.27) / 0.6
            flash.opacity = ft < 0 ? 0 : (ft < 0.13 ? ft / 0.13 * 0.9 : 0.9 * Math.max(0, 1 - (ft - 0.13) / 0.87))
            flash.scale = ft < 0 ? 0 : 0.2 + 1.4 * ease(ft)
            // ship: fades in at 0.27s, drifts for 9s, fades over the last 3s
            const st = (t - 0.35) / 9
            ship.opacity = t < 0.27 ? 0 : Math.min(1, (t - 0.27) / 0.2) * (st > 0.67 ? Math.max(0, 1 - (st - 0.67) / 0.33) : 1)
            ship.x = -1.5 + 71.5 * Math.sin(Math.max(0, Math.min(1, st)) * Math.PI / 2)
            if (t > 9.4) active = false
        }

        Rectangle {
            x: -jump.len; y: -1
            width: jump.len; height: 2; radius: 1
            visible: jump.len > 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.75; color: Qt.lighter(scene.accentA, 1.15) }
                GradientStop { position: 1.0; color: "#ffffff" }
            }
        }
        Shape {
            id: flash
            width: 40; height: 40
            x: -20; y: -20
            scale: 0; opacity: 0
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 20; centerY: 20; centerRadius: 20
                    focalX: 20; focalY: 20
                    GradientStop { position: 0.0; color: "#ffffffff" }
                    GradientStop { position: 0.25; color: Qt.alpha(Qt.lighter(scene.accentA, 1.5), 0.63) }
                    GradientStop { position: 1.0; color: Qt.alpha(scene.accentA, 0) }
                }
                PathAngleArc { centerX: 20; centerY: 20; radiusX: 20; radiusY: 20; startAngle: 0; sweepAngle: 360 }
            }
        }
        Rectangle {
            id: ship
            width: 3; height: 3; radius: 1.5
            x: -1.5; y: -1.5
            color: "#f6e7c8"
            opacity: 0
            Rectangle {
                anchors.right: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: 6; height: 1; color: scene.accentB; opacity: 0.7
            }
        }
    }

    function triggerJump() { jump.start() }
}
