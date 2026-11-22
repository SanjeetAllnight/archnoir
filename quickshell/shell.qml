import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "components"
import "styles"

Scope {
    id: root

    // ARCHNOIR MONOLITH tokens. Niri supplies blur through a layer rule; the
    // surfaces remain legible if a compositor cannot blur their background.
    readonly property color ivory: "#E9E6DD"
    readonly property color fog: "#B4B5AE"
    readonly property color ash: "#7A817B"
    readonly property color sage: "#A9BC91"
    readonly property color teal: "#769E95"
    readonly property string mono: "Noto Sans Mono"
    readonly property string sans: "Noto Sans"
    readonly property string display: "Noto Serif"

    property string clockTime: ""
    property string clockDate: ""
    property bool colonVisible: true
    property int deckPhase: 0

    property real cpuUsage: 0
    property real memoryUsage: 0
    property string memoryText: "—"
    property real diskUsage: 0
    property int gpuUsage: -1
    property string gpuTemp: "OFFLINE"
    property int batteryLevel: -1
    property string batteryStatus: "UNAVAILABLE"
    property string downRate: "—"
    property string upRate: "—"
    property real previousCpuTotal: -1
    property real previousCpuIdle: -1
    property real previousRx: -1
    property real previousTx: -1
    property real previousNetworkAt: 0

    property bool osdVisible: false
    property real osdOpacity: 0
    property real osdSlide: -8
    property string osdType: "volume"
    property int osdLevel: 0
    property bool osdMuted: false

    property var player: null
    property int playbackPosition: 0
    property bool musicExpanded: false

    function clamp(value, low, high) {
        return Math.max(low, Math.min(high, value))
    }

    function formatClock() {
        const now = new Date()
        clockTime = Qt.formatTime(now, "HH:mm")
        clockDate = Qt.formatDate(now, "dddd, MMMM d").toUpperCase()
        colonVisible = !colonVisible
    }

    function findSpotifyPlayer() {
        const values = Mpris.players.values
        if (!values)
            return null
        for (let index = 0; index < values.length; index++) {
            const candidate = values[index]
            const identity = (candidate.identity || "").toLowerCase()
            const entry = (candidate.desktopEntry || "").toLowerCase()
            const address = (candidate.dbusName || "").toLowerCase()
            if (identity.indexOf("spotify") !== -1 || entry.indexOf("spotify") !== -1 || address.indexOf("spotify") !== -1)
                return candidate
        }
        return null
    }

    function refreshPlayer() { player = findSpotifyPlayer() }

    function timeText(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            return "0:00"
        const whole = Math.floor(seconds)
        return Math.floor(whole / 60) + ":" + String(whole % 60).padStart(2, "0")
    }

    function rateText(bytesPerSecond) {
        if (!isFinite(bytesPerSecond) || bytesPerSecond <= 0)
            return "0 KB/s"
        if (bytesPerSecond >= 1024 * 1024)
            return (bytesPerSecond / (1024 * 1024)).toFixed(1) + " MB/s"
        return Math.max(1, Math.round(bytesPerSecond / 1024)) + " KB/s"
    }

    function consumeTelemetry(line) {
        const fields = line.trim().split("|")
        if (fields.length < 10)
            return

        const total = Number(fields[0])
        const idle = Number(fields[1])
        if (previousCpuTotal >= 0 && total > previousCpuTotal) {
            const totalDelta = total - previousCpuTotal
            cpuUsage = clamp(1 - (idle - previousCpuIdle) / totalDelta, 0, 1)
        }
        previousCpuTotal = total
        previousCpuIdle = idle

        const usedMem = Number(fields[2])
        const totalMem = Number(fields[3])
        memoryUsage = totalMem > 0 ? clamp(usedMem / totalMem, 0, 1) : 0
        memoryText = totalMem > 0
            ? (usedMem / (1024 * 1024)).toFixed(1) + " / " + (totalMem / (1024 * 1024)).toFixed(1) + " GB"
            : "—"
        diskUsage = clamp(Number(fields[4]) / 100, 0, 1)

        const gpu = fields[5].split(",")
        gpuUsage = gpu.length === 2 && !isNaN(Number(gpu[0])) ? Number(gpu[0]) : -1
        gpuTemp = gpuUsage >= 0 ? gpu[1] + "°C" : "OFFLINE"

        const rx = Number(fields[6])
        const tx = Number(fields[7])
        const now = Date.now()
        if (previousNetworkAt > 0 && now > previousNetworkAt) {
            const seconds = (now - previousNetworkAt) / 1000
            downRate = rateText((rx - previousRx) / seconds)
            upRate = rateText((tx - previousTx) / seconds)
        }
        previousRx = rx
        previousTx = tx
        previousNetworkAt = now
        batteryLevel = Number(fields[8])
        batteryStatus = fields[9].toUpperCase()
    }

    function refreshTelemetry() {
        if (!telemetryProcess.running)
            telemetryProcess.running = true
    }

    function showOsd(kind, value, muted) {
        osdType = kind
        osdLevel = clamp(value, 0, 100)
        osdMuted = muted
        osdVisible = true
        osdOpacity = 1
        osdSlide = 0
        osdHideTimer.restart()
    }

    Component.onCompleted: {
        formatClock()
        refreshTelemetry()
        deckPhase = 1
        deckClockTimer.start()
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.formatClock() }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: root.refreshTelemetry() }
    Timer { interval: 1500; running: true; repeat: true; onTriggered: root.refreshPlayer() }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: { if (root.player && root.player.isPlaying) root.playbackPosition = root.player.position }
    }
    Timer { id: deckClockTimer; interval: 50; onTriggered: { root.deckPhase = 2; deckSystemTimer.start() } }
    Timer { id: deckSystemTimer; interval: 50; onTriggered: root.deckPhase = 3 }
    Timer {
        id: osdHideTimer; interval: 1600
        onTriggered: { root.osdOpacity = 0; root.osdSlide = -8; osdFinishTimer.start() }
    }
    Timer { id: osdFinishTimer; interval: 180; onTriggered: root.osdVisible = false }

    Process {
        id: telemetryProcess
        running: false
        command: [
            "bash", "-lc",
            "read _ u n s i io irq sirq st _ < /proc/stat; "
            + "total=$((u+n+s+i+io+irq+sirq+st)); idle=$((i+io)); "
            + "mem_total=$(awk '/MemTotal:/ {print $2}' /proc/meminfo); "
            + "mem_available=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo); "
            + "mem_used=$((mem_total-mem_available)); "
            + "disk=$(df -P / | awk 'NR==2 {gsub(/%/, \"\", $5); print $5}'); "
            + "gpu=$(/usr/bin/nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n 1 | tr -d ' '); "
            + "case $gpu in [0-9]*,[0-9]*) ;; *) gpu= ;; esac; "
            + "read rx tx < <(awk 'NR>2 {gsub(/:/, \"\", $1); if ($1 != \"lo\") {rx += $2; tx += $10}} END {print rx+0, tx+0}' /proc/net/dev); "
            + "bat=$(cat /sys/class/power_supply/BAT1/capacity 2>/dev/null || printf -- -1); "
            + "state=$(cat /sys/class/power_supply/BAT1/status 2>/dev/null || printf unavailable); "
            + "printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$total\" \"$idle\" \"$mem_used\" \"$mem_total\" \"$disk\" \"$gpu\" \"$rx\" \"$tx\" \"$bat\" \"$state\""
        ]
        stdout: SplitParser { onRead: data => root.consumeTelemetry(data) }
    }

    IpcHandler {
        target: "archnoir-osd"
        function showVolume(value: int, muted: bool): void { root.showOsd("volume", value, muted) }
        function showBrightness(value: int): void { root.showOsd("brightness", value, false) }
        function toggleMusicExpand(): void { root.musicExpanded = !root.musicExpanded }
    }

    // Persistent cards live below application windows and opt out of Niri's
    // exclusive zone, so they cannot create tiled-workspace gaps or take focus.
    PanelWindow {
        color: "transparent"; implicitWidth: 400; implicitHeight: 216
        anchors { top: true; left: true }
        margins { top: 64; left: 56 }
        exclusiveZone: 0; exclusionMode: ExclusionMode.Ignore; aboveWindows: false; focusable: false
        WlrLayershell.namespace: "archnoir-hud-clock"

        GlassPanel {
            anchors.fill: parent; opacity: root.deckPhase >= 1 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Column {
                anchors.fill: parent; anchors.margins: 22; spacing: 8
                Row {
                    height: 18; spacing: 11
                    Rectangle { width: 7; height: 7; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: root.sage }
                    Text { text: "ARCHNOIR"; color: root.ivory; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.5 }
                    Text { text: "//"; color: root.ash; font.family: root.mono; font.pixelSize: 11 }
                    Text { text: "MONOLITH"; color: root.fog; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.5 }
                }
                Rectangle { width: parent.width; height: 1; color: "#35403B" }
                Row {
                    spacing: 2
                    Text { text: root.clockTime.slice(0, 2); color: root.ivory; font.family: root.display; font.pixelSize: 68; font.weight: Font.Light }
                    Text { text: root.colonVisible ? ":" : "·"; color: root.sage; font.family: root.display; font.pixelSize: 62; font.weight: Font.Light }
                    Text { text: root.clockTime.slice(3); color: root.ivory; font.family: root.display; font.pixelSize: 68; font.weight: Font.Light }
                }
                Text { text: root.clockDate; color: root.fog; font.family: root.mono; font.pixelSize: 12; font.letterSpacing: 1.5 }
                Rectangle { width: parent.width; height: 1; color: "#35403B" }
                Row {
                    spacing: 10
                    Text { text: "LOCAL TIME"; color: root.ash; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1.1 }
                    Rectangle { width: 1; height: 13; color: "#46514B" }
                    Text { text: "IST  ·  UTC +5:30"; color: root.sage; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1.1 }
                }
            }
        }
    }

    PanelWindow {
        color: "transparent"; implicitWidth: 400; implicitHeight: 238
        anchors { top: true; left: true }
        margins { top: 292; left: 56 }
        exclusiveZone: 0; exclusionMode: ExclusionMode.Ignore; aboveWindows: false; focusable: false
        WlrLayershell.namespace: "archnoir-hud-telemetry"

        GlassPanel {
            anchors.fill: parent; opacity: root.deckPhase >= 2 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Column {
                anchors.fill: parent; anchors.margins: 20; spacing: 10
                Row {
                    spacing: 9
                    Text { text: "SYSTEM"; color: root.ivory; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.6 }
                    Text { text: "//"; color: root.ash; font.family: root.mono; font.pixelSize: 11 }
                    Text { text: "HARDWARE"; color: root.fog; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.6 }
                }
                Rectangle { width: parent.width; height: 1; color: "#35403B" }
                Row {
                    width: parent.width; spacing: 18
                    Column {
                        width: (parent.width - 18) / 2; spacing: 6
                        Row {
                            spacing: 8
                            Text { text: "CPU"; color: root.fog; font.family: root.mono; font.pixelSize: 11 }
                            Text { text: Math.round(root.cpuUsage * 100) + "%"; color: root.sage; font.family: root.mono; font.pixelSize: 11 }
                        }
                        MetricBar { width: parent.width; value: root.cpuUsage }
                    }
                    Column {
                        width: (parent.width - 18) / 2; spacing: 6
                        Row {
                            spacing: 8
                            Text { text: "MEMORY"; color: root.fog; font.family: root.mono; font.pixelSize: 11 }
                            Text { text: Math.round(root.memoryUsage * 100) + "%"; color: root.sage; font.family: root.mono; font.pixelSize: 11 }
                        }
                        MetricBar { width: parent.width; value: root.memoryUsage }
                    }
                }
                Row {
                    width: parent.width
                    Text { text: "NVIDIA RTX 2050"; color: root.fog; font.family: root.mono; font.pixelSize: 11 }
                    Item { width: parent.width - parent.children[0].width - gpuText.width; height: 1 }
                    Text { id: gpuText; text: root.gpuUsage >= 0 ? root.gpuUsage + "%  ·  " + root.gpuTemp : root.gpuTemp; color: root.gpuUsage >= 0 ? root.sage : root.ash; font.family: root.mono; font.pixelSize: 11 }
                }
                MetricBar { width: parent.width; value: root.gpuUsage >= 0 ? root.gpuUsage / 100 : 0; activeColor: root.teal }
                Row {
                    spacing: 8
                    Text { text: "INTEL UHD"; color: root.ash; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1 }
                    Text { text: "INTEGRATED"; color: "#5C6861"; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1 }
                }
                Rectangle { width: parent.width; height: 1; color: "#35403B" }
                Row {
                    width: parent.width; spacing: 9
                    Text { text: "SSD " + Math.round(root.diskUsage * 100) + "%"; color: root.fog; font.family: root.mono; font.pixelSize: 10 }
                    Rectangle { width: 1; height: 13; color: "#46514B" }
                    Text { text: "↓ " + root.downRate; color: root.teal; font.family: root.mono; font.pixelSize: 10 }
                    Text { text: "↑ " + root.upRate; color: root.sage; font.family: root.mono; font.pixelSize: 10 }
                    Text { text: root.batteryLevel >= 0 ? root.batteryLevel + "% " + root.batteryStatus : "BATTERY"; color: root.batteryStatus.indexOf("CHARG") !== -1 ? root.sage : root.fog; font.family: root.mono; font.pixelSize: 10 }
                }
            }
        }
    }

    PanelWindow {
        id: musicWindow
        color: "transparent"
        property real musicWidth: root.musicExpanded ? 780 : 400
        property real musicHeight: root.musicExpanded ? 480 : 222

        Behavior on musicWidth { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on musicHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        implicitWidth: Math.round(musicWidth)
        implicitHeight: Math.round(musicHeight)
        anchors { top: true; left: true }
        margins { top: 546; left: 56 }
        exclusiveZone: 0; exclusionMode: ExclusionMode.Ignore; aboveWindows: false; focusable: false
        WlrLayershell.namespace: "archnoir-hud-music"

        SpotifyWidget {
            anchors.fill: parent
            opacity: root.deckPhase >= 3 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            player: root.player
            expanded: root.musicExpanded
            onToggleExpanded: root.musicExpanded = !root.musicExpanded

            ivory: root.ivory
            fog: root.fog
            ash: root.ash
            sage: root.sage
            teal: root.teal
            mono: root.mono
            sans: root.sans
            display: root.display
        }
    }

    PanelWindow {
        visible: root.osdVisible; color: "transparent"; implicitWidth: 340; implicitHeight: 64
        anchors { top: true; right: true }
        margins { top: 42; right: 48 }
        exclusiveZone: 0; exclusionMode: ExclusionMode.Ignore; aboveWindows: true; focusable: false
        WlrLayershell.namespace: "archnoir-osd"

        GlassPanel {
            anchors.fill: parent; y: root.osdSlide; opacity: root.osdOpacity
            panelColor: "#E0121715"; panelBorder: "#66C9C4B7"
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Row {
                anchors.fill: parent; anchors.margins: 15; spacing: 13
                Text { width: 20; text: root.osdType === "brightness" ? "☼" : (root.osdMuted ? "×" : "◖"); color: root.sage; font.family: root.sans; font.pixelSize: 20; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                Text { text: root.osdType === "brightness" ? "BRIGHTNESS" : (root.osdMuted ? "MUTED" : "VOLUME"); color: root.fog; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.3; anchors.verticalCenter: parent.verticalCenter }
                MetricBar { width: 124; height: 6; value: root.osdMuted ? 0 : root.osdLevel / 100; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.osdLevel + "%"; color: root.ivory; font.family: root.mono; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
