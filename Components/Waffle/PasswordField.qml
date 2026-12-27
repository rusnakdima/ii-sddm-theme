// Adapted from syrupderg's win11-sddm-theme (https://github.com/syrupderg/win11-sddm-theme)
// Modified by 3d3f for "ii-sddm-theme" 

import "../"
import "../../"
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls

TextField {
    id: passwordField

    property string userName: ""
    property int userSession: 0
    // Cyclic Password/PIN toggle (modeToggle button): PIN mode accepts
    // digits only and uses a numeric virtual-keyboard layout.
    property bool pinMode: false

    readonly property bool isHighlighted: hovered || activeFocus || revealButton.hovered || loginButton.hovered || revealButton.pressed || loginButton.pressed
    readonly property bool isInputActive: activeFocus || revealButton.pressed || loginButton.pressed

    signal loginRequested(string username, string password, int session)

    width: 296
    height: 36
    focus: true
    focusPolicy: Qt.StrongFocus
    selectByMouse: true
    hoverEnabled: true
    horizontalAlignment: TextInput.AlignLeft
    verticalAlignment: TextInput.AlignVCenter
    leftPadding: 12
    rightPadding: revealButton.visible ? 105 : 70
    echoMode: revealButton.isRevealed ? TextInput.Normal : TextInput.Password
    inputMethodHints: pinMode ? (Qt.ImhDigitsOnly | Qt.ImhHiddenText) : Qt.ImhHiddenText
    placeholderText: ""
    color: Appearance.highContrastEnabled ? "#FFFFFF" : Colors.on_surface
    selectionColor: Appearance.highContrastEnabled ? "#1AEBFF" : Colors.primary
    renderType: Text.QtRendering
    onTextChanged: revealButton.visible = (text !== "")
    onAccepted: loginButton.clicked()

    // PIN mode is digits-only, whatever the keyboard sends.
    onTextEdited: {
        if (!pinMode)
            return;
        var clean = text.replace(/\D/g, "");
        if (clean === text)
            return;
        var digitsBeforeCursor = 0;
        for (var i = 0; i < Math.min(cursorPosition, text.length); i++) {
            if (text.charAt(i) >= "0" && text.charAt(i) <= "9")
                digitsBeforeCursor++;
        }
        text = clean;
        cursorPosition = digitsBeforeCursor;
    }

    font {
        family: Appearance.waffleFont
        pixelSize: 14
    }

    Text {
        id: customPlaceholder

        text: passwordField.pinMode ? "PIN" : "Password"
        font: passwordField.font
        color: Appearance.highContrastEnabled ? "#FFFFFF" : Colors.on_surface
        opacity: Appearance.highContrastEnabled ? 1 : 0.8
        visible: passwordField.text === ""
        anchors.fill: parent
        anchors.leftMargin: passwordField.leftPadding
        verticalAlignment: Text.AlignVCenter
        renderType: Text.QtRendering
    }

    LoginButton {
        id: loginButton

        z: 2
        onClicked: {
            passwordField.loginRequested(passwordField.userName, passwordField.text, passwordField.userSession);
        }

        anchors {
            right: parent.right
            rightMargin: 6
            verticalCenter: parent.verticalCenter
        }

    }

    Timer {
        id: loginTooltipTimer

        interval: 1000
        onTriggered: customLoginTip.visible = true
    }

    Connections {
        function onHoveredChanged() {
            if (loginButton.hovered) {
                loginTooltipTimer.restart();
            } else {
                loginTooltipTimer.stop();
                customLoginTip.visible = false;
            }
        }

        target: loginButton
    }

    Rectangle {
        id: customLoginTip

        visible: false
        x: loginButton.x + (loginButton.width - width) / 2
        y: -height - 10
        width: tipText.implicitWidth + 22
        height: tipText.implicitHeight + 12
        color: Appearance.highContrastEnabled ? "#000000" : Appearance.wafflePopupBackground
        border.color: Appearance.highContrastEnabled ? "#FFFFFF" : Appearance.wafflePopupBorder
        border.width: 1
        radius: 0
        z: 3
        opacity: visible ? 1 : 0

        TooltipText {
            id: tipText

            text: "Submit"
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }

        }

    }

    RevealButton {
        id: revealButton

        visible: false
        focusPolicy: Qt.NoFocus
        z: 2

        anchors {
            right: loginButton.left
            rightMargin: 4
            verticalCenter: parent.verticalCenter
        }

    }

    // Cyclic Password/PIN switch, left of the reveal/login buttons
    // inside the same field block. Switching clears the field.
    Button {
        id: modeToggle

        hoverEnabled: true
        focusPolicy: Qt.NoFocus
        width: 26
        height: 22
        anchors {
            right: loginButton.left
            rightMargin: revealButton.visible ? 34 : 4
            verticalCenter: parent.verticalCenter
        }
        Accessible.name: passwordField.pinMode ? qsTr("Switch to password") : qsTr("Switch to PIN")
        onClicked: {
            passwordField.pinMode = !passwordField.pinMode;
            passwordField.text = "";
            passwordField.forceActiveFocus();
        }

        contentItem: Text {
            color: Appearance.highContrastEnabled ? "#FFFFFF" : (modeToggle.down ? Colors.on_surface_variant : Colors.on_surface)
            // Fluent: pin_24_regular / password_24_regular
            text: passwordField.pinMode ? "\uf59e" : "\uf602"
            font.family: Appearance.waffleIconFont
            font.pixelSize: 17
            renderType: Text.QtRendering
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            color: {
                if (Appearance.highContrastEnabled)
                    return "#000000";
                if (modeToggle.down)
                    return "#08FFFFFF";
                return modeToggle.hovered ? "#15FFFFFF" : "transparent";
            }
            radius: 4

            Behavior on color {
                ColorAnimation {
                    duration: 100
                }

            }

        }

    }

    MouseArea {
        cursorShape: Qt.IBeamCursor
        acceptedButtons: Qt.NoButton

        anchors {
            fill: parent
            rightMargin: revealButton.visible ? 100 : 65
        }

    }

    background: Rectangle {
        radius: 6
        color: Appearance.highContrastEnabled ? "#000000" : (passwordField.isHighlighted ? Colors.transparentize(Colors.surface, 0.3) : Colors.transparentize(Colors.surface, 0.9))

        border {
            color: Appearance.highContrastEnabled ? (passwordField.isInputActive ? "#1AEBFF" : "#FFFFFF") : Colors.transparentize(Colors.on_surface, 0.85)
            width: Appearance.highContrastEnabled ? 2 : 1.2
        }

        Item {
            visible: !Appearance.highContrastEnabled
            width: parent.width
            height: 2
            anchors.bottom: parent.bottom
            clip: true

            Rectangle {
                width: parent.width
                height: 36
                radius: 6
                anchors.bottom: parent.bottom
                color: "transparent"

                border {
                    width: 2.5
                    color: passwordField.isInputActive ? Colors.primary : Colors.transparentize(Colors.on_surface, 0.3)
                }

            }

        }

    }

}
