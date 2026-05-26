import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

PopupWindow {
    id: btPopup

    visible: false
    color: "transparent"
    width: 280
    height: 360

    anchor {
        window: panel
        edges: Edges.Left | Edges.Top
        rect.x: panel.width + 8
        rect.y: (panel.height / 2) - (btPopup.height / 2)
    }

    property var devices: []
    property bool scanning: false
    property bool btEnabled: false
    property var _tempDevices: []

    function refresh() {
        scanning = true
        btCheckProc.running = true
    }

    function toggleBluetooth() {
        if (btPopup.btEnabled) {
            Qt.createQmlObject(
                'import Quickshell.Io; Process { command: ["bluetoothctl", "power", "off"]; running: true }',
                btPopup
            )
        } else {
            Qt.createQmlObject(
                'import Quickshell.Io; Process { command: ["bluetoothctl", "power", "on"]; running: true }',
                btPopup
            )
        }
        Qt.callLater(function() { refresh() })
    }

    function connectDevice(mac) {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["bluetoothctl", "connect", ' + JSON.stringify(mac) + ']; running: true }',
            btPopup
        )
        Qt.callLater(function() { refresh() })
    }

    function disconnectDevice(mac) {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["bluetoothctl", "disconnect", ' + JSON.stringify(mac) + ']; running: true }',
            btPopup
        )
        Qt.callLater(function() { refresh() })
    }

    Process {
        id: btCheckProc
        command: ["bash", "-c", "bluetoothctl show | grep 'Powered:' | awk '{print $2}'"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                btPopup.btEnabled = line.trim() === "yes"
            }
        }
        onRunningChanged: {
            if (!running) {
                if (btPopup.btEnabled) {
                    btPopup._tempDevices = []
                    btDevicesProc.running = true
                } else {
                    btPopup.devices = []
                    btPopup.scanning = false
                }
            }
        }
    }

    Process {
        id: btDevicesProc
        command: ["bash", "-c", "bluetoothctl devices Paired | while read _ mac name; do connected=$(bluetoothctl info $mac | grep 'Connected:' | awk '{print $2}'); echo \"$mac|$name|$connected\"; done"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                if (line.trim() === "") return
                var parts = line.split("|")
                if (parts.length >= 3) {
                    var arr = btPopup._tempDevices
                    arr.push({ mac: parts[0], name: parts[1], connected: parts[2] === "yes" })
                    btPopup._tempDevices = arr
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                btPopup.devices = btPopup._tempDevices
                btPopup.scanning = false
            }
        }
    }

    onVisibleChanged: {
        if (visible) refresh()
    }

    Rectangle {
        anchors.fill: parent
        color: "#2e3440"
        radius: 20
        border.color: "#3b4252"
        border.width: 1

        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: 40; rightMargin: 40 }
            height: 1; color: "#88c0d0"; opacity: 0.4; radius: 1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "\uf294  BLUETOOTH"
                    color: "#88c0d0"
                    font { bold: true; pixelSize: 10; letterSpacing: 2.5; family: "JetBrainsMono Nerd Font" }
                    Layout.fillWidth: true
                }
                Rectangle {
                    width: 26; height: 26; radius: 8
                    color: refreshArea.containsMouse ? "#3b4252" : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: btPopup.scanning ? "\uf110" : "\uf021"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                        color: "#88c0d0"
                        RotationAnimator on rotation {
                            running: btPopup.scanning
                            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                        }
                    }
                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: btPopup.refresh()
                    }
                }
            }

            // Toggle BT
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                color: "#3b4252"
                radius: 12
                border.color: btPopup.btEnabled ? "#5e81ac" : "#434c5e"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10
                    Text {
                        text: "\uf294"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 20 }
                        color: btPopup.btEnabled ? "#88c0d0" : "#4c566a"
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    Column {
                        spacing: 2
                        Layout.fillWidth: true
                        Text {
                            text: "Bluetooth"
                            color: "#eceff4"
                            font { pixelSize: 12; bold: true; family: "JetBrainsMono Nerd Font" }
                        }
                        Text {
                            text: btPopup.btEnabled ? "ENCENDIDO" : "APAGADO"
                            color: btPopup.btEnabled ? "#88c0d0" : "#4c566a"
                            font { pixelSize: 8; bold: true; letterSpacing: 1; family: "JetBrainsMono Nerd Font" }
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }
                    // Switch animado
                    Rectangle {
                        width: 42; height: 24; radius: 12
                        color: btPopup.btEnabled ? "#5e81ac" : "#434c5e"
                        Behavior on color { ColorAnimation { duration: 200 } }
                        Rectangle {
                            width: 18; height: 18; radius: 9
                            color: btPopup.btEnabled ? "#88c0d0" : "#4c566a"
                            anchors.verticalCenter: parent.verticalCenter
                            x: btPopup.btEnabled ? parent.width - width - 3 : 3
                            Behavior on x     { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation  { duration: 200 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: btPopup.toggleBluetooth()
                        }
                    }
                }
            }

            // Lista dispositivos
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#272c36"
                radius: 12
                border.color: "#3b4252"
                border.width: 1
                clip: true

                Text {
                    anchors.centerIn: parent
                    visible: btPopup.devices.length === 0 && !btPopup.scanning
                    text: btPopup.btEnabled ? "Sin dispositivos pareados" : "Bluetooth apagado"
                    color: "#4c566a"
                    font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
                }

                ListView {
                    anchors.fill: parent
                    anchors.margins: 8
                    model: btPopup.devices
                    spacing: 4
                    clip: true
                    visible: btPopup.devices.length > 0

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 42
                        radius: 10
                        color: deviceArea.containsMouse ? "#3b4252" : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8
                            Text {
                                text: "\uf294"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 15 }
                                color: modelData.connected ? "#88c0d0" : "#4c566a"
                            }
                            Column {
                                spacing: 2
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.name
                                    color: modelData.connected ? "#eceff4" : "#8a9bb0"
                                    font { pixelSize: 11; family: "JetBrainsMono Nerd Font" }
                                    elide: Text.ElideRight
                                    width: 120
                                }
                                Text {
                                    text: modelData.connected ? "CONECTADO" : "PAREADO"
                                    color: modelData.connected ? "#88c0d0" : "#4c566a"
                                    font { pixelSize: 7; bold: true; letterSpacing: 0.8; family: "JetBrainsMono Nerd Font" }
                                }
                            }
                            Rectangle {
                                width: 52; height: 22; radius: 8
                                color: deviceArea.containsMouse ?
                                       (modelData.connected ? "#4a2a2a" : "#2a3a4a") :
                                       (modelData.connected ? "#3d2a2a" : "#1e2d3d")
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.connected ? "DESCON." : "CONECTAR"
                                    color: modelData.connected ? "#bf616a" : "#88c0d0"
                                    font { pixelSize: 7; bold: true; family: "JetBrainsMono Nerd Font" }
                                }
                            }
                        }

                        MouseArea {
                            id: deviceArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.connected)
                                    btPopup.disconnectDevice(modelData.mac)
                                else
                                    btPopup.connectDevice(modelData.mac)
                            }
                        }
                    }
                }
            }
        }
    }
}
