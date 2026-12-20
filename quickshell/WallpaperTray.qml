pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: tray
    required property WallpaperPalette theme
    signal dismissed()
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "archnoir-wallpaper-picker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.layer: WlrLayer.Overlay
    onVisibleChanged: if (visible) theme.refreshHistory()

    MouseArea { anchors.fill: parent; onClicked: tray.dismissed() }
    GlassPanel {
        x: 56; y: 112
        width: 286
        height: Math.min(8 * 40 + 16, Math.max(52, tray.height - y - 12), Math.max(52, tray.theme.history.length * 40 + 16))
        panelColor: tray.theme.surface
        panelBorder: tray.theme.border
        focus: true
        Keys.onEscapePressed: tray.dismissed()
        MouseArea { anchors.fill: parent }
        ListView {
            anchors.fill: parent; anchors.margins: 8
            clip: true
            model: tray.theme.history
            delegate: Item {
                id: entry
                required property var modelData
                readonly property bool current: modelData.path === tray.theme.wallpaper
                width: ListView.view.width; height: 40
                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: hover.containsMouse ? "#303633" : "transparent"
                    border.color: entry.current ? tray.theme.accent : "transparent"
                }
                Image {
                    x: 5; y: 4; width: 52; height: 32
                    asynchronous: true
                    sourceSize.width: 104
                    source: "file://" + entry.modelData.path.split("/").map(encodeURIComponent).join("/")
                    fillMode: Image.PreserveAspectCrop
                    clip: true
                }
                Text {
                    x: 65; y: 4; width: parent.width - x - 6
                    text: (entry.current ? "✓ " : "") + entry.modelData.path.split("/").pop()
                    elide: Text.ElideMiddle; color: "#E9E6DD"; font.family: "Noto Sans Mono"; font.pixelSize: 11
                }
                Row {
                    x: 65; y: 24; spacing: 3
                    Repeater {
                        model: entry.modelData.swatches
                        Rectangle { required property string modelData; color: modelData; width: 21; height: 6; radius: 2 }
                    }
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { tray.theme.applyWallpaper(entry.modelData.path); tray.dismissed() }
                }
            }
        }
    }
}
