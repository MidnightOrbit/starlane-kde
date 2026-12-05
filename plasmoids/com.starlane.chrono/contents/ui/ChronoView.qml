import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: v
    implicitWidth: 460
    implicitHeight: 200
    property bool use24h: Qt.locale().timeFormat(Locale.ShortFormat).indexOf("AP") < 0
                          && Qt.locale().timeFormat(Locale.ShortFormat).indexOf("ap") < 0
    property date now: new Date()
    readonly property color teal: Kirigami.Theme.focusColor
    readonly property color amber: Kirigami.Theme.neutralTextColor
    readonly property color text: Qt.lighter(Kirigami.Theme.textColor, 1.06)
    readonly property color dim: Kirigami.Theme.disabledTextColor

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: v.now = new Date()
    }

    function stardate(d) {
        const start = new Date(d.getFullYear(), 0, 1)
        const end = new Date(d.getFullYear() + 1, 0, 1)
        return d.getFullYear() + "." + ("00" + Math.floor((d - start) / (end - start) * 1000)).slice(-3)
    }

    Column {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Row {
            spacing: 6
            Text {
                id: hm
                text: Qt.formatTime(v.now, v.use24h ? "HH:mm" : "h:mm")
                color: v.text
                font.family: "Exo 2"; font.pixelSize: 104; font.weight: Font.ExtraLight
                style: Text.Raised; styleColor: Qt.alpha(v.teal, 0.18)
            }
            Column {
                anchors.bottom: hm.baseline
                anchors.bottomMargin: 2
                spacing: 2
                Text {
                    visible: !v.use24h
                    text: Qt.formatTime(v.now, "AP")
                    color: v.teal
                    font.family: "Rajdhani"; font.pixelSize: 22; font.weight: Font.DemiBold; font.letterSpacing: 2
                }
                Text {
                    text: Qt.formatTime(v.now, "ss")
                    color: v.dim
                    font.family: "Exo 2"; font.pixelSize: 26; font.weight: Font.Light
                }
            }
        }

        // seconds sweep line
        Item {
            width: hm.width + 60; height: 6
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Qt.alpha(v.teal, 0.18) }
            Rectangle {
                id: sweep
                anchors.verticalCenter: parent.verticalCenter
                height: 2
                width: parent.width * v.now.getSeconds() / 59
                Behavior on width { enabled: v.now.getSeconds() !== 0; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(v.teal, 0.1) }
                    GradientStop { position: 1; color: v.teal }
                }
            }
            Rectangle {
                x: sweep.width - 3; anchors.verticalCenter: parent.verticalCenter
                width: 6; height: 6; radius: 3; color: v.teal
            }
        }

        Item { width: 1; height: 10 }

        Text {
            text: Qt.formatDate(v.now, "dddd  ·  d MMMM yyyy").toUpperCase()
            color: v.text
            opacity: 0.85
            font.family: "Rajdhani"; font.pixelSize: 21; font.weight: Font.Medium; font.letterSpacing: 4
        }
        Row {
            spacing: 10
            topPadding: 2
            Text {
                text: "STARDATE"
                color: v.amber
                font.family: "Rajdhani"; font.pixelSize: 14; font.weight: Font.DemiBold; font.letterSpacing: 3
            }
            Text {
                text: v.stardate(v.now)
                color: v.dim
                font.family: "Exo 2"; font.pixelSize: 14; font.letterSpacing: 1
            }
        }
    }
}
