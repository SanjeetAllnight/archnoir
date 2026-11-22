import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root

    property var player: null
    property bool expanded: false
    signal toggleExpanded()

    // ARCHNOIR Theme Tokens
    property color ivory: "#E9E6DD"
    property color fog: "#B4B5AE"
    property color ash: "#7A817B"
    property color sage: "#A9BC91"
    property color teal: "#769E95"
    property color glassBg: "#D9111514"
    property color glassBorder: "#4DC9C4B7"

    property string mono: "Noto Sans Mono"
    property string sans: "Noto Sans"
    property string display: "Noto Serif"

    // Dynamic Ambient Glow & Lyric State
    property color vibrantColor: "#A9BC91"
    property var lyrics: []
    property bool lyricsSynced: false
    property string lyricsStatus: "idle" // "ok", "instrumental", "plain_only", "not_found", "offline", "loading", "idle"
    property real playbackPosition: 0
    property real trackDuration: player && player.length > 0 ? player.length : 0

    // CAVA Spectrum State
    property var spectrumValues: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property real bassEnergy: 0

    // Track identification to trigger lyric & color fetching
    property string lastFetchedKey: ""
    readonly property string currentTrackKey: {
        if (!player || !player.trackTitle)
            return ""
        return (player.trackArtist || "") + " - " + (player.trackTitle || "")
    }

    function timeText(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            return "0:00"
        const whole = Math.floor(seconds)
        return Math.floor(whole / 60) + ":" + String(whole % 60).padStart(2, "0")
    }

    function seekTo(targetSeconds) {
        if (!player) return
        playbackPosition = targetSeconds
        seekProc.command = ["archnoir-media", "seek", "" + targetSeconds]
        seekProc.running = true
    }

    function triggerLyricsFetch() {
        if (!player || !player.trackTitle) {
            lyricsStatus = "idle"
            lyrics = []
            vibrantColor = sage
            return
        }

        const key = currentTrackKey
        lastFetchedKey = key
        lyricsStatus = "loading"

        lyricsProc.command = [
            "archnoir-lyrics",
            player.trackTitle || "",
            player.trackArtist || "",
            player.trackAlbum || "",
            "" + Math.round(root.trackDuration),
            player.trackArtUrl || ""
        ]
        lyricsProc.running = true
    }

    function handleLyricsResult(jsonStr) {
        try {
            const data = JSON.parse(jsonStr)
            lyricsStatus = data.status || "not_found"
            lyricsSynced = !!data.synced
            lyrics = data.lines || []
            if (data.vibrantColor && data.vibrantColor.startsWith("#")) {
                vibrantColor = data.vibrantColor
            } else {
                vibrantColor = sage
            }
        } catch (e) {
            lyricsStatus = "offline"
            lyrics = []
            vibrantColor = sage
        }
    }

    function consumeCavaLine(line) {
        if (!line) return
        const parts = line.split(";")
        const newValues = []
        let bassSum = 0
        for (let i = 0; i < 28; i++) {
            const val = parts[i] ? Number(parts[i]) : 0
            const clamped = isNaN(val) ? 0 : Math.max(0, Math.min(100, val))
            newValues.push(clamped)
            if (i < 5) bassSum += clamped
        }
        spectrumValues = newValues
        bassEnergy = (bassSum / 5) / 100 // 0.0 to 1.0
    }

    onCurrentTrackKeyChanged: {
        if (currentTrackKey !== lastFetchedKey) {
            triggerLyricsFetch()
        }
    }

    // High resolution playback timer
    Timer {
        interval: 100
        running: root.player && root.player.isPlaying
        repeat: true
        onTriggered: {
            if (root.player) {
                root.playbackPosition = root.player.position
            }
        }
    }

    // Background process for CAVA audio visualizer
    Process {
        id: cavaProc
        running: root.player && root.player.isPlaying
        command: ["cava", "-p", Quickshell.env("HOME") + "/.config/quickshell/cava.conf"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => root.consumeCavaLine(data)
        }
    }

    // Background process for LRCLIB lyrics & dynamic color extraction
    Process {
        id: lyricsProc
        running: false
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => root.handleLyricsResult(data)
        }
    }

    // One-shot process for seeking
    Process { id: seekProc; running: false }
    // One-shot process for shuffle/loop/volume
    Process { id: mediaActionProc; running: false }

    GlassPanel {
        id: mainPanel
        anchors.fill: parent
        panelColor: root.glassBg
        panelBorder: root.glassBorder

        // =====================================================================
        // COMPACT MONOLITH MODE
        // =====================================================================
        Item {
            id: compactContainer
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.expanded ? 0 : 1

            Behavior on opacity { NumberAnimation { duration: 200 } }

            Column {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 10

                // Header Row with Mini Cava Spectrum & Expand button
                Row {
                    width: parent.width
                    height: 18
                    spacing: 9

                    Text {
                        text: "MUSIC"
                        color: root.ivory
                        font.family: root.mono
                        font.pixelSize: 11
                        font.letterSpacing: 1.6
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "//"
                        color: root.ash
                        font.family: root.mono
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: root.player ? "SPOTIFY" : "SPOTIFY OFFLINE"
                        color: root.player ? root.sage : root.ash
                        font.family: root.mono
                        font.pixelSize: 11
                        font.letterSpacing: 1.4
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item {
                        Layout.fillWidth: true
                        width: parent.width - 240
                        height: 1
                    }

                    // Subtle mini visualizer in header
                    CavaSpectrum {
                        miniMode: true
                        values: root.spectrumValues
                        activeColor: root.sage
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!(root.player && root.player.isPlaying)
                    }

                    // Expand Glyph Button
                    Item {
                        width: 22
                        height: 18
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            radius: 4
                            color: expandHoverArea.containsMouse ? "#26312D" : "transparent"
                            border.width: 1
                            border.color: expandHoverArea.containsMouse ? root.sage : "#31403A"

                            Text {
                                anchors.centerIn: parent
                                text: "⤢"
                                color: expandHoverArea.containsMouse ? root.ivory : root.ash
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: expandHoverArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleExpanded()
                            }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#35403B" }

                // Artwork & Title Row
                Row {
                    spacing: 15
                    width: parent.width

                    // Artwork (Clickable to expand)
                    Rectangle {
                        width: 68
                        height: 68
                        radius: 10
                        color: "#17211F"
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: root.player ? (root.player.trackArtUrl || "") : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !(root.player && root.player.trackArtUrl)
                            text: "SP"
                            color: root.teal
                            font.family: root.mono
                            font.pixelSize: 17
                            font.letterSpacing: 2
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleExpanded()
                        }
                    }

                    // Metadata
                    Column {
                        width: parent.width - 83
                        spacing: 6

                        Text {
                            width: parent.width
                            text: root.player && root.player.trackTitle ? root.player.trackTitle : "No active Spotify session"
                            color: root.ivory
                            font.family: root.display
                            font.pixelSize: 20
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: root.player && root.player.trackArtist ? root.player.trackArtist : "Launch Spotify to connect"
                            color: root.fog
                            font.family: root.sans
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: root.player && root.player.trackAlbum ? root.player.trackAlbum : "MPRIS READY"
                            color: root.ash
                            font.family: root.mono
                            font.pixelSize: 10
                            font.letterSpacing: 0.8
                            elide: Text.ElideRight
                        }
                    }
                }

                // Progress Bar
                MetricBar {
                    width: parent.width
                    value: root.trackDuration > 0 ? root.playbackPosition / root.trackDuration : 0
                    activeColor: root.sage
                }

                // Time Labels
                Row {
                    width: parent.width
                    Text {
                        text: root.timeText(root.playbackPosition)
                        color: root.fog
                        font.family: root.mono
                        font.pixelSize: 10
                    }
                    Item {
                        width: parent.width - 60
                        height: 1
                    }
                    Text {
                        text: root.player ? root.timeText(root.trackDuration) : "0:00"
                        color: root.ash
                        font.family: root.mono
                        font.pixelSize: 10
                    }
                }

                // Playback Transport Buttons
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 18

                    HudButton {
                        glyph: "◀"
                        controlEnabled: root.player && root.player.canGoPrevious
                        onTriggered: root.player.previous()
                    }
                    HudButton {
                        glyph: root.player && root.player.isPlaying ? "Ⅱ" : "▶"
                        accent: true
                        controlEnabled: root.player && root.player.canTogglePlaying
                        onTriggered: root.player.togglePlaying()
                    }
                    HudButton {
                        glyph: "▶"
                        controlEnabled: root.player && root.player.canGoNext
                        onTriggered: root.player.next()
                    }
                }
            }
        }

        // =====================================================================
        // EXPANDED CINEMATIC MODE
        // =====================================================================
        Item {
            id: expandedContainer
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.expanded ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 240 } }

            Column {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 12

                // Header with status & collapse button
                Row {
                    width: parent.width
                    height: 20
                    spacing: 10

                    Rectangle {
                        width: 7; height: 7; radius: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.vibrantColor
                    }
                    Text {
                        text: "MUSIC"
                        color: root.ivory
                        font.family: root.mono
                        font.pixelSize: 11
                        font.letterSpacing: 1.6
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "//"
                        color: root.ash
                        font.family: root.mono
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "CINEMATIC LRCLIB"
                        color: root.vibrantColor
                        font.family: root.mono
                        font.pixelSize: 11
                        font.letterSpacing: 1.4
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: root.lyricsSynced ? "·  SYNCED" : (root.lyricsStatus === "instrumental" ? "·  INSTRUMENTAL" : "")
                        color: root.teal
                        font.family: root.mono
                        font.pixelSize: 10
                        font.letterSpacing: 1.1
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item {
                        width: parent.width - 390
                        height: 1
                    }

                    // Collapse Button
                    Rectangle {
                        width: 26
                        height: 22
                        radius: 5
                        anchors.verticalCenter: parent.verticalCenter
                        color: collapseHoverArea.containsMouse ? "#26312D" : "transparent"
                        border.width: 1
                        border.color: collapseHoverArea.containsMouse ? root.vibrantColor : "#31403A"

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: collapseHoverArea.containsMouse ? root.ivory : root.ash
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: collapseHoverArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleExpanded()
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#35403B" }

                // Main Content Body: Left Column (Artwork + Controls) & Right Column (Lyrics)
                Row {
                    width: parent.width
                    height: parent.height - 84
                    spacing: 24

                    // LEFT COLUMN (310px)
                    Column {
                        width: 300
                        height: parent.height
                        spacing: 12

                        // Album Artwork with Dynamic Ambient Glow
                        Item {
                            width: 160
                            height: 160
                            anchors.horizontalCenter: parent.horizontalCenter

                            // Ambient Colour Glow Halo
                            Rectangle {
                                id: glowRect
                                anchors.centerIn: parent
                                width: 172
                                height: 172
                                radius: 24
                                color: root.vibrantColor
                                opacity: 0.35 + (root.bassEnergy * 0.25)
                                visible: false

                                scale: 1.0 + (root.bassEnergy * 0.06)
                                Behavior on scale { NumberAnimation { duration: 80 } }
                                Behavior on opacity { NumberAnimation { duration: 80 } }
                            }

                            MultiEffect {
                                anchors.fill: glowRect
                                source: glowRect
                                blurEnabled: true
                                blur: 0.95
                                blurMax: 36
                            }

                            // Sharp Cover Image
                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                color: "#17211F"
                                clip: true
                                border.width: 1
                                border.color: root.glassBorder

                                Image {
                                    anchors.fill: parent
                                    source: root.player ? (root.player.trackArtUrl || "") : ""
                                    fillMode: Image.PreserveAspectCrop
                                    visible: status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !(root.player && root.player.trackArtUrl)
                                    text: "SPOTIFY"
                                    color: root.teal
                                    font.family: root.mono
                                    font.pixelSize: 16
                                    font.letterSpacing: 2
                                }
                            }
                        }

                        // Track Metadata
                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: root.player && root.player.trackTitle ? root.player.trackTitle : "No active Spotify session"
                                color: root.ivory
                                font.family: root.display
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                            }
                            Text {
                                width: parent.width
                                text: root.player && root.player.trackArtist ? root.player.trackArtist : "Launch Spotify"
                                color: root.fog
                                font.family: root.sans
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                            }
                            Text {
                                width: parent.width
                                text: root.player && root.player.trackAlbum ? root.player.trackAlbum : "MPRIS ACTIVE"
                                color: root.ash
                                font.family: root.mono
                                font.pixelSize: 10
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        // Interactive Seeker Progress Bar
                        Item {
                            width: parent.width
                            height: 16

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 5
                                radius: 2.5
                                color: "#2A3632"

                                Rectangle {
                                    id: expandedProgressFill
                                    height: parent.height
                                    width: parent.width * Math.max(0, Math.min(1, root.trackDuration > 0 ? root.playbackPosition / root.trackDuration : 0))
                                    radius: 2.5
                                    color: root.vibrantColor

                                    Behavior on width {
                                        enabled: !seekAreaExpanded.drag.active
                                        NumberAnimation { duration: 100 }
                                    }
                                }

                                // Thumb pill on hover
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 10, expandedProgressFill.width - 5))
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: root.ivory
                                    visible: seekAreaExpanded.containsMouse
                                }
                            }

                            MouseArea {
                                id: seekAreaExpanded
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (root.player && root.trackDuration > 0) {
                                        const ratio = Math.max(0, Math.min(1, mouse.x / width))
                                        root.seekTo(ratio * root.trackDuration)
                                    }
                                }
                            }
                        }

                        // Time Labels
                        Row {
                            width: parent.width
                            Text {
                                text: root.timeText(root.playbackPosition)
                                color: root.fog
                                font.family: root.mono
                                font.pixelSize: 10
                            }
                            Item {
                                width: parent.width - 60
                                height: 1
                            }
                            Text {
                                text: root.player ? root.timeText(root.trackDuration) : "0:00"
                                color: root.ash
                                font.family: root.mono
                                font.pixelSize: 10
                            }
                        }

                        // Full Playback Controls Row
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 16

                            // Shuffle Button
                            HudButton {
                                glyph: "⤨"
                                accent: !!(root.player && root.player.shuffle)
                                controlEnabled: !!root.player
                                onTriggered: {
                                    const nextVal = !(root.player && root.player.shuffle)
                                    mediaActionProc.command = ["archnoir-media", "shuffle", nextVal ? "true" : "false"]
                                    mediaActionProc.running = true
                                }
                            }

                            HudButton {
                                glyph: "◀"
                                controlEnabled: root.player && root.player.canGoPrevious
                                onTriggered: root.player.previous()
                            }

                            HudButton {
                                glyph: root.player && root.player.isPlaying ? "Ⅱ" : "▶"
                                accent: true
                                controlEnabled: root.player && root.player.canTogglePlaying
                                onTriggered: root.player.togglePlaying()
                            }

                            HudButton {
                                glyph: "▶"
                                controlEnabled: root.player && root.player.canGoNext
                                onTriggered: root.player.next()
                            }

                            // Repeat / Loop Button
                            HudButton {
                                glyph: "⟳"
                                accent: !!(root.player && root.player.loopState !== 0)
                                controlEnabled: !!root.player
                                onTriggered: {
                                    const isLoop = root.player && root.player.loopState !== 0
                                    mediaActionProc.command = ["archnoir-media", "loop", isLoop ? "None" : "Playlist"]
                                    mediaActionProc.running = true
                                }
                            }
                        }
                    }

                    // Vertical Divider
                    Rectangle {
                        width: 1
                        height: parent.height
                        color: "#2C3834"
                    }

                    // RIGHT COLUMN: Synchronized Lyrics Pane (400px)
                    Item {
                        width: parent.width - 325
                        height: parent.height

                        LyricsView {
                            anchors.fill: parent
                            lyrics: root.lyrics
                            currentTime: root.playbackPosition
                            synced: root.lyricsSynced
                            status: root.lyricsStatus
                            vibrantColor: root.vibrantColor
                            textColor: root.ivory
                            subTextColor: root.fog
                            dimTextColor: root.ash
                            fontMono: root.mono
                            fontSans: root.sans
                            fontDisplay: root.display
                            onSeekRequested: targetTime => root.seekTo(targetTime)
                        }
                    }
                }

                // BOTTOM SPECTRUM: PipeWire CAVA Spectrum Visualizer
                Item {
                    width: parent.width
                    height: 28

                    CavaSpectrum {
                        anchors.fill: parent
                        miniMode: false
                        values: root.spectrumValues
                        activeColor: root.vibrantColor
                        accentColor: root.teal
                    }
                }
            }
        }
    }
}
