import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: theme

    property var colors: null
    property var history: []
    readonly property string helper: Quickshell.shellPath("wallpaper_history.py")
    function refreshHistory() { reader.exec(["python3", helper, "list"]) }
    function applyWallpaper(path) {
        if (!setter.running) setter.exec(["python3", helper, "apply", path])
    }
    Process {
        id: reader
        stdout: SplitParser { onRead: data => theme.history = JSON.parse(data) }
    }
    Process {
        id: recorder
        property var pending: []
        onExited: {
            theme.refreshHistory()
            if (pending.length) Qt.callLater(recordLatest)
        }
        function recordLatest() {
            if (running || !pending.length) return
            const args = pending
            pending = []
            exec(args)
        }
    }
    Process { id: setter; onExited: theme.refreshHistory() }
    property string wallpaper: ""
    readonly property color accent: colors ? colors.primary : "#A9BC91"
    readonly property color secondary: colors ? colors.secondary : "#769E95"
    readonly property color muted: colors ? colors.on_surface_variant : "#7A817B"
    readonly property color panel: Qt.alpha(surface, 0.60)
    readonly property color surface: colors ? colors.surface : "#111514"
    readonly property color border: colors ? Qt.rgba(accent.r, accent.g, accent.b, 0.30) : "#4DC9C4B7"

    FileView {
        path: Quickshell.env("HOME") + "/.config/niri/current-wallpaper"
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: theme.wallpaper = text().replace(/[\r\n]+$/, "")
        onLoadFailed: theme.wallpaper = ""
    }

    onWallpaperChanged: refresh.restart()
    Timer {
        id: refresh
        interval: 80
        onTriggered: {
            if (!theme.wallpaper) {
                theme.colors = null
            } else if (!generator.running) {
                generator.source = theme.wallpaper
                generator.running = true
            }
        }
    }

    Process {
        id: generator
        property string source: ""
        command: ["matugen", "--dry-run", "--mode", "dark", "--source-color-index", "0",
                  "--json", "hex", "image", source]
        stdout: StdioCollector { id: output }
        onExited: (code, status) => {
            if (source !== theme.wallpaper) {
                refresh.restart()
                return
            }
            let palette = null
            if (code === 0) {
                try {
                    const roles = JSON.parse(output.text).colors
                    const parsed = {}
                    for (const role of ["primary", "secondary", "tertiary", "surface",
                                        "on_surface_variant", "on_surface", "on_primary", "error",
                                        "primary_container", "on_primary_container", "outline",
                                        "on_secondary_container", "on_tertiary_container",
                                        "surface_container", "surface_container_high"]) {
                        const hex = roles[role].dark.color
                        if (!/^#[0-9a-f]{6}$/i.test(hex)) throw Error("Invalid " + role)
                        parsed[role] = hex
                    }
                    palette = parsed
                } catch (error) {
                    console.warn("Invalid Matugen palette", error)
                }
            }
            theme.colors = palette
            if (palette) {
                recorder.pending = ["python3", theme.helper, "record", source, palette.primary,
                                    palette.secondary, palette.surface, JSON.stringify(palette)]
                recorder.recordLatest()
            }
            if (palette) console.info("Wallpaper accent", palette.primary, "for", source)
        }
    }
}
