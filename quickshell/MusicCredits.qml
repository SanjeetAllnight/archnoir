import QtQuick

Column {
    id: credits
    required property var player
    required property color textColor
    required property color accent
    required property string mono
    required property string display
    spacing: 9
    Image {
        width: parent.width
        height: visible ? Math.min(130, credits.height * 0.46) : 0
        visible: status === Image.Ready
        asynchronous: true
        source: credits.player ? credits.player.trackArtUrl || "" : ""
        fillMode: Image.PreserveAspectCrop
        clip: true
    }
    Text {
        width: parent.width
        text: credits.player ? credits.player.trackAlbum || credits.player.trackTitle || "" : ""
        font.family: credits.display; font.pixelSize: 21
        color: credits.textColor; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
    }
    Text {
        width: parent.width
        text: credits.player ? credits.player.identity || credits.player.desktopEntry || "" : ""
        font.family: credits.mono; font.pixelSize: 11; color: credits.accent; elide: Text.ElideRight
    }
}
