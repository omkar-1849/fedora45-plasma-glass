import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Layout.minimumWidth: 380
    Layout.minimumHeight: 190
    implicitWidth: 460
    implicitHeight: 220

    property string timeStr: Qt.formatTime(new Date(), "h:mm")
    property string ampmStr: Qt.formatTime(new Date(), "AP")
    property string dateStr: Qt.formatDate(new Date(), "dddd, MMM d")
    property string greetingStr: "Welcome Back"

    property int cpuPct: 0
    property string ramStr: "--"
    property int batPct: 100
    property bool batCharging: false
    property real prevBusy: -1
    property real prevIdle: -1

    readonly property string statsCmd: "awk 'FILENAME==\"/proc/stat\" && $1==\"cpu\"{print \"C\",$2+$3+$4+$6+$7+$8,$5; nextfile} FILENAME==\"/proc/meminfo\"{if($1==\"MemTotal:\")t=$2; if($1==\"MemAvailable:\"){printf \"M %.1f %.0f\\n\",(t-$2)/1048576,t/1048576; nextfile}} FILENAME==\"/sys/class/power_supply/BAT0/capacity\"{cap=$1} FILENAME==\"/sys/class/power_supply/BAT0/status\"{print cap,$1}' /proc/stat /proc/meminfo /sys/class/power_supply/BAT0/capacity /sys/class/power_supply/BAT0/status 2>/dev/null"

    function updateClock() {
        const now = new Date();
        timeStr = Qt.formatTime(now, "h:mm");
        ampmStr = Qt.formatTime(now, "AP");
        dateStr = Qt.formatDate(now, "dddd, MMM d");
        const hr = now.getHours();
        if (hr < 12) greetingStr = "Good Morning";
        else if (hr < 17) greetingStr = "Good Afternoon";
        else if (hr < 21) greetingStr = "Good Evening";
        else greetingStr = "Good Night";
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateClock()
    }

    Plasma5Support.DataSource {
        id: sysSource
        engine: "executable"
        connectedSources: [root.statsCmd]
        interval: 5000
        onNewData: function(source, data) {
            const out = (data["stdout"] || "").trim();
            if (!out) return;
            const lines = out.split("\n");
            for (let i = 0; i < lines.length; i++) {
                const parts = lines[i].trim().split(/\s+/);
                if (parts[0] === "C" && parts.length >= 3) {
                    const busy = parseFloat(parts[1]);
                    const idle = parseFloat(parts[2]);
                    if (root.prevBusy >= 0) {
                        const dBusy = busy - root.prevBusy;
                        const dIdle = idle - root.prevIdle;
                        const tot = dBusy + dIdle;
                        if (tot > 0) root.cpuPct = Math.round((dBusy / tot) * 100);
                    }
                    root.prevBusy = busy;
                    root.prevIdle = idle;
                } else if (parts[0] === "M" && parts.length >= 3) {
                    root.ramStr = parts[1] + "/" + parts[2] + "G";
                } else if (parts.length >= 2 && !isNaN(parseInt(parts[0]))) {
                    root.batPct = parseInt(parts[0]);
                    root.batCharging = (parts[1] === "Charging" || parts[1] === "Full");
                }
            }
        }
    }

    Plasma5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: function(source) { disconnectSource(source); }
    }

    fullRepresentation: Item {
        implicitWidth: 460
        implicitHeight: 220

        ColumnLayout {
            anchors {
                top: parent.top
                right: parent.right
                margins: 12
            }
            spacing: 10

            // Greeting capsule
            Rectangle {
                Layout.alignment: Qt.AlignRight
                implicitWidth: greetText.implicitWidth + 24
                implicitHeight: 26
                radius: 13
                color: "#990c1018"
                border.width: 1
                border.color: "#26ffffff"
                antialiasing: true

                Text {
                    id: greetText
                    anchors.centerIn: parent
                    text: root.greetingStr.toUpperCase()
                    color: "#d4e0f7"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }
            }

            // Hero Time + AM/PM
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8

                Text {
                    text: root.timeStr
                    color: "#f6f9ff"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 72
                    font.weight: Font.Bold
                    font.features: ({ "tnum": 1 })
                    style: Text.Raised
                    styleColor: "#66000000"
                    Layout.alignment: Qt.AlignBaseline
                }

                Text {
                    text: root.ampmStr
                    color: "#c8d6ef"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    style: Text.Raised
                    styleColor: "#55000000"
                    Layout.alignment: Qt.AlignBaseline
                }
            }

            // Date subtitle
            Text {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: -8
                text: root.dateStr
                color: "#dce6f8"
                font.family: "Adwaita Sans"
                font.pixelSize: 16
                font.weight: Font.Medium
                style: Text.Raised
                styleColor: "#55000000"
            }

            // 3 Frosted Glass Stat Pills
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: 4
                spacing: 10

                // CPU pill
                Rectangle {
                    implicitWidth: cpuRow.implicitWidth + 24
                    implicitHeight: 34
                    radius: 17
                    color: cpuMa.containsMouse ? "#d6151c29" : "#b80c1018"
                    border.width: 1
                    border.color: "#29ffffff"
                    antialiasing: true

                    RowLayout {
                        id: cpuRow
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle { width: 8; height: 8; radius: 4; color: "#60a5fa" }
                        Text {
                            text: "CPU " + root.cpuPct + "%"
                            color: "#eef3fc"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    MouseArea {
                        id: cpuMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: launcher.connectSource("plasma-systemmonitor &")
                    }
                }

                // RAM pill
                Rectangle {
                    implicitWidth: ramRow.implicitWidth + 24
                    implicitHeight: 34
                    radius: 17
                    color: ramMa.containsMouse ? "#d6151c29" : "#b80c1018"
                    border.width: 1
                    border.color: "#29ffffff"
                    antialiasing: true

                    RowLayout {
                        id: ramRow
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle { width: 8; height: 8; radius: 4; color: "#c084fc" }
                        Text {
                            text: "RAM " + root.ramStr
                            color: "#eef3fc"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    MouseArea {
                        id: ramMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: launcher.connectSource("plasma-systemmonitor &")
                    }
                }

                // Battery pill
                Rectangle {
                    implicitWidth: batRow.implicitWidth + 24
                    implicitHeight: 34
                    radius: 17
                    color: "#b80c1018"
                    border.width: 1
                    border.color: "#29ffffff"
                    antialiasing: true

                    RowLayout {
                        id: batRow
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle {
                            width: 8; height: 8; radius: 4
                            color: root.batCharging ? "#34d399" : (root.batPct <= 20 ? "#f87171" : "#4ade80")
                        }
                        Text {
                            text: (root.batCharging ? "⚡ " : "BAT ") + root.batPct + "%"
                            color: "#eef3fc"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }
        }
    }
}
