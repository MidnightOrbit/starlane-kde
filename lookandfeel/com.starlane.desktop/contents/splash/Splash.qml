// Starlane splash: live space scene, emblem, and a jump-drive progress readout.
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "#03050b"
    property int stage: 0
    // palette follows the active Starlane colour scheme
    readonly property color accent: Kirigami.Theme.focusColor
    readonly property color accent2: Kirigami.Theme.neutralTextColor
    readonly property color accent3: Kirigami.Theme.visitedLinkColor
    readonly property color textCol: Kirigami.Theme.textColor
    readonly property color dimCol: Kirigami.Theme.disabledTextColor
    readonly property var stageText: ["INITIALISING", "SYSTEMS ONLINE", "SPOOLING JUMP DRIVE",
                                      "PLOTTING STARLANE", "ALIGNING GATE", "ENGAGE", "ENGAGE"]

    onStageChanged: if (stage >= 1) intro.start()

    SpaceScene {
        id: scene
        anchors.fill: parent
        hyperJumps: false
        fps: 60
        speed: 2.5
        startTime: 900
        transformOrigin: Item.Center
        accentA: root.accent
        accentB: root.accent2
        accentC: root.accent3
        // slow push-in towards the scene
        NumberAnimation on scale { from: 1.0; to: 1.06; duration: 9000; easing.type: Easing.OutSine }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Item {
            id: emblemBox
            width: 170; height: 170
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -60

            Emblem {
                id: emblem
                anchors.fill: parent
                primary: root.accent
                secondary: root.accent2
            }
            // rotating outer scan arc
            Shape {
                anchors.fill: parent
                anchors.margins: -18
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.accent; strokeWidth: 1.5
                    PathAngleArc { centerX: 103; centerY: 103; radiusX: 102; radiusY: 102; startAngle: 0; sweepAngle: 60 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.accent2; strokeWidth: 1.5
                    PathAngleArc { centerX: 103; centerY: 103; radiusX: 102; radiusY: 102; startAngle: 180; sweepAngle: 30 }
                }
                RotationAnimator on rotation { from: 0; to: 360; duration: 6000; loops: Animation.Infinite; running: true }
            }
        }

        Text {
            id: title
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: emblemBox.bottom
            anchors.topMargin: 44
            text: "STARLANE"
            color: root.textCol
            font.family: "Orbitron"; font.pixelSize: 34; font.weight: Font.Medium
            font.letterSpacing: 16
        }

        // segmented progress bar
        Row {
            id: bar
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: title.bottom
            anchors.topMargin: 28
            spacing: 4
            Repeater {
                model: 24
                Rectangle {
                    width: 12; height: 4
                    readonly property bool lit: index < Math.round(Math.min(root.stage, 6) / 6 * 24)
                    color: lit ? root.accent : Qt.alpha(root.accent, 0.12)
                    Behavior on color { ColorAnimation { duration: 250 } }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: bar.bottom
            anchors.topMargin: 14
            text: root.stageText[Math.min(root.stage, 6)]
            color: root.dimCol
            font.family: "Rajdhani"; font.pixelSize: 15; font.weight: Font.DemiBold; font.letterSpacing: 5
        }
    }

    OpacityAnimator { id: intro; target: content; from: 0; to: 1; duration: 900; easing.type: Easing.InOutQuad }
}
