// Config created by Keyitdev https://github.com/Keyitdev/sddm-astronaut-theme
// Copyright (C) 2022-2025 Keyitdev
// Based on https://github.com/MarianArlt/sddm-sugar-dark
// Distributed under the GPLv3+ License https://www.gnu.org/licenses/gpl-3.0.html
// Modified by 3d3f for the "ii-sddm-theme" project (2025)
// Licensed under the GNU General Public License v3.0
// Adapted from end-4's Hyprland dotfiles (https://github.com/end-4/dots-hyprland)

import "Commons"
import QtQml.Models
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects 

Item {
    id: loginContainer

    property bool loginFailed: false
    property bool isLoggingIn: false
    // True once the greeter<->daemon handshake finished (sddm.connected).
    // Submitting earlier — fast click/Enter right after the greeter
    // appears, e.g. returning via lock-screen fast user switching —
    // sends the login call into a not-yet-connected socket: SDDM never
    // sees the Login message (no journal line) and nothing starts.
    property bool loginReady: false
    property bool usePasswordChars: Settings.lock_materialShapeChars
    // Password/PIN toggle (modeToggle button): PIN mode accepts digits
    // only, asks the virtual keyboard for a numeric layout, and shows
    // the same MaterialShape figures as password entry.
    property bool pinMode: false
    readonly property bool shapedInput: usePasswordChars
    property var customShapeSequence: [MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Arrow, MaterialShape.Shape.Pill, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Diamond, MaterialShape.Shape.ClamShell, MaterialShape.Shape.Pentagon]

    // When "Other user" is picked the free-form field feeds sddm.login;
    // otherwise the dropdown selection does. Both are trimmed, and lowered
    // unless the config explicitly allows uppercase usernames.
    readonly property string typedUsername: usernameField.text.trim()
    readonly property string rawUsername: selectUser.isOtherUser ? typedUsername : selectUser.currentText.trim()
    readonly property string effectiveUsername: config.AllowUppercaseLettersInUsernames == "false" ? rawUsername.toLowerCase() : rawUsername

    Layout.minimumHeight: selectUser.isOtherUser ? (Appearance.formRowHeight * 2 + 4) : Appearance.formRowHeight
    Layout.preferredHeight: selectUser.isOtherUser ? (Appearance.formRowHeight * 2 + 4) : Appearance.formRowHeight
    Layout.maximumHeight: selectUser.isOtherUser ? (Appearance.formRowHeight * 2 + 4) : Appearance.formRowHeight
    Layout.fillHeight: false
    Layout.alignment: Qt.AlignBottom
    implicitWidth: inputRow.implicitWidth

    // Single submission path for Enter and the login button. Typing a
    // password before the gate opens is fine; only submitting waits.
    function attemptLogin() {
        if (!loginContainer.loginReady || loginContainer.isLoggingIn)
            return;
        if (!(config.AllowEmptyPassword == "true" || (effectiveUsername !== "" && password.text !== "")))
            return;
        loginContainer.isLoggingIn = true;
        loginTimeoutTimer.restart();
        sddm.login(effectiveUsername, password.text, inputContainer.selectedSession);
    }

    // Fallback in case `connected` is never delivered (e.g. display-server
    // fallback restart): Connect lands ~1-2 s after the greeter starts, so
    // 3 s is a safe bound that still opens the gate on its own.
    Timer {
        id: readyFallbackTimer
        interval: 3000
        running: true
        repeat: false
        onTriggered: loginContainer.loginReady = true
    }

    // A lost submission must not spin forever: hand the form back with
    // the typed password kept, so Enter simply retries.
    Timer {
        id: loginTimeoutTimer
        interval: 15000
        repeat: false
        onTriggered: {
            loginContainer.isLoggingIn = false;
            loginContainer.loginFailed = true;
            wrongPasswordShakeAnim.restart();
        }
    }

    function focusActiveUserField() {
        if (selectUser.isOtherUser)
            usernameField.forceActiveFocus();
        else
            password.forceActiveFocus();
    }

    ListModel {
        id: passwordCharsModel
    }

    ColumnLayout {
        id: mainColumn
        anchors.fill: parent
        spacing: selectUser.isOtherUser ? 4 : 0

        // Extra username field: only present when the dropdown's "Other user"
        // row is selected. It sits directly above the password field.
        Item {
            id: usernameFieldWrap
            visible: selectUser.isOtherUser
            Layout.preferredWidth: passwordField.implicitWidth
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignLeft
            Layout.preferredHeight: visible ? (parent.height - 4) / 2 : 0

            Loader {
                active: config.Shadow == "true" && selectUser.isOtherUser
                anchors.fill: usernameBackground
                z: -1
                sourceComponent: StyledRectangularShadow {
                    target: usernameBackground
                    anchors.fill: undefined
                }
            }

            Rectangle {
                id: usernameBackground
                anchors.fill: parent
                color: Colors.surface_container
                radius: Appearance.rounding.full
            }

            TextField {
                id: usernameField
                anchors.fill: parent
                anchors.margins: 11
                verticalAlignment: TextInput.AlignVCenter
                font.family: Appearance.font_family_main
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Colors.colOnLayer1
                placeholderText: qsTr("Username")
                placeholderTextColor: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.6)
                background: Item {}
                selectByMouse: true
                enabled: !loginContainer.isLoggingIn

                Component.onCompleted: {
                    if (selectUser.isOtherUser)
                        forceActiveFocus();
                }

                onTextEdited: {
                    if (loginContainer.loginFailed && text.length > 0)
                        loginContainer.loginFailed = false;
                }

                Keys.onReturnPressed: function(event) {
                    password.forceActiveFocus();
                    event.accepted = true;
                }
            }
        }

        RowLayout {
            id: inputRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // One single pill block holds the password/PIN field, the
            // mode toggle and the circular login button.
            Item {
                id: passwordField
                implicitHeight: Appearance.formRowHeight
                implicitWidth: 300

                Loader {
                    active: config.Shadow == "true"
                    anchors.fill: passwordBackground
                    z: -1
                    sourceComponent: StyledRectangularShadow {
                        target: passwordBackground
                        anchors.fill: undefined
                    }
                }

                Rectangle {
                    id: passwordBackground
                    anchors.fill: parent
                    color: Colors.surface_container
                    radius: Appearance.rounding.full
                    border {
                        width: 1
                        color: loginContainer.loginFailed ? Colors.error : (password.activeFocus ? Colors.primary : "transparent")
                    }

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                }

                Rectangle {
                    id: fieldBackground
                anchors.fill: parent
                color: "transparent"
                radius: Appearance.rounding.full

                // Drawn ourselves in every mode: Qt's built-in TextField
                // placeholder drifts to the top edge of the pill when the
                // field has focus with the Google Sans Flex variable font.
                Text {
                    id: customPlaceholder
                    visible: password.text.length === 0
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 128
                    verticalAlignment: Text.AlignVCenter
                    text: loginContainer.pinMode
                        ? (loginContainer.loginFailed ? "Incorrect PIN" : "Enter PIN")
                        : (loginContainer.loginFailed ? "Incorrect password" : "Enter password")
                    color: loginContainer.loginFailed ? Colors.error : Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.6)
                    font.family: Appearance.font_family_main
                    font.pixelSize: Appearance.font.pixelSize.normal
                }

                TextField {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 128
                    verticalAlignment: TextInput.AlignVCenter
                    color: loginContainer.shapedInput ? "transparent" : Colors.colOnLayer1
                    focus: true
                    focusPolicy: Qt.StrongFocus
                    Component.onCompleted: password.forceActiveFocus()

                    echoMode: TextInput.Password
                    inputMethodHints: loginContainer.pinMode ? (Qt.ImhDigitsOnly | Qt.ImhHiddenText) : Qt.ImhHiddenText
                    // customPlaceholder draws the hint (see above); the
                    // built-in one would double-render and drift.
                    placeholderText: ""
                    font.family: Appearance.font_family_main
                    font.pixelSize: Appearance.font.pixelSize.normal
                    cursorVisible: !loginContainer.shapedInput
                    opacity: loginContainer.shapedInput ? 0 : 1
                    enabled: !loginContainer.isLoggingIn
                    
                    onTextChanged: {
                        if (loginContainer.loginFailed && text.length > 0) loginContainer.loginFailed = false;
                        if (!loginContainer.shapedInput) return;

                        var currentLength = passwordCharsModel.count;
                        var newLength = text.length;
                        if (newLength > currentLength) {
                            for (var i = currentLength; i < newLength; i++) {
                                passwordCharsModel.append({"index": i});
                            }
                        } else if (newLength < currentLength) {
                            while (passwordCharsModel.count > newLength) passwordCharsModel.remove(passwordCharsModel.count - 1);
                        }
                    }
                    
                    onAccepted: loginContainer.attemptLogin()

                    // PIN mode is digits-only, whatever the keyboard sends.
                    onTextEdited: {
                        if (!loginContainer.pinMode)
                            return;
                        var clean = text.replace(/\D/g, "");
                        if (clean === text)
                            return;
                        var digitsBeforeCursor = 0;
                        for (var i = 0; i < Math.min(cursorPosition, text.length); i++) {
                            if (text.charAt(i) >= "0" && text.charAt(i) <= "9")
                                digitsBeforeCursor++;
                        }
                        password.text = clean;
                        password.cursorPosition = digitsBeforeCursor;
                    }

                    background: Item {}
                }

                PasswordChars {
                    id: passwordDisplay
                    passwordModel: passwordCharsModel
                    usePasswordChars: loginContainer.shapedInput
                    customShapeSequence: loginContainer.customShapeSequence
                    cursorPosition: password.cursorPosition
                    
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 128
                    }
                }

                SequentialAnimation {
                    id: wrongPasswordShakeAnim
                    NumberAnimation { target: passwordField; property: "Layout.leftMargin"; to: -30; duration: 50 }
                    NumberAnimation { target: passwordField; property: "Layout.leftMargin"; to: 30; duration: 50 }
                    NumberAnimation { target: passwordField; property: "Layout.leftMargin"; to: -15; duration: 40 }
                    NumberAnimation { target: passwordField; property: "Layout.leftMargin"; to: 15; duration: 40 }
                    NumberAnimation { target: passwordField; property: "Layout.leftMargin"; to: 0; duration: 30 }
                }

                Item {
                    id: capsLock

                    // Left of the mode toggle / login button trailing zone.
                    anchors.right: parent.right
                    anchors.rightMargin: 96
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 24
                    implicitHeight: 24
                    states: [
                        State {
                            name: "visible"
                            when: keyboard.capsLock

                            PropertyChanges {
                                target: capsRect
                                opacity: 1
                            }

                            PropertyChanges {
                                target: capsLockIndicator
                                opacity: 1
                                scale: 1
                            }

                        }
                    ]
                    transitions: [
                        Transition {
                            from: "*"
                            to: "visible"
                            reversible: true

                            ParallelAnimation {
                                NumberAnimation {
                                    target: capsRect
                                    property: "opacity"
                                    duration: 100
                                    easing.type: Easing.OutCubic
                                }

                                NumberAnimation {
                                    target: capsLockIndicator
                                    property: "opacity"
                                    duration: 100
                                    easing.type: Easing.OutCubic
                                }

                                NumberAnimation {
                                    target: capsLockIndicator
                                    property: "scale"
                                    duration: 100
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }
                    ]

                    Rectangle {
                        id: capsRect

                        anchors.fill: parent
                        color: Colors.error
                        radius: 4
                        opacity: 0
                    }

                    Text {
                        id: capsLockIndicator

                        property real fill: 1
                        property real truncatedFill: Math.round(fill * 100) / 100
                        property int iconSize: 24

                        anchors.centerIn: parent
                        font.family: Appearance.illogicalIconFont
                        color: Colors.on_error
                        text: "keyboard_capslock"
                        font.pixelSize: iconSize
                        opacity: 0
                        scale: 0.8
                        renderType: fill !== 0 ? Text.CurveRendering : Text.QtRendering
                        font.hintingPreference: Font.PreferFullHinting
                        font.variableAxes: {
                            "FILL": truncatedFill,
                            "opsz": iconSize
                        }
                    }

                }

            }

            // Cyclic Password/PIN switch, inside the same pill block,
            // left of the login button. Switching clears the field so
            // a password tail never leaks into PIN entry (or back).
            Button {
                id: modeToggle

                anchors {
                    right: parent.right
                    rightMargin: 54
                    verticalCenter: parent.verticalCenter
                }
                implicitWidth: 36
                implicitHeight: 36
                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                Accessible.name: loginContainer.pinMode ? qsTr("Switch to password") : qsTr("Switch to PIN")
                onClicked: {
                    loginContainer.pinMode = !loginContainer.pinMode;
                    loginContainer.loginFailed = false;
                    password.text = "";
                    password.forceActiveFocus();
                }

                background: Rectangle {
                    radius: width / 2
                    color: modeToggle.down ? Colors.surface_variant : (modeToggle.hovered ? Colors.surface_container_highest : "transparent")

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                }

                contentItem: Item {
                    MaterialSymbol {
                        anchors.centerIn: parent
                        fill: 1
                        text: loginContainer.pinMode ? "password" : "pin"
                        iconSize: 20
                        color: modeToggle.hovered ? Colors.on_surface : Colors.on_surface_variant
                    }

                }

            }

            Button {
                id: loginButton

                anchors {
                    right: parent.right
                    rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                implicitWidth: 40
                implicitHeight: 40
                text: ""
                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                enabled: loginContainer.loginReady && !loginContainer.isLoggingIn && (config.AllowEmptyPassword == "true" || (effectiveUsername !== "" && password.text !== ""))
                onPressed: {
                    if (loginContainer.loginReady && !loginContainer.isLoggingIn)
                        loginRipple.state = "active";

                }
                onReleased: loginRipple.state = ""
                onClicked: loginContainer.attemptLogin()

                MouseArea {
                    anchors.fill: parent
                    cursorShape: loginButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onPressed: mouse.accepted = false
                }

                contentItem: Item {
                    anchors.fill: parent

                    Text {
                        id: arrowIcon

                        anchors.centerIn: parent
                        font.family: Appearance.illogicalIconFont
                        font.pixelSize: 22
                        color: loginButton.enabled ? Colors.on_primary : Colors.on_surface_variant
                        text: "arrow_right_alt"
                        opacity: loginContainer.isLoggingIn ? 0 : 1
                        scale: loginContainer.isLoggingIn ? 0.5 : 1
                        rotation: loginContainer.isLoggingIn ? 90 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                    }

                    Canvas {
                        id: spinner

                        property color spinnerColor: Colors.on_primary

                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        opacity: loginContainer.isLoggingIn ? 1 : 0
                        scale: loginContainer.isLoggingIn ? 1 : 0.5
                        rotation: 0
                        antialiasing: true
                        visible: opacity > 0
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.strokeStyle = spinnerColor;
                            ctx.lineWidth = 2.5;
                            ctx.lineCap = "round";
                            ctx.beginPath();
                            ctx.arc(width / 2, height / 2, (width / 2) - 2, 0, Math.PI * 1.5);
                            ctx.stroke();
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: Appearance.animation.elementMoveFast.duration
                                easing.type: Appearance.animation.elementMoveFast.type
                                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                            }

                        }

                        RotationAnimator on rotation {
                            running: loginContainer.isLoggingIn
                            from: 0
                            to: 360
                            duration: 1000
                            loops: Animation.Infinite
                        }

                    }

                }

                background: Rectangle {
                    id: buttonBackground

                    color: loginContainer.isLoggingIn ? Colors.primary : (loginButton.enabled ? Colors.primary : Colors.surface_variant)
                    radius: width / 2

                    Rectangle {
                        id: loginRipple

                        anchors.centerIn: parent
                        width: 0
                        height: 0
                        radius: width / 2
                        color: Colors.on_primary
                        opacity: 0
                        transitions: [
                            Transition {
                                to: "active"

                                NumberAnimation {
                                    properties: "width,height,opacity"
                                    duration: Appearance.animation.clickBounce.duration
                                    easing.type: Appearance.animation.clickBounce.type
                                    easing.bezierCurve: Appearance.animation.clickBounce.bezierCurve
                                }

                            },
                            Transition {
                                to: ""

                                SequentialAnimation {
                                    NumberAnimation {
                                        properties: "opacity"
                                        duration: Appearance.animation.clickBounce.duration
                                        easing.type: Appearance.animation.clickBounce.type
                                        easing.bezierCurve: Appearance.animation.clickBounce.bezierCurve
                                        to: 0
                                    }

                                    ScriptAction {
                                        script: {
                                            loginRipple.width = 0;
                                            loginRipple.height = 0;
                                        }
                                    }

                                }

                            }
                        ]

                        states: State {
                            name: "active"

                            PropertyChanges {
                                target: loginRipple
                                width: parent.width * 1.5
                                height: parent.height * 1.5
                                opacity: 0.3
                            }

                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animation.elementMoveFast.duration
                            easing.type: Appearance.animation.elementMoveFast.type
                            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                        }

                    }

                }

            }

        }

        }

    }

    Connections {
        function onConnected() {
            loginContainer.loginReady = true;
            readyFallbackTimer.stop();
        }

        function onLoginFailed() {
            loginTimeoutTimer.stop();
            loginContainer.loginFailed = true;
            loginContainer.isLoggingIn = false;
            usernameField.text = "";
            password.text = "";
            wrongPasswordShakeAnim.restart();
            password.forceActiveFocus();
        }

        function onLoginSucceeded() {
            loginTimeoutTimer.stop();
            loginContainer.isLoggingIn = false;
        }

        target: sddm
    }

}
