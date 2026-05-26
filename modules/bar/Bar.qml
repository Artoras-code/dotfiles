import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../widgets" 

PanelWindow {
    id: panel

    anchors {
        top: true
        bottom: true
        left: true
    }

    implicitWidth: 52
    margins {
        top: 8
        bottom: 8
        left: 8
    }
    color: "transparent"

    function launch(cmd) {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ' + JSON.stringify(cmd) + '; running: true }',
            panel
        )
    }

    // Batería
    property int batteryPercent: 0
    property bool batteryCharging: false

    Process {
        id: batteryProc
        command: ["bash", "-c", "cat /sys/class/power_supply/BAT1/capacity && cat /sys/class/power_supply/BAT1/status"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                var val = parseInt(line)
                if (!isNaN(val)) {
                    panel.batteryPercent = val
                } else if (line.trim() === "Charging") {
                    panel.batteryCharging = true
                } else if (line.trim() === "Discharging") {
                    panel.batteryCharging = false
                }
            }
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: batteryProc.running = true
    }

    Rectangle {
        id: barBackground
        anchors.fill: parent
        color: "#1e1e2e"
        radius: 20

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 0

            // ── LANZADOR ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 48

                Rectangle {
                    anchors.centerIn: parent
                    width: 36; height: 36; radius: 12
                    color: launcherArea.containsMouse ? "#313244" : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: "\uf0c9"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 18 }
                        color: launcherArea.containsMouse ? "#cdd6f4" : "#585b70"
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                    MouseArea {
                        id: launcherArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: launch(["rofi", "-show", "drun"])
                    }
                }
            }

            // ── DIVIDER ──
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.topMargin: 2; Layout.bottomMargin: 2
                color: "#313244"
            }

            // ── WORKSPACES ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: workspaceCol.implicitHeight + 16

                Column {
                    id: workspaceCol
                    anchors.centerIn: parent
                    spacing: 10

                    Repeater {
                        model: Hyprland.workspaces
                        Item {
                            width: 32; height: 32
                            Rectangle {
                                anchors.centerIn: parent
                                width: modelData.active ? 12 : 7
                                height: modelData.active ? 12 : 7
                                radius: width / 2
                                color: modelData.active ? "#cba6f7" : (wsArea.containsMouse ? "#6c7086" : "#45475a")
                                Behavior on width  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Rectangle {
                                    visible: modelData.active
                                    anchors.centerIn: parent
                                    width: 20; height: 20; radius: 10
                                    color: "transparent"
                                    border.color: "#cba6f7"
                                    border.width: 1
                                    opacity: 0.3
                                }
                            }
                            MouseArea {
                                id: wsArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch("workspace " + modelData.id)
                            }
                        }
                    }
                }
            }

            // ── DIVIDER ──
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.topMargin: 2; Layout.bottomMargin: 2
                color: "#313244"
            }

            // ── APPS FIJAS ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: appsCol.implicitHeight + 8

                Column {
                    id: appsCol
                    anchors.centerIn: parent
                    spacing: 6

                    // Discord
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: discordArea.containsMouse ? "#313244" : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\udb80\ude8b"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 19 }
                            color: discordArea.containsMouse ? "#89b4fa" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: discordArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: launch(["discord"])
                        }
                    }

                    // Firefox
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: browserArea.containsMouse ? "#313244" : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf269"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 19 }
                            color: browserArea.containsMouse ? "#fab387" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: browserArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: launch(["firefox"])
                        }
                    }

                    // Terminal
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: termArea.containsMouse ? "#313244" : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf120"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 19 }
                            color: termArea.containsMouse ? "#a6e3a1" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: termArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: launch(["kitty"])
                        }
                    }
                }
            }

            // ── SPACER ──
            Item { Layout.fillHeight: true }

            // ── RELOJ (centrado) ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 60

                Rectangle {
                    id: clockWidget
                    anchors.centerIn: parent
                    width: 36; height: 54; radius: 12
                    color: clockArea.containsMouse ? "#313244" : "#181825"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    property string hours:   "00"
                    property string minutes: "00"
                    property string ampm:    "AM"

                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: {
                            var date = new Date()
                            var h = date.getHours()
                            clockWidget.ampm    = h >= 12 ? "PM" : "AM"
                            clockWidget.hours   = Qt.formatDateTime(date, "hh")
                            clockWidget.minutes = Qt.formatDateTime(date, "mm")
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 0
                        Text {
                            text: clockWidget.hours
                            color: "#cdd6f4"
                            font { pixelSize: 14; bold: true; family: "JetBrainsMono Nerd Font" }
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            text: clockWidget.minutes
                            color: "#cba6f7"
                            font { pixelSize: 14; bold: true; family: "JetBrainsMono Nerd Font" }
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            text: clockWidget.ampm
                            color: "#585b70"
                            font { pixelSize: 9; bold: true; family: "JetBrainsMono Nerd Font" }
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }

                    MouseArea {
                        id: clockArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dashboardPopup.visible = !dashboardPopup.visible
                    }
                }
            }

            // ── SPACER ──
            Item { Layout.fillHeight: true }

            // ── SISTEMA ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: sysCol.implicitHeight + 8

                Column {
                    id: sysCol
                    anchors.centerIn: parent
                    spacing: 6

                    // Volumen
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: volArea.containsMouse ? "#313244" : (volumePopup.visible ? "#2a2a3d" : "transparent")
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf028"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 17 }
                            color: (volArea.containsMouse || volumePopup.visible) ? "#cba6f7" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: volArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                volumePopup.visible = !volumePopup.visible
                                if (wifiPopup.visible) wifiPopup.visible = false
                                if (btPopup.visible) btPopup.visible = false
                            }
                        }
                    }

                    // WiFi
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: wifiArea.containsMouse ? "#313244" : (wifiPopup.visible ? "#2a2a3d" : "transparent")
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf1eb"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 17 }
                            color: (wifiArea.containsMouse || wifiPopup.visible) ? "#89b4fa" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: wifiArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wifiPopup.visible = !wifiPopup.visible
                                if (btPopup.visible) btPopup.visible = false
                                if (volumePopup.visible) volumePopup.visible = false
                            }
                        }
                    }

                    // Bluetooth
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: btArea.containsMouse ? "#313244" : (btPopup.visible ? "#2a2a3d" : "transparent")
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf294"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 17 }
                            color: (btArea.containsMouse || btPopup.visible) ? "#89b4fa" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: btArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                btPopup.visible = !btPopup.visible
                                if (wifiPopup.visible) wifiPopup.visible = false
                                if (volumePopup.visible) volumePopup.visible = false
                            }
                        }
                    }

                    // Batería
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: "#181825"
                        Column {
                            anchors.centerIn: parent
                            spacing: 1
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: panel.batteryCharging ? "\uf0e7" :
                                      panel.batteryPercent > 80 ? "\uf240" :
                                      panel.batteryPercent > 60 ? "\uf241" :
                                      panel.batteryPercent > 40 ? "\uf242" :
                                      panel.batteryPercent > 20 ? "\uf243" : "\uf244"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 15 }
                                color: panel.batteryPercent <= 20 ? "#f38ba8" :
                                       panel.batteryPercent <= 50 ? "#fab387" : "#a6e3a1"
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: panel.batteryPercent + "%"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 8; bold: true }
                                color: panel.batteryPercent <= 20 ? "#f38ba8" :
                                       panel.batteryPercent <= 50 ? "#fab387" : "#a6e3a1"
                            }
                        }
                    }

                    // Apagado
                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: powerArea.containsMouse ? "#3d1f2a" : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf011"
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 17 }
                            color: powerArea.containsMouse ? "#f38ba8" : "#585b70"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: powerArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: launch(["rofi", "-show", "power-menu", "-modi", "power-menu:rofi-power-menu"])
                        }
                    }
                }
            }
        }
    }

    Dashboard {
        id: dashboardPopup
        parentWindow: panel
    }

    WifiPopup {
        id: wifiPopup
    }

    BluetoothPopup {
        id: btPopup
    }

    VolumePopup {
        id: volumePopup
    }
}
