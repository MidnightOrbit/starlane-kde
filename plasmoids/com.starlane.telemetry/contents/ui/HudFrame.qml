// Chamfered HUD glass panel with glowing corner brackets.
import QtQuick
import QtQuick.Shapes

Item {
    id: frame
    property real chamfer: 14
    property Theme theme: Theme {}
    property color fill: Qt.alpha(Qt.darker(theme.bg, 1.45), 0.62)
    property color edge: Qt.alpha(theme.teal, 0.22)
    property color accent: Qt.alpha(theme.teal, 0.85)
    property real bracket: 26

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: frame.fill
            strokeColor: frame.edge
            strokeWidth: 1
            startX: frame.chamfer; startY: 0.5
            PathLine { x: frame.width - 0.5; y: 0.5 }
            PathLine { x: frame.width - 0.5; y: frame.height - frame.chamfer }
            PathLine { x: frame.width - frame.chamfer; y: frame.height - 0.5 }
            PathLine { x: 0.5; y: frame.height - 0.5 }
            PathLine { x: 0.5; y: frame.chamfer }
            PathLine { x: frame.chamfer; y: 0.5 }
        }
        // top-left bracket
        ShapePath {
            fillColor: "transparent"
            strokeColor: frame.accent
            strokeWidth: 2
            capStyle: ShapePath.FlatCap
            startX: 1; startY: frame.chamfer + frame.bracket
            PathLine { x: 1; y: frame.chamfer }
            PathLine { x: frame.chamfer; y: 1 }
            PathLine { x: frame.chamfer + frame.bracket; y: 1 }
        }
        // bottom-right bracket
        ShapePath {
            fillColor: "transparent"
            strokeColor: frame.accent
            strokeWidth: 2
            capStyle: ShapePath.FlatCap
            startX: frame.width - 1; startY: frame.height - frame.chamfer - frame.bracket
            PathLine { x: frame.width - 1; y: frame.height - frame.chamfer }
            PathLine { x: frame.width - frame.chamfer; y: frame.height - 1 }
            PathLine { x: frame.width - frame.chamfer - frame.bracket; y: frame.height - 1 }
        }
        // small amber ticks top-right & bottom-left
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(frame.theme.amber, 0.8)
            strokeWidth: 2
            startX: frame.width - 18; startY: 1
            PathLine { x: frame.width - 6; y: 1 }
            PathMove { x: 6; y: frame.height - 1 }
            PathLine { x: 18; y: frame.height - 1 }
        }
    }
}
