import QtQuick
import QtQuick.Layouts
import Quickshell

PopupWindow {
    id: dashboardPopup
    
    property var parentWindow 

    visible: false
    color: "transparent"
    width: 300
    height: 520

    property string currentCity: "Locating..."
    property var weatherData: ({
        "temp": "--",
        "condition": "Syncing...",
        "city": "Locating..."
    })

    property int calOffset: 0

    function calYear() {
        var d = new Date()
        d.setMonth(d.getMonth() + calOffset)
        return d.getFullYear()
    }
    function calMonth() {
        var d = new Date()
        d.setMonth(d.getMonth() + calOffset)
        return d.getMonth()
    }
    function calLabel() {
        var d = new Date()
        d.setMonth(d.getMonth() + calOffset)
        return Qt.formatDateTime(d, "MMMM yyyy").toUpperCase()
    }
    function daysInMonth() {
        return new Date(calYear(), calMonth() + 1, 0).getDate()
    }
    function firstDayOfMonth() {
        var day = new Date(calYear(), calMonth(), 1).getDay()
        return (day === 0) ? 6 : day - 1
    }
    function isToday(dayNum) {
        var now = new Date()
        return calOffset === 0 && dayNum === now.getDate()
    }
    function weeksInMonth() {
        return Math.ceil((firstDayOfMonth() + daysInMonth()) / 7)
    }
    function calHeight() {
        return 38 + 24 + 10 + weeksInMonth() * 30
    }

    anchor {
        window: parentWindow
        edges: Edges.Left | Edges.Top
        rect.x: parentWindow.width + 8
        rect.y: (parentWindow.height / 2) - (height / 2)
    }

    function updateWeather() {
        var geoXhr = new XMLHttpRequest()
        geoXhr.onreadystatechange = function() {
            if (geoXhr.readyState === XMLHttpRequest.DONE && geoXhr.status === 200) {
                var geoData = JSON.parse(geoXhr.responseText)
                if (geoData.status === "success") {
                    currentCity = geoData.city
                    fetchAndJsonize(geoData.city, geoData.lat + "," + geoData.lon)
                }
            }
        }
        geoXhr.open("GET", "http://ip-api.com/json/")
        geoXhr.send()
    }

    function fetchAndJsonize(cityName, coords) {
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200) {
                try {
                    var data = JSON.parse(xhr.responseText)
                    var current = data.current_condition[0]
                    weatherData = {
                        "temp": current.temp_C,
                        "condition": current.weatherDesc[0].value,
                        "city": cityName
                    }
                } catch(e) {
                    weatherData = { "temp": "--", "condition": "Error", "city": cityName }
                }
            }
        }
        xhr.open("GET", "https://wttr.in/" + coords + "?format=j1")
        xhr.send()
    }

    onVisibleChanged: {
        if (visible) {
            calOffset = 0
            updateWeather()
        }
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
                    text: "MISSION CONTROL"
                    color: "#88c0d0"
                    font { bold: true; pixelSize: 9; letterSpacing: 2.5; family: "JetBrainsMono Nerd Font" }
                    Layout.fillWidth: true
                }
                Text {
                    text: Qt.formatDateTime(new Date(), "ddd d")
                    color: "#434c5e"
                    font { pixelSize: 9; family: "JetBrainsMono Nerd Font"; letterSpacing: 1 }
                }
            }

            // Calendario
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: calHeight() + 24
                color: "#272c36"
                radius: 14
                border.color: "#3b4252"
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    RowLayout {
                        width: parent.width
                        Text {
                            text: "‹"
                            color: "#88c0d0"
                            font { pixelSize: 20; bold: true; family: "JetBrainsMono Nerd Font" }
                            Layout.alignment: Qt.AlignVCenter
                            opacity: navPrevArea.containsMouse ? 1.0 : 0.5
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            MouseArea {
                                id: navPrevArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calOffset -= 1
                            }
                        }
                        Text {
                            text: calLabel()
                            color: "#eceff4"
                            font { bold: true; pixelSize: 11; family: "JetBrainsMono Nerd Font"; letterSpacing: 1 }
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            text: "›"
                            color: "#88c0d0"
                            font { pixelSize: 20; bold: true; family: "JetBrainsMono Nerd Font" }
                            Layout.alignment: Qt.AlignVCenter
                            opacity: navNextArea.containsMouse ? 1.0 : 0.5
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            MouseArea {
                                id: navNextArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calOffset += 1
                            }
                        }
                    }

                    GridLayout {
                        columns: 7
                        columnSpacing: 4
                        rowSpacing: 4
                        width: parent.width

                        Repeater {
                            model: ["L", "M", "X", "J", "V", "S", "D"]
                            Text {
                                text: modelData
                                color: (index >= 5) ? "#5e81ac" : "#4c566a"
                                font { bold: true; pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                                Layout.alignment: Qt.AlignCenter
                                Layout.preferredWidth: 28
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        Repeater {
                            model: firstDayOfMonth()
                            Item { Layout.preferredWidth: 28; Layout.preferredHeight: 24 }
                        }

                        Repeater {
                            model: daysInMonth()
                            Rectangle {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 24
                                radius: 7
                                color: isToday(index + 1) ? "#5e81ac" : "#2e3440"
                                border.color: isToday(index + 1) ? "#88c0d0" : "#3b4252"
                                border.width: 1
                                Text {
                                    text: index + 1
                                    anchors.centerIn: parent
                                    color: isToday(index + 1) ? "#eceff4" : "#6d7a8a"
                                    font { pixelSize: 9; family: "JetBrainsMono Nerd Font" }
                                }
                            }
                        }
                    }
                }
            }

            // Clima
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#272c36"
                radius: 14
                border.color: "#3b4252"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 14

                    Text {
                        text: {
                            var cond = weatherData.condition.toLowerCase()
                            if (cond.includes("sun") || cond.includes("clear")) return "☀️"
                            if (cond.includes("rain") || cond.includes("drizzle")) return "🌧️"
                            if (cond.includes("snow")) return "❄️"
                            if (cond.includes("storm") || cond.includes("thunder")) return "⛈️"
                            if (cond.includes("fog") || cond.includes("mist")) return "🌫️"
                            if (cond.includes("blizzard")) return "🌨️"
                            return "☁️"
                        }
                        font.pixelSize: 38
                    }

                    ColumnLayout {
                        spacing: 2
                        RowLayout {
                            spacing: 1
                            Text {
                                text: weatherData.temp
                                color: "#eceff4"
                                font { bold: true; pixelSize: 34; family: "JetBrainsMono Nerd Font" }
                            }
                            Text {
                                text: "°C"
                                color: "#88c0d0"
                                font { bold: true; pixelSize: 14; family: "JetBrainsMono Nerd Font" }
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 6
                            }
                        }
                        Text {
                            text: weatherData.condition
                            color: "#6d7a8a"
                            font { pixelSize: 11; family: "JetBrainsMono Nerd Font" }
                            elide: Text.ElideRight
                            Layout.maximumWidth: 160
                        }
                        RowLayout {
                            spacing: 4
                            Text {
                                text: "\uf3c5"
                                font { family: "JetBrainsMono Nerd Font"; pixelSize: 9 }
                                color: "#88c0d0"
                                opacity: 0.7
                            }
                            Text {
                                text: weatherData.city.toUpperCase()
                                color: "#434c5e"
                                font { pixelSize: 8; bold: true; letterSpacing: 1.5; family: "JetBrainsMono Nerd Font" }
                            }
                        }
                    }
                }
            }
        }
    }
}

