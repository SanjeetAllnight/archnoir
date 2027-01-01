pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: gallery
    required property WallpaperPalette theme
    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "#99060910"
    WlrLayershell.namespace: "archnoir-gallery"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property var files: []
    function toggle(directory: string): void {
        if (visible) { visible = false; return }
        files = []
        visible = true
        grid.forceActiveFocus()
        if (!scan.running) scan.exec(["python3", theme.helper, "gallery", directory])
    }
    function choose(index: int): void {
        if (!files[index]) return
        if (files[index].path !== theme.wallpaper) theme.applyWallpaper(files[index].path)
        visible = false
    }
    onVisibleChanged: if (!visible) files = []
    Process {
        id: scan
        stdout: SplitParser {
            onRead: data => {
                if (!gallery.visible) return
                gallery.files = JSON.parse(data)
                grid.currentIndex = Math.max(0, gallery.files.findIndex(f => f.path === gallery.theme.wallpaper))
                grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
            }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: gallery.visible = false }
    Rectangle {
        id: frame
        anchors.centerIn: parent
        width: Math.min(1240, gallery.width * 0.89)
        readonly property int columns: Math.max(1, Math.floor((width - 40) / 232))
        readonly property int rows: Math.max(1, Math.min(Math.ceil(grid.count / columns),
            Math.floor((gallery.height * 0.9 - 90) / grid.cellHeight)))
        height: rows * grid.cellHeight + 90
        radius: 20
        color: Qt.alpha(gallery.theme.surface, 0.96)
        border.color: gallery.theme.border
        MouseArea { anchors.fill: parent }
        Text {
            x: 28; y: 23
            text: "WALLPAPERS   /   " + grid.count
            color: gallery.theme.accent
            font { family: "Noto Sans Mono"; pixelSize: 13; letterSpacing: 1.6 }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 28; y: 23
            visible: frame.width > 560
            text: "← ↑ ↓ →   Browse      Enter   Apply      Esc   Close"
            color: gallery.theme.muted
            font { family: "Noto Sans Mono"; pixelSize: 12 }
        }
        Text {
            anchors.centerIn: parent
            visible: !grid.count
            text: scan.running ? "Loading…" : "No wallpapers found"
            color: gallery.theme.muted
        }
        GridView {
            id: grid
            x: 20; y: 59
            width: frame.width - 40; height: frame.rows * cellHeight
            cellWidth: Math.floor(width / frame.columns)
            cellHeight: Math.round((cellWidth - 16) * 9 / 16) + 16
            model: gallery.files
            clip: true; focus: true
            boundsBehavior: Flickable.StopAtBounds
            Keys.onEscapePressed: gallery.visible = false
            Keys.onReturnPressed: gallery.choose(currentIndex)
            Keys.onEnterPressed: gallery.choose(currentIndex)
            delegate: Item {
                id: tile
                required property int index
                required property var modelData
                width: grid.cellWidth; height: grid.cellHeight
                readonly property bool active: modelData.path === gallery.theme.wallpaper
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3
                    radius: 6; color: "transparent"
                    border.width: 2
                    border.color: tile.GridView.isCurrentItem || mouse.containsMouse
                        ? gallery.theme.accent : "transparent"
                }
                Image {
                    anchors.fill: parent; anchors.margins: 8
                    source: tile.modelData.url
                    asynchronous: true; cache: false; autoTransform: true
                    sourceSize.width: 540
                    fillMode: Image.PreserveAspectCrop
                    clip: true
                    Text {
                        anchors.centerIn: parent
                        visible: parent.status === Image.Error
                        text: "Preview unavailable"; color: gallery.theme.muted
                    }
                }
                Rectangle {
                    visible: tile.active
                    width: 24; height: 24; radius: 12
                    x: tile.width - 40; y: 16
                    color: gallery.theme.accent
                    Text { anchors.centerIn: parent; text: "✓"; color: gallery.theme.surface; font.bold: true }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: gallery.choose(tile.index)
                }
            }
        }
    }
}
