// Battery level + percentage for the greeter, mirroring the shell's
// default "bar" battery style (modules/ii/bar/BatteryGlyph.qml ->
// ClippedProgressBar): a 30x18 pill filled to the charge level with the
// percentage number inside it, a bolt while charging, and the error
// colour at or below the shell's low threshold (20%, see
// defaults/system-config.json "battery.low").
//
// SDDM exposes no battery API to QML and the greeter cannot use the
// shell's UPower service, so the level is polled from
// /sys/class/power_supply instead. Reading local files through
// XMLHttpRequest requires QML_XHR_ALLOW_FILE_READ=1 in the greeter
// environment (managed by scripts/sddm/merge-sddm-conf.py in end4-pC);
// without it, or on a machine without a battery, every read fails and
// the indicator hides itself (present=false) rather than disturbing
// the login screen.

import "Commons"
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    // Colour of the filled part and of the number over the unfilled track.
    property color contentColor: Appearance.colors.colOnSecondaryContainer
    // Colour of the number over the filled part (a dark surface colour
    // for the usual light fill).
    property color textOnFillColor: Colors.surface
    // Mirrors the shell default battery.low (%).
    property int lowThreshold: 20

    readonly property bool present: _found > 0
    readonly property real percentage: _percentage
    readonly property bool isCharging: _charging
    readonly property bool showBolt: isCharging && percentage < 1
    readonly property int percentValue: Math.round(percentage * 100)
    readonly property color accentColor: (!isCharging && percentage * 100 <= lowThreshold)
        ? Colors.error : contentColor

    // Common Linux battery device names under /sys/class/power_supply.
    // A candidate counts as a battery when its capacity file is readable;
    // AC adapters and USB power sources have none.
    readonly property var _candidates: ["BAT0", "BAT1", "BAT2", "CMB0", "CMB1"]

    property int _found: 0
    property real _percentage: 0
    property bool _charging: false
    property bool _refreshing: false

    function _fetch(path, done) {
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE)
                done(xhr.status === 200 ? xhr.responseText.trim() : "");
        };
        xhr.open("GET", "file:///sys/class/power_supply/" + path);
        xhr.send();
    }

    function refresh() {
        if (root._refreshing)
            return;
        root._refreshing = true;
        root._collect(0, []);
    }

    function _collect(index, found) {
        if (index >= root._candidates.length) {
            root._apply(found);
            root._refreshing = false;
            return;
        }
        var name = root._candidates[index];
        root._fetch(name + "/capacity", function(capacityText) {
            var capacity = parseInt(capacityText, 10);
            if (capacityText === "" || isNaN(capacity)) {
                root._collect(index + 1, found);
                return;
            }
            var entry = { capacity: capacity, status: "", energyNow: NaN, energyFull: NaN };
            root._fetch(name + "/status", function(statusText) {
                entry.status = statusText;
                root._fetch(name + "/energy_now", function(nowText) {
                    entry.energyNow = parseInt(nowText, 10);
                    root._fetch(name + "/energy_full", function(fullText) {
                        entry.energyFull = parseInt(fullText, 10);
                        found.push(entry);
                        root._collect(index + 1, found);
                    });
                });
            });
        });
    }

    function _apply(found) {
        root._found = found.length;
        if (!found.length)
            return;
        var charging = false;
        var capacitySum = 0;
        var energyNowSum = 0;
        var energyFullSum = 0;
        var weighted = true;
        for (var i = 0; i < found.length; i++) {
            if (found[i].status === "Charging")
                charging = true;
            capacitySum += found[i].capacity;
            if (isNaN(found[i].energyNow) || isNaN(found[i].energyFull) || found[i].energyFull <= 0)
                weighted = false;
            else {
                energyNowSum += found[i].energyNow;
                energyFullSum += found[i].energyFull;
            }
        }
        root._charging = charging;
        // Multiple packs are combined energy-weighted when every pack
        // reports energy_now/energy_full (like UPower's display device);
        // otherwise the plain capacity average is used.
        root._percentage = (weighted && energyFullSum > 0)
            ? energyNowSum / energyFullSum
            : capacitySum / found.length / 100;
        if (root._percentage < 0)
            root._percentage = 0;
        if (root._percentage > 1)
            root._percentage = 1;
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()

    implicitWidth: present ? 33 : 0
    implicitHeight: present ? 18 : 0
    width: implicitWidth
    height: implicitHeight
    visible: present

    Item {
        id: bar

        width: 30
        height: 18

        Rectangle {
            id: track

            anchors.fill: parent
            radius: 6
            color: Qt.alpha(root.accentColor, 0.5)
            clip: true

            Rectangle {
                anchors {
                    left: parent.left
                    top: parent.top
                    bottom: parent.bottom
                }
                width: parent.width * root.percentage
                radius: Math.min(6, width / 2)
                color: root.accentColor
            }
        }

        // Number (and bolt) over the unfilled track, in the accent colour.
        BatteryLabel {
            anchors.centerIn: parent
            labelColor: root.accentColor
        }

        // The same number clipped to the filled part, in the fill's
        // contrasting colour, so it stays readable across the boundary.
        Item {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            width: bar.width * root.percentage
            clip: true

            BatteryLabel {
                anchors.verticalCenter: parent.verticalCenter
                x: (bar.width - implicitWidth) / 2
                labelColor: root.textOnFillColor
            }
        }

        Rectangle {
            anchors.left: track.right
            anchors.leftMargin: 1
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 10
            radius: 1
            color: Qt.alpha(root.accentColor, 0.5)

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: root.accentColor
                visible: root.percentage > 0.95
            }
        }
    }

    component BatteryLabel: RowLayout {
        id: label

        property color labelColor: root.accentColor

        spacing: 0

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2
            Layout.leftMargin: -2
            Layout.rightMargin: -2
            fill: 1
            text: "bolt"
            iconSize: Appearance.font.pixelSize.smaller
            color: label.labelColor
            visible: root.showBolt
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 2
            text: root.percentValue
            color: label.labelColor
            font {
                family: Appearance.font.family.main
                pixelSize: 13
                weight: root.percentValue > 99 ? Font.Medium : Font.DemiBold
            }
        }
    }
}
