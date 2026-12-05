// Dual ring gauge: inner arc = load %, outer arc = temperature.
import QtQuick
import QtQuick.Shapes

Item {
    id: g
    property string title: "CPU"
    property real load: 0          // 0..100
    property real temp: NaN        // °C
    property real tempMax: 95
    property real warm: 60
    property real hot: 80
    property string subtitle: ""
    property Theme theme: Theme {}

    readonly property real startAngle: 135
    readonly property real sweep: 270
    readonly property real r: Math.min(width, height) / 2
    property real shownLoad: load
    property real shownTemp: isNaN(temp) ? 0 : temp
    Behavior on shownLoad { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    Behavior on shownTemp { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

    readonly property color tempCol: theme.tempColor(temp, warm, hot)
    readonly property color loadCol: theme.loadColor(load)

    // static tick marks
    Repeater {
        model: 28
        Rectangle {
            readonly property real a: (g.startAngle + index * g.sweep / 27) * Math.PI / 180
            readonly property bool major: index % 9 === 0
            width: major ? 6 : 3; height: 1.2
            color: major ? g.theme.teal : g.theme.faint
            opacity: major ? 0.8 : 0.9
            x: g.width / 2 + Math.cos(a) * (g.r - 2) - width / 2
            y: g.height / 2 + Math.sin(a) * (g.r - 2) - height / 2
            rotation: g.startAngle + index * g.sweep / 27
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // temperature track + value (outer)
        ShapePath {
            fillColor: "transparent"; strokeColor: Qt.rgba(1, 1, 1, 0.06); strokeWidth: 4; capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r - 10; radiusY: g.r - 10; startAngle: g.startAngle; sweepAngle: g.sweep }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: g.tempCol; strokeWidth: 4; capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r - 10; radiusY: g.r - 10; startAngle: g.startAngle
                           sweepAngle: Math.max(0.5, g.sweep * Math.min(1, g.shownTemp / g.tempMax)) }
        }
        // load track + value (inner, thicker, segmented look via dash)
        ShapePath {
            fillColor: "transparent"; strokeColor: Qt.alpha(g.theme.teal, 0.08); strokeWidth: 9; capStyle: ShapePath.FlatCap
            strokeStyle: ShapePath.DashLine; dashPattern: [0.55, 0.25]
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r - 22; radiusY: g.r - 22; startAngle: g.startAngle; sweepAngle: g.sweep }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: g.loadCol; strokeWidth: 9; capStyle: ShapePath.FlatCap
            strokeStyle: ShapePath.DashLine; dashPattern: [0.55, 0.25]
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r - 22; radiusY: g.r - 22; startAngle: g.startAngle
                           sweepAngle: Math.max(0.5, g.sweep * Math.min(1, g.shownLoad / 100)) }
        }
    }

    // centre readout
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -2
        spacing: -4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: isNaN(g.temp) ? "--" : Math.round(g.temp) + "°"
            color: g.tempCol
            font.family: g.theme.numberFont; font.pixelSize: g.r * 0.46; font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(g.load) + "%"
            color: g.theme.text
            font.family: g.theme.numberFont; font.pixelSize: g.r * 0.2; font.weight: Font.Medium
        }
    }
    // title in the open bottom of the ring
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        text: g.title
        color: g.theme.teal
        font.family: g.theme.labelFont; font.pixelSize: 15; font.weight: Font.DemiBold
        font.letterSpacing: 3
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 2
        text: g.subtitle
        color: g.theme.dim
        font.family: g.theme.labelFont; font.pixelSize: 12; font.letterSpacing: 1
    }
}
