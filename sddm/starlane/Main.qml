// Starlane SDDM login — animated deep space + HUD login card.
import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Shapes
import QtQuick.Effects
import SddmComponents 2.0 as Sddm

Item {
    id: root
    width: 1920; height: 1080

    // palette written by system-install.sh from the user's Starlane colour scheme
    readonly property color teal: config.accent || "#5fd3df"
    readonly property color amber: config.accent2 || "#f0a64a"
    readonly property color violet: config.accent3 || "#a58be0"
    readonly property color txt: config.text || "#dbe8f2"
    readonly property color dim: config.dim || "#7d90a6"
    readonly property color red: "#e0675f"

    // Resolution scaling: the HUD is laid out for 1080p and scaled by the screen's real
    // height (1x at 1080p, 1.33x at 1440p, 2x at 4K), minus any scaling Qt already applies.
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property real ui: Math.max(0.75, Math.max(1, height * dpr / 1080) / dpr)

    FontLoader { id: exo;  source: "fonts/Exo2-Variable.ttf" }
    FontLoader { id: raj;  source: "fonts/Rajdhani-SemiBold.ttf" }
    FontLoader { id: rajM; source: "fonts/Rajdhani-Medium.ttf" }
    FontLoader { id: orb;  source: "fonts/Orbitron-Variable.ttf" }

    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // helper to read model data by row
    Repeater { id: users; model: userModel; delegate: Item { required property string name; required property string realName; required property string icon } }
    Repeater { id: sessions; model: sessionModel; delegate: Item { required property string name } }
    function userAt(i) { return users.count > i ? users.itemAt(i) : null }
    readonly property string userName: userAt(userIndex) ? userAt(userIndex).name : userModel.lastUser
    readonly property string userReal: userAt(userIndex) && userAt(userIndex).realName !== "" ? userAt(userIndex).realName : userName
    readonly property string userIcon: userAt(userIndex) ? userAt(userIndex).icon : ""
    readonly property string sessionName: sessions.count > sessionIndex && sessions.itemAt(sessionIndex) ? sessions.itemAt(sessionIndex).name : ""

    // ---------------------------------------------------------------- backdrop
    Image { anchors.fill: parent; source: "backdrop.jpg"; fillMode: Image.PreserveAspectCrop; sourceSize.width: root.width * root.dpr }
    SpaceScene {
        anchors.fill: parent
        startTime: 1500
        fps: 30
        nebulaIntensity: 1.35
        accentA: root.teal
        accentB: root.amber
        accentC: root.violet
        panoSpan: 1
    }
    // soft darkening on the left where the card lives
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#a0030610" }
            GradientStop { position: 0.45; color: "#00030610" }
        }
    }

    // ---------------------------------------------------------------- HUD (resolution-scaled)
    Item {
        id: hud
        width: root.width / root.ui
        height: root.height / root.ui
        scale: root.ui
        transformOrigin: Item.TopLeft

        // ---------------------------------------------------------------- clock
        Column {
            x: parent.width * 0.08
            y: parent.height * 0.12
            Text {
                text: Qt.formatTime(root.now, config.Use24Hour === "false" ? "h:mm" : "HH:mm")
                color: root.txt
                font.family: exo.name; font.pixelSize: 120; font.weight: Font.ExtraLight
            }
            Text {
                text: Qt.formatDate(root.now, "dddd  ·  d MMMM").toUpperCase()
                color: root.txt; opacity: 0.8
                font.family: rajM.name; font.pixelSize: 24; font.letterSpacing: 5
            }
        }

        // ---------------------------------------------------------------- login card
        Item {
            id: card
            x: parent.width * 0.08
            y: parent.height * 0.46
            width: 430; height: 250

            // HUD frame
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Qt.rgba(0.02, 0.03, 0.06, 0.72)
                    strokeColor: Qt.alpha(root.teal, 0.25); strokeWidth: 1
                    startX: 16; startY: 0.5
                    PathLine { x: card.width - 0.5; y: 0.5 }
                    PathLine { x: card.width - 0.5; y: card.height - 16 }
                    PathLine { x: card.width - 16; y: card.height - 0.5 }
                    PathLine { x: 0.5; y: card.height - 0.5 }
                    PathLine { x: 0.5; y: 16 }
                    PathLine { x: 16; y: 0.5 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.teal; strokeWidth: 2
                    startX: 1; startY: 46
                    PathLine { x: 1; y: 16 }
                    PathLine { x: 16; y: 1 }
                    PathLine { x: 46; y: 1 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.teal; strokeWidth: 2
                    startX: card.width - 1; startY: card.height - 46
                    PathLine { x: card.width - 1; y: card.height - 16 }
                    PathLine { x: card.width - 16; y: card.height - 1 }
                    PathLine { x: card.width - 46; y: card.height - 1 }
                }
            }

            Column {
                anchors.fill: parent
                anchors.margins: 30
                spacing: 18

                Row {
                    spacing: 10
                    Rectangle { width: 7; height: 7; radius: 3.5; color: root.teal; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: "PILOT AUTHENTICATION"
                        color: root.dim
                        font.family: raj.name; font.pixelSize: 15; font.letterSpacing: 4
                    }
                }

                // user selector
                Row {
                    spacing: 16
                    Item {
                        width: 64; height: 64
                        Image {
                            id: avatar
                            anchors.fill: parent
                            source: root.userIcon !== "" ? root.userIcon : "emblem.svg"
                            sourceSize: Qt.size(64 * 2 * root.ui, 64 * 2 * root.ui)
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                            onStatusChanged: if (status === Image.Error) source = "emblem.svg"
                        }
                        Rectangle {
                            id: avatarMask; anchors.fill: parent; radius: width / 2
                            visible: false; layer.enabled: true
                        }
                        MultiEffect {
                            anchors.fill: parent
                            source: avatar
                            maskEnabled: true
                            maskSource: avatarMask
                        }
                        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.color: root.teal; border.width: 1.5 }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0
                        Text {
                            text: root.userReal
                            color: root.txt
                            font.family: exo.name; font.pixelSize: 26; font.weight: Font.Normal
                        }
                        Text {
                            visible: users.count > 1
                            text: "◂  SWITCH PILOT  ▸"
                            color: switchMa.containsMouse ? root.teal : root.dim
                            font.family: raj.name; font.pixelSize: 13; font.letterSpacing: 2
                            MouseArea {
                                id: switchMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.userIndex = (root.userIndex + 1) % users.count
                            }
                        }
                    }
                }

                // password
                Item {
                    id: pwBox
                    width: parent.width; height: 46
                    TextField {
                        id: password
                        anchors.fill: parent
                        rightPadding: 54
                        leftPadding: 14
                        echoMode: TextInput.Password
                        passwordCharacter: "◆"
                        placeholderText: "Access code"
                        placeholderTextColor: Qt.rgba(0.49, 0.56, 0.65, 0.7)
                        color: root.txt
                        selectionColor: root.teal
                        font.family: exo.name; font.pixelSize: 17; font.letterSpacing: 2
                        focus: true
                        background: Rectangle {
                            color: Qt.rgba(0.02, 0.04, 0.08, 0.7)
                            border.width: 1
                            border.color: password.activeFocus ? root.teal : Qt.alpha(root.teal, 0.25)
                            Behavior on border.color { ColorAnimation { duration: 200 } }
                        }
                        Keys.onReturnPressed: root.doLogin()
                        Keys.onEnterPressed: root.doLogin()
                    }
                    // engage button
                    Rectangle {
                        anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
                        anchors.margins: 5
                        width: height
                        color: goMa.containsMouse ? root.teal : Qt.alpha(root.teal, 0.18)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "➜"
                            color: goMa.containsMouse ? "#06101c" : root.teal
                            font.pixelSize: 18
                        }
                        MouseArea { id: goMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: pwBox; property: "x"; to: -10; duration: 50 }
                        NumberAnimation { target: pwBox; property: "x"; to: 10; duration: 70 }
                        NumberAnimation { target: pwBox; property: "x"; to: -6; duration: 60 }
                        NumberAnimation { target: pwBox; property: "x"; to: 0; duration: 50 }
                    }
                }

                // status + session
                Item {
                    width: parent.width; height: 20
                    Text {
                        id: status
                        anchors.left: parent.left
                        text: keyboard.capsLock ? "CAPS LOCK ENGAGED" : ""
                        color: root.amber
                        font.family: raj.name; font.pixelSize: 14; font.letterSpacing: 2
                    }
                    Text {
                        anchors.right: parent.right
                        text: "SESSION · " + root.sessionName.toUpperCase()
                        color: sesMa.containsMouse ? root.teal : root.dim
                        font.family: raj.name; font.pixelSize: 13; font.letterSpacing: 2
                        MouseArea {
                            id: sesMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.sessionIndex = (root.sessionIndex + 1) % Math.max(1, sessions.count)
                        }
                    }
                }
            }
        }

        // ---------------------------------------------------------------- power
        Row {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 40
            spacing: 28
            Repeater {
                model: [
                    { t: "SUSPEND",  ok: sddm.canSuspend,  f: function () { sddm.suspend() } },
                    { t: "RESTART",  ok: sddm.canReboot,   f: function () { sddm.reboot() } },
                    { t: "SHUT DOWN", ok: sddm.canPowerOff, f: function () { sddm.powerOff() } }
                ]
                delegate: Text {
                    required property var modelData
                    visible: modelData.ok
                    text: modelData.t
                    color: pma.containsMouse ? root.teal : root.dim
                    font.family: raj.name; font.pixelSize: 15; font.letterSpacing: 3
                    Rectangle {
                        anchors.top: parent.bottom; anchors.topMargin: 3
                        width: pma.containsMouse ? parent.width : 0; height: 1; color: root.teal
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                    MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.f() }
                }
            }
        }

        Text {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            anchors.margins: 40
            text: "STARLANE  ·  " + sddm.hostName.toUpperCase()
            color: root.dim; opacity: 0.7
            font.family: orb.name; font.pixelSize: 12; font.letterSpacing: 6
        }
    }

    function doLogin() {
        status.color = root.teal
        status.text = "VERIFYING…"
        sddm.login(root.userName, password.text, root.sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            password.text = ""
            status.color = root.red
            status.text = "ACCESS DENIED"
            shake.restart()
            password.forceActiveFocus()
        }
        function onLoginSucceeded() {
            status.color = root.teal
            status.text = "ENGAGING…"
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
