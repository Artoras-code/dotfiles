import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

PopupWindow {
    id: volumePopup

    visible: false
    color: "transparent"
    width: 300
    height: 500

    anchor {
        window: panel
        edges: Edges.Left | Edges.Top
        rect.x: panel.width + 8
        rect.y: (panel.height / 2) - (volumePopup.height / 2)
    }

    property int masterVolume: 0
    property bool masterMuted: false
    property int micVolume: 0
    property bool micMuted: false
    property var sinks: []
    property string activeSink: ""
    property var appStreams: []
    property var _tempSinks: []
    property var _tempStreams: []
    property bool _readingSinks: true

    function refresh() {
        _tempSinks = []
        _tempStreams = []
        _readingSinks = true
        masterProc.running = true
        micProc.running = true
        sinksProc.running = true
        streamsProc.running = true
    }

    function setMasterVolume(vol) {
        vol = Math.max(0, Math.min(150, vol))
        masterVolume = vol
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-sink-volume", "@DEFAULT_SINK@", "' + vol + '%"]; running: true }',
            volumePopup
        )
    }

    function toggleMasterMute() {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]; running: true }',
            volumePopup
        )
        masterMuted = !masterMuted
    }

    function setMicVolume(vol) {
        vol = Math.max(0, Math.min(100, vol))
        micVolume = vol
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-source-volume", "@DEFAULT_SOURCE@", "' + vol + '%"]; running: true }',
            volumePopup
        )
    }

    function toggleMicMute() {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"]; running: true }',
            volumePopup
        )
        micMuted = !micMuted
    }

    function setSink(sinkName) {
        activeSink = sinkName
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-default-sink", ' + JSON.stringify(sinkName) + ']; running: true }',
            volumePopup
        )
    }

    function setAppVolume(streamId, vol) {
        vol = Math.max(0, Math.min(100, vol))
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["pactl", "set-sink-input-volume", "' + streamId + '", "' + vol + '%"]; running: true }',
            volumePopup
        )
        // Actualiza el volumen en la lista localmente
        var arr = []
        for (var i = 0; i < appStreams.length; i++) {
            var s = appStreams[i]
            if (s.id === streamId) s = { id: s.id, name: s.name, volume: vol, muted: s.muted }
            arr.push(s)
        }
        appStreams = arr
    }

    // Volumen master
    Process {
        id: masterProc
        command: ["bash", "-c", "pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\\d+(?=%)' | head -1 && pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}'"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var val = parseInt(line)
                if (!isNaN(val)) volumePopup.masterVolume = val
                else volumePopup.masterMuted = (line === "yes")
            }
        }
    }

    // Micrófono
    Process {
        id: micProc
        command: ["bash", "-c", "pactl get-source-volume @DEFAULT_SOURCE@ | grep -oP '\\d+(?=%)' | head -1 && pactl get-source-mute @DEFAULT_SOURCE@ | awk '{print $2}'"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var val = parseInt(line)
                if (!isNaN(val)) volumePopup.micVolume = val
                else volumePopup.micMuted = (line === "yes")
            }
        }
    }

    // Dispositivos de salida
    Process {
        id: sinksProc
        command: ["bash", "-c", "echo SINKS && pactl list short sinks | awk '{print $2}' && echo DEFAULT && pactl get-default-sink"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "" || line === "SINKS") return
                if (line === "DEFAULT") {
                    volumePopup._readingSinks = false
                    return
                }
                if (volumePopup._readingSinks) {
                    var arr = volumePopup._tempSinks
                    arr.push(line)
                    volumePopup._tempSinks = arr
                } else {
                    volumePopup.activeSink = line
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                volumePopup.sinks = volumePopup._tempSinks
            }
        }
    }

    // Mixer por app
    Process {
        id: streamsProc
        command: ["bash", "-c", "pactl list sink-inputs short | awk '{print $1\"|\"$2}'"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var parts = line.split("|")
                if (parts.length >= 1 && parts[0] !== "") {
                    var arr = volumePopup._tempStreams
                    arr.push({ id: parts[0], name: "Stream " + parts[0], volume: 100, muted: false })
                    volumePopup._tempStreams = arr
                }
            }
        }
        onRunningChanged: {
            if (!running && volumePopup._tempStreams.length > 0) {
                // Obtener info detallada de cada stream
                var ids = volumePopup._tempStreams.map(function(s) { return s.id }).join(" ")
                detailProc.ids = volumePopup._tempStreams
                detailProc.running = true
            } else if (!running) {
                volumePopup.appStreams = []
            }
        }
    }

    // Detalles de cada stream
    Process {
        id: detailProc
        property var ids: []
        command: ["bash", "-c", "pactl list sink-inputs | awk '/Sink Input/{id=substr($3,2)} /application.name/{gsub(/.*= \"/,\"\"); gsub(/\".*/,\"\"); name=$0} /Volume:.*%/{match($0,/([0-9]+)%/,a); vol=a[1]} /Mute:/{mute=$2; print id\"|\"name\"|\"vol\"|\"mute}'"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var parts = line.split("|")
                if (parts.length >= 4) {
                    var arr = volumePopup._tempStreams
                    for (var i = 0; i < arr.length; i++) {
                        if (arr[i].id === parts[0]) {
                            arr[i].name = parts[1] || "App"
                            arr[i].volume = parseInt(parts[2]) || 100
                            arr[i].muted = parts[3] === "yes"
                            break
                        }
                    }
                    volumePopup._tempStreams = arr
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                volumePopup.appStreams = volumePopup._tempStreams
                volumePopup._tempStreams = []
            }
        }
    }

    onVisibleChanged: {
        if (visible) refresh()
    }

    Rectangle {
        anchors.fill: parent
        color: "#1e1e2e"
        radius: 20

        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: 40; rightMargin: 40 }
            height: 1; color: "#cba6f7"; opacity: 0.4; radius: 1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "\uf028  VOLUMEN"
                    color: "#cba6f7"
                    font { bold: true; pixelSize: 10; letterSpacing: 2.5; family: "JetBrainsMono Nerd Font" }
                    Layout.fillWidth: true
                }
                Rectangle {
                    width: 26; height: 26; radius: 8
                    color: refreshArea.containsMouse ? "#313244" : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: "\uf021"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                        color: "#cba6f7"
                    }
                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: volumePopup.refresh()
                    }
                }
            }

            // ── VOLUMEN MASTER ──
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                color: "#181825"
                radius: 14

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            width: 28; height: 28; radius: 8
                            color: muteBtn.containsMouse ? "#313244" : "transparent"
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Text {
                                anchors.centerIn: parent
                                text: volumePopup.masterMuted ? "\uf026" :
                                      volumePopup.masterVolume > 50 ? "\uf028" : "\uf027"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 15 }
                                color: volumePopup.masterMuted ? "#f38ba8" : "#cba6f7"
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                            MouseArea {
                                id: muteBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: volumePopup.toggleMasterMute()
                            }
                        }
                        Text {
                            text: "Salida"
                            color: "#6c7086"
                            font { pixelSize: 11; family: "JetBrainsMono Nerd Font" }
                            Layout.fillWidth: true
                        }
                        Text {
                            text: volumePopup.masterVolume + "%"
                            color: "#cdd6f4"
                            font { pixelSize: 12; bold: true; family: "JetBrainsMono Nerd Font" }
                            Layout.minimumWidth: 40
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 5; radius: 3
                            color: "#313244"

                            Rectangle {
                                width: Math.min(parent.width, parent.width * (volumePopup.masterVolume / 100))
                                height: parent.height; radius: 3
                                color: volumePopup.masterMuted ? "#45475a" : "#cba6f7"
                                Behavior on width { NumberAnimation { duration: 80 } }
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -8
                            onClicked: volumePopup.setMasterVolume(Math.round(mouseX / width * 100))
                            onPositionChanged: if (pressed) volumePopup.setMasterVolume(Math.round(mouseX / width * 100))
                        }
                    }
                }
            }

            // ── MICRÓFONO ──
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                color: "#181825"
                radius: 14

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            width: 28; height: 28; radius: 8
                            color: micMuteBtn.containsMouse ? "#313244" : "transparent"
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Text {
                                anchors.centerIn: parent
                                text: volumePopup.micMuted ? "\uf131" : "\uf130"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 15 }
                                color: volumePopup.micMuted ? "#f38ba8" : "#a6e3a1"
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                            MouseArea {
                                id: micMuteBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: volumePopup.toggleMicMute()
                            }
                        }
                        Text {
                            text: "Micrófono"
                            color: "#6c7086"
                            font { pixelSize: 11; family: "JetBrainsMono Nerd Font" }
                            Layout.fillWidth: true
                        }
                        Text {
                            text: volumePopup.micVolume + "%"
                            color: "#cdd6f4"
                            font { pixelSize: 12; bold: true; family: "JetBrainsMono Nerd Font" }
                            Layout.minimumWidth: 40
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 5; radius: 3
                            color: "#313244"

                            Rectangle {
                                width: Math.min(parent.width, parent.width * (volumePopup.micVolume / 100))
                                height: parent.height; radius: 3
                                color: volumePopup.micMuted ? "#45475a" : "#a6e3a1"
                                Behavior on width { NumberAnimation { duration: 80 } }
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -8
                            onClicked: volumePopup.setMicVolume(Math.round(mouseX / width * 100))
                            onPositionChanged: if (pressed) volumePopup.setMicVolume(Math.round(mouseX / width * 100))
                        }
                    }
                }
            }

            // ── DISPOSITIVOS DE SALIDA ──
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: sinksCol.implicitHeight + 20
                color: "#181825"
                radius: 14
                visible: volumePopup.sinks.length > 0

                Column {
                    id: sinksCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    Text {
                        text: "DISPOSITIVO DE SALIDA"
                        color: "#45475a"
                        font { pixelSize: 8; bold: true; letterSpacing: 1.5; family: "JetBrainsMono Nerd Font" }
                        bottomPadding: 4
                    }

                    Repeater {
                        model: volumePopup.sinks
                        Rectangle {
                            width: sinksCol.width
                            height: 32
                            radius: 8
                            color: sinkArea.containsMouse ? "#313244" :
                                   (modelData === volumePopup.activeSink ? "#2a2a3d" : "transparent")
                            Behavior on color { ColorAnimation { duration: 100 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8
                                Text {
                                    text: modelData === volumePopup.activeSink ? "\uf58f" : "\uf025"
                                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                                    color: modelData === volumePopup.activeSink ? "#cba6f7" : "#45475a"
                                }
                                Text {
                                    text: {
                                        var n = modelData.toLowerCase()
                                        if (n.includes("hdmi")) return "HDMI"
                                        if (n.includes("headphone") || n.includes("analog")) return "Auriculares"
                                        if (n.includes("speaker")) return "Parlantes"
                                        if (n.includes("usb")) return "USB Audio"
                                        if (n.includes("bluetooth")) return "Bluetooth"
                                        return modelData
                                    }
                                    color: modelData === volumePopup.activeSink ? "#cdd6f4" : "#6c7086"
                                    font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    visible: modelData === volumePopup.activeSink
                                    text: "\uf00c"
                                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 10 }
                                    color: "#cba6f7"
                                }
                            }

                            MouseArea {
                                id: sinkArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: volumePopup.setSink(modelData)
                            }
                        }
                    }
                }
            }

            // ── MIXER ──
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#181825"
                radius: 14
                clip: true

                Column {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    Text {
                        text: "MIXER"
                        color: "#45475a"
                        font { pixelSize: 8; bold: true; letterSpacing: 1.5; family: "JetBrainsMono Nerd Font" }
                        bottomPadding: 2
                    }

                    Text {
                        visible: volumePopup.appStreams.length === 0
                        text: "Sin apps reproduciendo audio"
                        color: "#45475a"
                        font { pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                        topPadding: 6
                    }

                    Repeater {
                        model: volumePopup.appStreams
                        Item {
                            width: parent.width - 24
                            height: 46

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "\uf001"
                                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 11 }
                                        color: "#89b4fa"
                                    }
                                    Text {
                                        text: modelData.name
                                        color: "#cdd6f4"
                                        font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.volume + "%"
                                        color: "#6c7086"
                                        font { pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                                        Layout.minimumWidth: 32
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 5
                                    property string streamId: modelData.id
                                    property int streamVol: modelData.volume

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 4; radius: 2
                                        color: "#313244"

                                        Rectangle {
                                            width: Math.min(parent.width, parent.width * (modelData.volume / 100))
                                            height: parent.height; radius: 2
                                            color: "#89b4fa"
                                            Behavior on width { NumberAnimation { duration: 80 } }
                                        }
                                    }

                                    MouseArea {
                                        property string sid: parent.streamId
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: volumePopup.setAppVolume(sid, Math.round(mouseX / width * 100))
                                        onPositionChanged: if (pressed) volumePopup.setAppVolume(sid, Math.max(0, Math.min(100, Math.round(mouseX / width * 100))))
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
