import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

PanelWindow {
    id: picker

    anchors {
        top: true
        bottom: true
        right: true
    }

    implicitWidth: 320
    margins {
        top: 8
        bottom: 8
        right: 8
    }
    color: "transparent"

    property var wallpapers: []
    property string hoveredWallpaper: ""
    property bool loading: true

    Process {
        id: listProc
        command: ["bash", "-c", "find /home/artoras/Pictures/Wallpapers -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var arr = picker.wallpapers
                arr.push(line)
                picker.wallpapers = arr
            }
        }
        onRunningChanged: {
            if (!running) picker.loading = false
        }
    }

    function applyWallpaper(path) {
        Qt.createQmlObject(
            'import Quickshell.Io; Process { command: ["awww", "img", "--path", ' + JSON.stringify(path) + ']; running: true }',
            picker
        )
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Qt.quit()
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
            anchors.margins: 16
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "\udb81\udee2  WALLPAPERS"
                    color: "#cba6f7"
                    font { bold: true; pixelSize: 10; letterSpacing: 2.5; family: "JetBrainsMono Nerd Font" }
                    Layout.fillWidth: true
                }
                Rectangle {
                    width: 26; height: 26; radius: 8
                    color: closeArea.containsMouse ? "#313244" : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: "\uf00d"
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                        color: closeArea.containsMouse ? "#f38ba8" : "#585b70"
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.quit()
                    }
                }
            }

            // Preview
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 160
                color: "#181825"
                radius: 14
                clip: true

                Image {
                    anchors.fill: parent
                    source: picker.hoveredWallpaper !== "" ? Qt.resolvedUrl("file://" + picker.hoveredWallpaper) : ""
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    asynchronous: true
                    visible: picker.hoveredWallpaper !== ""
                }

                // Placeholder
                Text {
                    anchors.centerIn: parent
                    visible: picker.hoveredWallpaper === ""
                    text: "\udb81\udee2"
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 48 }
                    color: "#313244"
                }

                // Nombre archivo
                Rectangle {
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    height: 26
                    color: "#bb181825"
                    visible: picker.hoveredWallpaper !== ""
                    Text {
                        anchors.centerIn: parent
                        text: picker.hoveredWallpaper.split("/").pop()
                        color: "#cdd6f4"
                        font { pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                        elide: Text.ElideRight
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            Text {
                visible: picker.loading
                Layout.alignment: Qt.AlignHCenter
                text: "Cargando wallpapers..."
                color: "#585b70"
                font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
            }

            Text {
                visible: !picker.loading && picker.wallpapers.length === 0
                Layout.alignment: Qt.AlignHCenter
                text: "No se encontraron imágenes"
                color: "#585b70"
                font { pixelSize: 10; family: "JetBrainsMono Nerd Font" }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#181825"
                radius: 14
                clip: true
                visible: picker.wallpapers.length > 0

                Flickable {
                    id: flick
                    anchors.fill: parent
                    anchors.margins: 8
                    contentWidth: width
                    contentHeight: grid.height
                    clip: true
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds


                    Rectangle {
                        visible: flick.contentHeight > flick.height
                        x: flick.width - 4
                        y: flick.visibleArea.yPosition * flick.height
                        width: 3
                        height: flick.visibleArea.heightRatio * flick.height
                        radius: 2
                        color: "#45475a"
                    }

                    Grid {
                        id: grid
                        width: flick.width
                        columns: 2
                        spacing: 6

                        Repeater {
                            model: picker.wallpapers

                            Rectangle {
                                width: (grid.width - grid.spacing) / 2
                                height: width * 0.6
                                radius: 10
                                color: "#1e1e2e"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: Qt.resolvedUrl("file://" + modelData)
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                    asynchronous: true
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 10
                                    color: "#00cba6f7"
                                    opacity: thumbArea.containsMouse ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 150 } }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 10
                                        color: "#55000000"
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 34; height: 34; radius: 10
                                        color: "#cc1e1e2e"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "\uf00c"
                                            font { family: "JetBrainsMono Nerd Font"; pixelSize: 16 }
                                            color: "#cba6f7"
                                        }
                                    }
                                }

                                MouseArea {
                                    id: thumbArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: picker.hoveredWallpaper = modelData
                                    onExited: picker.hoveredWallpaper = ""
                                    onClicked: picker.applyWallpaper(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}666
