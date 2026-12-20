pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Networking

GlassPanel {
    id: card
    required property WallpaperPalette theme
    required property ControlState controls
    signal openMenu(bool wifi)

    implicitHeight: 170
    frosted: true
    panelColor: theme.panel
    panelBorder: theme.border
    readonly property color ink: "#E9E6DD"
    readonly property string mono: "Noto Sans Mono"
    readonly property string icons: "FiraCode Nerd Font"
    HoverHandler { onHoveredChanged: if (hovered) card.controls.refreshBrightness() }

    component RadioTile: AbstractButton {
        id: tile
        required property string glyph
        required property string detail
        required property bool powered
        width: (card.width - 54) / 2
        height: 56
        hoverEnabled: true
        Accessible.name: text + ", " + detail
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 10
            color: Qt.alpha(card.theme.accent, tile.down ? 0.22 : tile.hovered ? 0.15 : tile.powered ? 0.08 : 0.025)
            border.color: tile.hovered ? card.theme.accent : Qt.alpha(card.theme.accent, 0.19)
        }
        contentItem: Item {
            Text {
                x: 8; width: 28; anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                font.family: card.icons; font.pixelSize: 17
                text: tile.glyph; color: tile.powered ? card.theme.accent : card.theme.muted
            }
            Column {
                x: 44; width: parent.width - 66; spacing: 2
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: tile.text; color: card.ink
                    font.family: card.mono; font.pixelSize: 11; font.letterSpacing: 1.2
                }
                Text {
                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: tile.detail; color: card.theme.muted
                    font.family: "Noto Sans"; font.pixelSize: 12
                }
            }
            Text {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: "\uf105"; font.family: card.icons; font.pixelSize: 14; color: card.theme.muted
            }
        }
    }

    component Level: Row {
        id: line
        required property string label
        required property string glyph
        required property int percent
        property bool volume: false
        property bool muted: false
        signal adjust(int percent)
        height: 36; spacing: 8
        enabled: percent >= 0
        opacity: enabled ? 1 : 0.55
        AbstractButton {
            width: 30; height: line.height
            enabled: line.volume
            Accessible.ignored: !line.volume
            Accessible.name: line.muted ? "Unmute" : "Mute"
            onClicked: card.controls.audio.muted = !line.muted
            HoverHandler { enabled: line.volume; cursorShape: Qt.PointingHandCursor }
            contentItem: Text {
                text: line.glyph; font.family: card.icons; font.pixelSize: 17
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: line.muted ? card.theme.muted : card.theme.accent
            }
        }
        Text {
            width: 85; anchors.verticalCenter: parent.verticalCenter
            text: line.muted ? "MUTED" : line.label; color: card.ink
            font.family: card.mono; font.pixelSize: 11; font.letterSpacing: 1.1
        }
        Slider {
            id: slider
            width: card.width - 224; height: line.height; padding: 0
            from: line.volume ? 0 : 1; to: 100; stepSize: 1
            value: line.percent; wheelEnabled: true
            Accessible.name: line.label
            onMoved: line.adjust(Math.round(value))
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            background: Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: slider.width; height: 5; radius: 3
                color: Qt.alpha(card.theme.muted, 0.22)
                Rectangle {
                    width: slider.visualPosition * parent.width; height: parent.height; radius: 3
                    color: line.muted ? card.theme.muted : card.theme.accent
                }
            }
            handle: Rectangle {
                x: slider.visualPosition * (slider.width - width)
                anchors.verticalCenter: parent.verticalCenter
                width: slider.hovered || slider.pressed ? 14 : 11; height: width; radius: width / 2
                color: card.ink; border.color: card.theme.surface
            }
        }
        Text {
            width: 41; anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight; color: card.theme.muted
            font.family: card.mono; font.pixelSize: 12
            text: line.enabled ? line.percent + "%" : "—"
        }
    }

    Row {
        x: 22; y: 18; spacing: 10
        RadioTile {
            text: "WI-FI"; glyph: "\uf1eb"
            powered: !!card.controls.wifi && Networking.wifiEnabled && Networking.wifiHardwareEnabled
            detail: !card.controls.wifi ? "Unavailable" : !powered ? "Off"
                    : card.controls.activeNetwork?.name || "Disconnected"
            onClicked: card.openMenu(true)
        }
        RadioTile {
            text: "BLUETOOTH"; glyph: "\uf293"
            powered: card.controls.adapter?.enabled ?? false
            detail: !card.controls.adapter ? "Unavailable" : !powered ? "Off"
                    : card.controls.connectedDevices.map(d => d.name).join(", ") || "On"
            onClicked: card.openMenu(false)
        }
    }
    Column {
        x: 22; y: 84
        Level {
            label: "VOLUME"; volume: true
            muted: card.controls.audio?.muted ?? false
            glyph: muted || percent === 0 ? "\uf026" : percent < 50 ? "\uf027" : "\uf028"
            percent: card.controls.audio ? Math.round(card.controls.audio.volume * 100) : -1
            onAdjust: value => {
                card.controls.audio.volume = value / 100
                if (value > 0 && muted) card.controls.audio.muted = false
            }
        }
        Level {
            label: "BRIGHTNESS"; glyph: "\uf185"; percent: card.controls.brightness
            onAdjust: value => card.controls.setBrightness(value)
        }
    }
}
