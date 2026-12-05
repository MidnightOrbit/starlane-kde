// Segmented HUD bar: LABEL  ▮▮▮▮▮▮▯▯▯▯  value
import QtQuick

Item {
    id: bar
    property string label: ""
    property string valueText: ""
    property real percent: 0
    property int segments: 24
    property Theme theme: Theme {}
    property color color: theme.loadColor(percent)
    implicitHeight: 34

    property real shown: percent
    Behavior on shown { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

    Text {
        id: lbl
        anchors.left: parent.left; anchors.top: parent.top
        text: bar.label
        color: bar.theme.dim
        font.family: bar.theme.labelFont; font.pixelSize: 13; font.weight: Font.DemiBold; font.letterSpacing: 2
    }
    Text {
        anchors.right: parent.right; anchors.baseline: lbl.baseline
        text: bar.valueText
        color: bar.theme.text
        font.family: bar.theme.numberFont; font.pixelSize: 13
    }
    Row {
        id: row
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 9
        spacing: 2
        Repeater {
            model: bar.segments
            Rectangle {
                readonly property real fillFrac: Math.max(0, Math.min(1, bar.shown / 100 * bar.segments - index))
                width: (row.width - (bar.segments - 1) * row.spacing) / bar.segments
                height: row.height
                color: Qt.rgba(1, 1, 1, 0.05)
                Rectangle {
                    width: parent.width * parent.fillFrac
                    height: parent.height
                    color: bar.color
                    opacity: 0.9
                }
            }
        }
    }
}
