import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

PopupWindow {
    id: wifiPopup

    visible: false
    color: "transparent"
    width: 280
    height: 380

    anchor {
        window: panel
        edges: Edges.Left | Edges.Top
        rect.x: panel.width + 8
        rect.y: (panel.height / 2) - (wifiPopup.height / 2)
    }

    property string connectedNetwork: ""
    property var networks: []
    property bool scanning: false
    property var _tempNetworks: []

    function scanNetworks() {
        scanning = true
        _tempNetworks = []
        connectedNetwork = ""
        nmcliProc.running = true
    }

    function connectNetwork(ssid) {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["nmcli", "device", "wifi", "connect", ' + JSON.stringify(ssid) + ']; running: true }',
            wifiPopup
        )
        Qt.callLater(function() { scanNetworks() })
    }

    function disconnectNetwork() {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["nmcli", "device", "disconnect", "wlan0"]; running: true }',
            wifiPopup
        )
        Qt.callLater(function() { scanNetworks() })
    }

    Process {
        id: nmcliProc
        command: ["bash", "-c", "nmcli -t -f SSID,SIGNAL,ACTIVE device wifi list 2>/dev/null | head -20"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                if (line.trim() === "") return
                var parts = line.split(":")
                if (parts.length >= 3 && parts[0] !== "") {
                    var ssid = parts[0]
                    var signal = parseInt(parts[1]) || 0
                    var active = parts[2] === "yes"
                    if (active) wifiPopup.connectedNetwork = ssid
                    var found = false
                    for (var j = 0; j < wifiPopup._tempNetworks.length; j++) {
                        if (wifiPopup._tempNetworks[j].ssid === ssid) { found = true; break }
                    }
                    if (!found) {
                        var arr = wifiPopup._tempNetworks
                        arr.push({ ssid: ssid, signal: signal, active: active })
                        wifiPopup._tempNetworks = arr
                    }
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                wifiPopup.networks = wifiPopup._tempNetworks
                wifiPopup.scanning = false
            }
        }
    }

    onVisibleChanged: {
        if (visible) scanNetworks()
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
                    text: "\uf1eb  WIFI"
                    color: "#88c0d0"
                    font { bold: true; pixelSize: 10; letterSpacing: 2.5; family: "JetBrainsMono Nerd Font" }
                    Layout.fillWidth: true
                }
                Rectangle {
                    width: 26; height: 26; radius: 8
                    color: scanArea.containsMouse ? "#3b4252" : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: wifiPopup.scanning ? "\uf110" : "\uf021"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                        color: "#88c0d0"
                        RotationAnimator on rotation {
                            running: wifiPopup.scanning
                            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                        }
                    }
                    MouseArea {
                        id: scanArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: wifiPopup.scanNetworks()
                    }
                }
            }

            // Red conectada
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                color: "#3b4252"
                radius: 12
                border.color: "#5e81ac"
                border.width: 1
                visible: wifiPopup.connectedNetwork !== ""

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10
                    Text {
                        text: "\uf1eb"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 18 }
                        color: "#88c0d0"
                    }
                    Column {
                        spacing: 2
                        Layout.fillWidth: true
                        Text {
                            text: wifiPopup.connectedNetwork
                            color: "#eceff4"
                            font { pixelSize: 11; bold: true; family: "JetBrainsMono Nerd Font" }
                            elide: Text.ElideRight
                            width: 130
                        }
                        Text {
                            text: "CONECTADO"
                            color: "#88c0d0"
                            font { pixelSize: 7; bold: true; letterSpacing: 1; family: "JetBrainsMono Nerd Font" }
                        }
                    }
                    Rectangle {
                        width: 62; height: 24; radius: 8
                        color: disconnectArea.containsMouse ? "#4a2a2a" : "#3d2a2a"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "DESCONECTAR"
                            color: "#bf616a"
                            font { pixelSize: 6; bold: true; family: "JetBrainsMono Nerd Font" }
                        }
                        MouseArea {
                            id: disconnectArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: wifiPopup.disconnectNetwork()
                        }
                    }
                }
            }

            // Lista redes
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
                    visible: wifiPopup.networks.length === 0 && !wifiPopup.scanning
                    text: "Sin redes disponibles"
                    color: "#4c566a"
                    font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
                }

                ListView {
                    anchors.fill: parent
                    anchors.margins: 8
                    model: wifiPopup.networks
                    spacing: 4
                    clip: true

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 38
                        radius: 10
                        color: netArea.containsMouse ? "#3b4252" : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8
                            Text {
                                text: modelData.signal > 75 ? "\uf1eb" :
                                      modelData.signal > 50 ? "\uf1eb" :
                                      modelData.signal > 25 ? "\uf1eb" : "\uf1eb"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 14 }
                                color: modelData.active ? "#88c0d0" : "#4c566a"
                                opacity: modelData.signal > 75 ? 1.0 :
                                         modelData.signal > 50 ? 0.75 :
                                         modelData.signal > 25 ? 0.5 : 0.3
                            }
                            Text {
                                text: modelData.ssid
                                color: modelData.active ? "#eceff4" : "#8a9bb0"
                                font { pixelSize: 11; family: "JetBrainsMono Nerd Font" }
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.signal + "%"
                                color: "#4c566a"
                                font { pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                            }
                        }

                        MouseArea {
                            id: netArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!modelData.active) wifiPopup.connectNetwork(modelData.ssid)
                        }
                    }
                }
            }
        }
    }
}
