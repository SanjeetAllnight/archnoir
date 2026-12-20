import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root

    property var player: null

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
    property bool themed: false
    property color coverAccent: "#A9BC91"
    readonly property color vibrantColor: themed ? sage : coverAccent
    property var lyrics: []
    property bool lyricsSynced: false
    property string lyricsStatus: "idle" // "ok", "instrumental", "plain_only", "not_found", "offline", "loading", "idle"
    property real playbackPosition: 0
    property real trackDuration: player && player.length > 0 ? player.length : 0

    // CAVA Spectrum State
    property var spectrumValues: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property real bassEnergy: 0

    // Track identification to trigger lyric & color fetching
    property var pendingLyrics: null
    readonly property string currentTrackKey: {
        if (!player || !player.trackTitle)
            return ""
        return JSON.stringify([player.dbusName, player.metadata?.["mpris:trackid"], player.trackArtist, player.trackTitle, player.trackAlbum])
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
        seekProc.command = [Quickshell.env("HOME") + "/.local/bin/archnoir-media", "seek", "" + targetSeconds]
        seekProc.running = true
    }

    function triggerLyricsFetch() {
        if (!currentTrackKey || pendingLyrics) return
        pendingLyrics = lyricsRequest.createObject(root, {
            trackKey: currentTrackKey,
            command: [Quickshell.env("HOME") + "/.local/bin/archnoir-lyrics",
                      player.trackTitle, player.trackArtist || "", player.trackAlbum || "",
                      String(Math.round(trackDuration)), player.trackArtUrl || ""]
        })
        pendingLyrics.running = true
    }

    function handleLyricsResult(jsonStr) {
        try {
            const data = JSON.parse(jsonStr)
            lyricsStatus = data.status || "not_found"
            lyricsSynced = !!data.synced
            lyrics = data.lines || []
            if (data.vibrantColor && data.vibrantColor.startsWith("#")) {
                coverAccent = data.vibrantColor
            } else {
                coverAccent = "#A9BC91"
            }
        } catch (e) {
            lyricsStatus = "offline"
            lyrics = []
            coverAccent = "#A9BC91"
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
        if (pendingLyrics) {
            const obsolete = pendingLyrics
            pendingLyrics = null
            obsolete.running = false
            obsolete.destroy()
        }
        lyrics = []
        lyricsSynced = false
        coverAccent = "#A9BC91"
        playbackPosition = player ? player.position : 0
        lyricsStatus = currentTrackKey ? "loading" : "idle"
        Qt.callLater(triggerLyricsFetch)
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
    Component {
        id: lyricsRequest
        Process {
            id: request
            required property string trackKey
            stdout: StdioCollector { id: response }
            onExited: (code, status) => {
                if (request !== root.pendingLyrics || trackKey !== root.currentTrackKey) return
                root.handleLyricsResult(code === 0 ? response.text : "")
                root.pendingLyrics = null
                destroy()
            }
        }
    }

    // One-shot process for seeking
    Process { id: seekProc; running: false }
    // One-shot process for shuffle/loop/volume
    Process { id: mediaActionProc; running: false }

    GlassPanel {
        id: mainPanel
        frosted: true
        anchors.fill: parent
        panelColor: root.glassBg
        panelBorder: root.glassBorder

        Column {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 12

            // Playback and lyrics status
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
            }

            Rectangle { width: parent.width; height: 1; color: "#35403B" }

            // Main Content Body: Left Column (Artwork + Controls) & Right Column (Lyrics)
            Row {
                width: parent.width
                height: parent.height - 84
                spacing: 24

                Column {
                    id: controls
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
                                id: progressFill
                                height: parent.height
                                width: parent.width * Math.max(0, Math.min(1, seekArea.pressed
                                    ? seekArea.mouseX / seekArea.width
                                    : root.trackDuration > 0 ? root.playbackPosition / root.trackDuration : 0))
                                radius: 2.5
                                color: root.vibrantColor

                                Behavior on width {
                                    enabled: !seekArea.pressed
                                    NumberAnimation { duration: 100 }
                                }
                            }

                            // Thumb pill on hover
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - 10, progressFill.width - 5))
                                width: 10
                                height: 10
                                radius: 5
                                color: root.ivory
                                visible: seekArea.containsMouse
                            }
                        }

                        MouseArea {
                            id: seekArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onReleased: mouse => {
                                if (root.player && root.trackDuration > 0) {
                                    const ratio = Math.max(0, Math.min(1, mouse.x / width))
                                    root.seekTo(ratio * root.trackDuration)
                                }
                            }
                        }
                    }

                    // Time Labels
                    RowLayout {
                        width: parent.width
                        Text {
                            text: root.timeText(root.playbackPosition)
                            color: root.fog
                            font.family: root.mono
                            font.pixelSize: 10
                        }
                        Item { Layout.fillWidth: true }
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
                            accentColor: root.sage
                            glyphColor: root.themed ? root.sage : root.ivory
                            glyph: "⤨"
                            accent: !!(root.player && root.player.shuffle)
                            controlEnabled: !!root.player
                            onTriggered: {
                                const nextVal = !(root.player && root.player.shuffle)
                                mediaActionProc.command = [Quickshell.env("HOME") + "/.local/bin/archnoir-media", "shuffle", nextVal ? "true" : "false"]
                                mediaActionProc.running = true
                            }
                        }

                        HudButton {
                            accentColor: root.sage
                            glyphColor: root.themed ? root.sage : root.ivory
                            glyph: "◀"
                            controlEnabled: root.player && root.player.canGoPrevious
                            onTriggered: root.player.previous()
                        }

                        HudButton {
                            accentColor: root.sage
                            glyphColor: root.themed ? root.sage : root.ivory
                            glyph: root.player && root.player.isPlaying ? "Ⅱ" : "▶"
                            accent: true
                            controlEnabled: root.player && root.player.canTogglePlaying
                            onTriggered: root.player.togglePlaying()
                        }

                        HudButton {
                            accentColor: root.sage
                            glyphColor: root.themed ? root.sage : root.ivory
                            glyph: "▶"
                            controlEnabled: root.player && root.player.canGoNext
                            onTriggered: root.player.next()
                        }

                        // Repeat / Loop Button
                        HudButton {
                            accentColor: root.sage
                            glyphColor: root.themed ? root.sage : root.ivory
                            glyph: "⟳"
                            accent: !!(root.player && root.player.loopState !== 0)
                            controlEnabled: !!root.player
                            onTriggered: {
                                const isLoop = root.player && root.player.loopState !== 0
                                mediaActionProc.command = [Quickshell.env("HOME") + "/.local/bin/archnoir-media", "loop", isLoop ? "None" : "Playlist"]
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

                Item {
                    width: parent.width - controls.width - 2 * parent.spacing - 1
                    height: parent.height

                    id: lyricPane
                    readonly property bool showCredits: !!root.player && root.player.isPlaying
                        && !(root.lyrics.length && (root.lyricsSynced || root.lyricsStatus === "plain_only"))
                    MusicCredits {
                        anchors.fill: parent
                        player: root.player
                        visible: opacity > 0
                        opacity: lyricPane.showCredits ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        textColor: root.ivory; accent: root.sage; mono: root.mono; display: root.display
                    }
                    LyricsView {
                        visible: opacity > 0
                        enabled: !lyricPane.showCredits
                        opacity: lyricPane.showCredits ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        anchors.fill: parent
                        lyrics: root.lyrics
                        currentTime: root.playbackPosition
                        synced: root.lyricsSynced
                        status: root.lyricsStatus
                        panelColor: root.glassBg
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
