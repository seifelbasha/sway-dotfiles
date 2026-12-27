import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.bg

    readonly property string fontName: config.font
    readonly property color cBg: config.bg
    readonly property color cAccent: config.accent
    readonly property color cLight: config.light
    readonly property color cText: config.text
    readonly property color cMuted: config.muted
    readonly property color cError: config.error

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property bool kbOpen: false      // on-screen keyboard, off until asked for

    function toggleKeyboard() {
        kbOpen = !kbOpen
        pw.forceActiveFocus()
        if (kbOpen) Qt.inputMethod.show()
    }

    // ---- hidden models: read user + session names ------------------------
    Item {
        visible: false
        Repeater { id: users;    model: userModel;    delegate: Item { property string uname: model.name; property string rname: model.realName } }
        Repeater { id: sessions; model: sessionModel; delegate: Item {
            property string sname: model.name
            // always start on Sway, whatever was used last
            Component.onCompleted: if (String(model.file).endsWith("sway.desktop")) root.sessionIndex = index
        } }
    }
    readonly property string userName: {
        if (userModel.lastUser !== "") return userModel.lastUser
        // nobody has logged in through SDDM yet: use the first account
        var first = users.count > 0 ? users.itemAt(0) : null
        return first ? first.uname : ""
    }
    readonly property string displayName: {
        for (var i = 0; i < users.count; i++) {
            var it = users.itemAt(i)
            if (it && it.uname === userName)
                return it.rname !== "" ? it.rname.split(",")[0] : it.uname
        }
        return userName
    }
    function sessionName(i) { var it = sessions.itemAt(i); return it ? it.sname : "" }

    // ---- background: slow drift + blurred copy for the glass card --------
    Image {
        id: bg
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        smooth: true
        SequentialAnimation on scale {
            loops: Animation.Infinite
            NumberAnimation { from: 1.0;  to: 1.08; duration: 45000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.08; to: 1.0;  duration: 45000; easing.type: Easing.InOutSine }
        }
    }
    // darken the forest floor so the card reads well
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: "transparent" }
            GradientStop { position: 0.45; color: "transparent" }
            GradientStop { position: 1.0;  color: Qt.rgba(root.cBg.r, root.cBg.g, root.cBg.b, 0.75) }
        }
    }

    // ---- clock -----------------------------------------------------------
    Column {
        id: clock
        visible: !root.kbOpen
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.13
        spacing: root.height * 0.005
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 1400; easing.type: Easing.OutCubic } }

        Text {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: root.fontName
            font.styleName: "Thin"
            font.pixelSize: root.height * 0.15
            color: root.cBg
            opacity: 0.82
            text: Qt.formatTime(new Date(), "HH:mm")
        }
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: root.fontName
            font.weight: Font.Medium
            font.pixelSize: root.height * 0.017
            font.letterSpacing: root.height * 0.006
            color: root.cBg
            opacity: 0.7
            text: Qt.formatDate(new Date(), "dddd  ·  d MMMM").toUpperCase()
        }
        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: {
                var d = new Date()
                time.text = Qt.formatTime(d, "HH:mm")
                date.text = Qt.formatDate(d, "dddd  ·  d MMMM").toUpperCase()
            }
        }
    }

    // ---- glass card ------------------------------------------------------
    Item {
        id: card
        width: 400
        height: content.implicitHeight + 64
        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.kbOpen ? Math.max(24, keyboardPanel.y - height - 32) : root.height * 0.56) + slide
        property real slide: 40
        opacity: 0
        Component.onCompleted: { opacity = 1; slide = 0 }
        Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        Behavior on slide   { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

        // frosted glass: blurred copy of the wallpaper, clipped to the card
        Item {
            id: glass
            anchors.fill: parent
            clip: true
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: glassMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
            MultiEffect {
                x: -card.x
                y: -card.y
                width: root.width
                height: root.height
                source: bg
                scale: bg.scale
                blurEnabled: true
                blurMax: 64
                blur: 1.0
                saturation: -0.2
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(root.cBg.r, root.cBg.g, root.cBg.b, 0.55)
            }
        }
        Rectangle {
            id: glassMask
            anchors.fill: parent
            radius: 28
            visible: false
            layer.enabled: true
        }
        Rectangle {
            anchors.fill: parent
            radius: 28
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.14)
        }

        Column {
            id: content
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 32
            spacing: 18
            width: parent.width - 64

            // avatar
            Item {
                width: 92; height: 92
                anchors.horizontalCenter: parent.horizontalCenter
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: root.cAccent
                    opacity: pw.activeFocus ? 1 : 0.5
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                Image {
                    id: avatarImg
                    anchors.fill: parent
                    anchors.margins: 6
                    source: config.avatar
                    sourceSize: Qt.size(160, 160)
                    smooth: true
                    visible: false
                    layer.enabled: true
                }
                Rectangle {
                    id: avatarMask
                    anchors.fill: avatarImg
                    radius: width / 2
                    visible: false
                    layer.enabled: true
                }
                MultiEffect {
                    anchors.fill: avatarImg
                    source: avatarImg
                    maskEnabled: true
                    maskSource: avatarMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    saturation: -1.0
                    colorization: 0.65
                    colorizationColor: root.cAccent
                    visible: avatarImg.status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: avatarImg.status !== Image.Ready
                    text: root.displayName.charAt(0).toUpperCase()
                    font.family: root.fontName
                    font.pixelSize: 38
                    color: root.cLight
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.displayName
                font.family: root.fontName
                font.weight: Font.Medium
                font.pixelSize: 20
                color: root.cText
            }

            // password
            Item {
                id: pwBox
                width: parent.width
                height: 50
                property real shake: 0

                Rectangle {
                    x: pwBox.shake
                    width: parent.width
                    height: parent.height
                    radius: height / 2
                    color: Qt.rgba(0, 0, 0, 0.28)
                    border.width: 1.5
                    border.color: errorText.visible ? root.cError
                                 : pw.activeFocus ? root.cAccent
                                 : Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.18)
                    Behavior on border.color { ColorAnimation { duration: 250 } }

                    TextField {
                        id: pw
                        anchors.left: parent.left
                        anchors.right: go.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 22
                        anchors.rightMargin: 6
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        placeholderText: "Password"
                        placeholderTextColor: root.cMuted
                        color: root.cText
                        font.family: root.fontName
                        font.pixelSize: 15
                        font.letterSpacing: echoMode === TextInput.Password && text.length ? 3 : 0
                        selectionColor: root.cAccent
                        enabled: !root.busy
                        focus: true
                        background: Item {}
                        onTextChanged: errorText.visible = false
                        onAccepted: root.doLogin()
                        Component.onCompleted: forceActiveFocus()
                    }

                    // submit arrow
                    Rectangle {
                        id: go
                        width: 38; height: 38
                        radius: 19
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: goArea.containsMouse ? root.cLight : root.cAccent
                        opacity: pw.text.length ? 1 : 0.45
                        Behavior on color   { ColorAnimation  { duration: 200 } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        Text {
                            anchors.centerIn: parent
                            text: root.busy ? "\uf110" : "\uf061"
                            font.family: root.fontName
                            font.pixelSize: 16
                            color: root.cBg
                            RotationAnimation on rotation {
                                running: root.busy; loops: Animation.Infinite
                                from: 0; to: 360; duration: 900
                            }
                        }
                        MouseArea {
                            id: goArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.doLogin()
                        }
                    }
                }

                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: pwBox; property: "shake"; to: -14; duration: 50 }
                    NumberAnimation { target: pwBox; property: "shake"; to: 12;  duration: 70 }
                    NumberAnimation { target: pwBox; property: "shake"; to: -8;  duration: 70 }
                    NumberAnimation { target: pwBox; property: "shake"; to: 5;   duration: 70 }
                    NumberAnimation { target: pwBox; property: "shake"; to: 0;   duration: 60 }
                }
            }

            // status line: error / caps lock
            Item {
                width: parent.width
                height: 16
                Text {
                    id: errorText
                    visible: false
                    anchors.centerIn: parent
                    text: "Wrong password"
                    color: root.cError
                    font.family: root.fontName
                    font.pixelSize: 13
                }
                Text {
                    anchors.centerIn: parent
                    visible: !errorText.visible && keyboard.capsLock
                    text: "\u{f0a9b}  Caps Lock is on"
                    color: root.cLight
                    font.family: root.fontName
                    font.pixelSize: 13
                }
            }

            // session switcher
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 34
                width: sessRow.implicitWidth + 32
                radius: 17
                color: sessArea.containsMouse ? Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.12) : "transparent"
                border.width: 1
                border.color: Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.16)
                Behavior on color { ColorAnimation { duration: 200 } }
                Row {
                    id: sessRow
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        text: "\u{f0379}"
                        color: root.cAccent
                        font.family: root.fontName
                        font.pixelSize: 15
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: root.sessionName(root.sessionIndex)
                        color: root.cLight
                        font.family: root.fontName
                        font.pixelSize: 13
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        visible: sessionModel.rowCount() > 1
                        text: "\uf0dc"
                        color: root.cMuted
                        font.family: root.fontName
                        font.pixelSize: 12
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    id: sessArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount()
                        pw.forceActiveFocus()
                    }
                }
            }
        }
    }

    // ---- bottom bar ------------------------------------------------------
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 32
        text: "\uf306  " + sddm.hostName
        color: root.cMuted
        font.family: root.fontName
        font.pixelSize: 14
    }

    // small keyboard button: opens / closes the on-screen keyboard
    Rectangle {
        visible: keyboardPanel.status === Loader.Ready && !root.kbOpen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26
        width: 44; height: 44
        radius: 22
        color: kbArea.containsMouse ? Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.14) : "transparent"
        Behavior on color { ColorAnimation { duration: 200 } }
        Text {
            anchors.centerIn: parent
            text: "\u{f030c}"
            font.family: root.fontName
            font.pixelSize: 20
            color: kbArea.containsMouse ? root.cText : root.cLight
        }
        ToolTip.visible: kbArea.containsMouse
        ToolTip.text: "On-screen keyboard"
        ToolTip.delay: 600
        MouseArea {
            id: kbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleKeyboard()
        }
    }

    Row {
        visible: !root.kbOpen
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 26
        spacing: 8
        Repeater {
            model: [
                { icon: "\u{f0904}", tip: "Sleep",    act: "suspend", ok: sddm.canSuspend  },
                { icon: "\u{f0709}", tip: "Restart",  act: "reboot",  ok: sddm.canReboot   },
                { icon: "\u{f0425}", tip: "Shut down", act: "off",    ok: sddm.canPowerOff }
            ]
            delegate: Rectangle {
                visible: modelData.ok
                width: 44; height: 44
                radius: 22
                color: pa.containsMouse ? Qt.rgba(root.cLight.r, root.cLight.g, root.cLight.b, 0.14) : "transparent"
                Behavior on color { ColorAnimation { duration: 200 } }
                Text {
                    anchors.centerIn: parent
                    text: modelData.icon
                    font.family: root.fontName
                    font.pixelSize: 20
                    color: pa.containsMouse ? root.cText : root.cLight
                }
                ToolTip.visible: pa.containsMouse
                ToolTip.text: modelData.tip
                ToolTip.delay: 600
                MouseArea {
                    id: pa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.act === "suspend") sddm.suspend()
                        else if (modelData.act === "reboot") sddm.reboot()
                        else sddm.powerOff()
                    }
                }
            }
        }
    }

    // ---- on-screen keyboard ----------------------------------------------
    // Always loaded (otherwise Qt pops up its own full-width one), but hidden
    // until the button is clicked. Its own "hide" key closes it again.
    Loader {
        id: keyboardPanel
        source: "Keyboard.qml"
        width: Math.min(root.width, root.height * 1.3)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        visible: root.kbOpen
        z: 10
    }
    Connections {
        target: Qt.inputMethod
        function onVisibleChanged() {
            if (!Qt.inputMethod.visible && !root.busy) root.kbOpen = false
        }
    }

    // ---- login logic -----------------------------------------------------
    function doLogin() {
        if (busy || pw.text.length === 0) return
        busy = true
        errorText.visible = false
        sddm.login(userName, pw.text, sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            pw.text = ""
            errorText.visible = true
            shakeAnim.start()
            pw.forceActiveFocus()
            if (root.kbOpen) Qt.inputMethod.show()
        }
        function onLoginSucceeded() {
            root.busy = false
        }
    }
}
