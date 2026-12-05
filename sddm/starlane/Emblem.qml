// Starlane emblem drawn in QML so it takes any palette.
import QtQuick
import QtQuick.Shapes

Item {
    id: e
    property color primary: "#5fd3df"
    property color secondary: "#f0a64a"
    width: 170; height: 170
    readonly property real k: width / 256

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // soft glow
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: 128 * e.k; centerY: 128 * e.k; centerRadius: 120 * e.k
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: Qt.alpha(e.primary, 0.32) }
                GradientStop { position: 1; color: Qt.alpha(e.primary, 0) }
            }
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 120 * e.k; radiusY: 120 * e.k; startAngle: 0; sweepAngle: 360 }
        }
        // gate ring: four segments
        ShapePath {
            fillColor: "transparent"; strokeColor: e.primary; strokeWidth: 7 * e.k; capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 106 * e.k; radiusY: 106 * e.k; startAngle: -90; sweepAngle: 60 }
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 106 * e.k; radiusY: 106 * e.k; startAngle: 0; sweepAngle: 60; moveToStart: true }
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 106 * e.k; radiusY: 106 * e.k; startAngle: 90; sweepAngle: 60; moveToStart: true }
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 106 * e.k; radiusY: 106 * e.k; startAngle: 180; sweepAngle: 60; moveToStart: true }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: Qt.alpha(e.primary, 0.35); strokeWidth: 2 * e.k
            PathAngleArc { centerX: 128 * e.k; centerY: 128 * e.k; radiusX: 92 * e.k; radiusY: 92 * e.k; startAngle: 0; sweepAngle: 360 }
        }
        // engine glow
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: 128 * e.k; centerY: 176 * e.k; centerRadius: 30 * e.k
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: Qt.lighter(e.secondary, 1.3) }
                GradientStop { position: 0.45; color: Qt.alpha(e.secondary, 0.9) }
                GradientStop { position: 1; color: Qt.alpha(e.secondary, 0) }
            }
            PathAngleArc { centerX: 128 * e.k; centerY: 176 * e.k; radiusX: 30 * e.k; radiusY: 16 * e.k; startAngle: 0; sweepAngle: 360 }
        }
        // ship chevron
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: 58 * e.k; x2: 0; y2: 168 * e.k
                GradientStop { position: 0; color: Qt.lighter(e.primary, 1.7) }
                GradientStop { position: 1; color: e.primary }
            }
            startX: 128 * e.k; startY: 58 * e.k
            PathLine { x: 176 * e.k; y: 168 * e.k }
            PathLine { x: 128 * e.k; y: 146 * e.k }
            PathLine { x: 80 * e.k; y: 168 * e.k }
            PathLine { x: 128 * e.k; y: 58 * e.k }
        }
        ShapePath {
            strokeColor: "transparent"; fillColor: Qt.rgba(0.04, 0.07, 0.12, 0.22)
            startX: 128 * e.k; startY: 58 * e.k
            PathLine { x: 128 * e.k; y: 146 * e.k }
            PathLine { x: 80 * e.k; y: 168 * e.k }
            PathLine { x: 128 * e.k; y: 58 * e.k }
        }
    }
    Repeater {
        model: [[128, 18], [234, 128], [128, 234], [22, 128]]
        Rectangle {
            required property var modelData
            width: 8 * e.k; height: width; rotation: 45
            x: modelData[0] * e.k - width / 2; y: modelData[1] * e.k - height / 2
            color: e.secondary
        }
    }
}
