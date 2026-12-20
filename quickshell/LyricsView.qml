import QtQuick
import QtQuick.Controls

Item {
    id: root

    property var lyrics: []
    property real currentTime: 0
    property bool synced: true
    property string status: "ok"
    property color panelColor: "#D9111514"
    property color vibrantColor: "#A9BC91"
    property color textColor: "#E9E6DD"
    property color subTextColor: "#B4B5AE"
    property color dimTextColor: "#7A817B"
    property string fontMono: "Noto Sans Mono"
    property string fontSans: "Noto Sans"
    property string fontDisplay: "Noto Serif"

    property int activeIndex: -1
    property bool userIsScrolling: false

    signal seekRequested(real targetTime)

    // Find the currently sung line
    function updateActiveIndex() {
        if (!lyrics || lyrics.length === 0 || !synced) {
            activeIndex = -1
            return
        }

        let best = -1
        const t = currentTime + 0.15 // small anticipation offset
        for (let i = 0; i < lyrics.length; i++) {
            if (lyrics[i].time <= t) {
                best = i
            } else {
                break
            }
        }

        if (best !== activeIndex) {
            activeIndex = best
            if (!userIsScrolling && best >= 0) {
                listView.positionViewAtIndex(best, ListView.Center)
            }
        }
    }

    onCurrentTimeChanged: updateActiveIndex()
    onLyricsChanged: {
        userIsScrolling = false
        updateActiveIndex()
        if (lyrics && lyrics.length > 0 && activeIndex >= 0) {
            listView.positionViewAtIndex(activeIndex, ListView.Center)
        }
    }

    Timer {
        id: scrollResumeTimer
        interval: 3200
        onTriggered: {
            root.userIsScrolling = false
            if (root.activeIndex >= 0) {
                listView.positionViewAtIndex(root.activeIndex, ListView.Center)
            }
        }
    }

    // Main Lyrics ListView
    ListView {
        id: listView
        anchors.fill: parent
        clip: true
        model: root.status === "ok" || root.status === "plain_only" ? root.lyrics : 0
        spacing: 10
        topMargin: 40
        bottomMargin: 40
        boundsBehavior: Flickable.StopAtBounds

        onMovingChanged: {
            if (moving) {
                root.userIsScrolling = true
                scrollResumeTimer.restart()
            }
        }

        delegate: Item {
            id: lineDelegate
            width: listView.width
            height: Math.max(30, lineText.contentHeight + 10)

            readonly property bool isActive: root.synced && index === root.activeIndex
            readonly property int dist: root.synced && root.activeIndex >= 0 ? Math.abs(index - root.activeIndex) : 99
            readonly property bool isHovered: mouseArea.containsMouse

            // Background highlight pill for active or hovered line
            Rectangle {
                anchors.fill: parent
                radius: 8
                color: lineDelegate.isActive
                    ? Qt.rgba(root.vibrantColor.r, root.vibrantColor.g, root.vibrantColor.b, 0.12)
                    : (lineDelegate.isHovered ? "#1C2522" : "transparent")
                border.width: lineDelegate.isActive ? 1 : 0
                border.color: Qt.rgba(root.vibrantColor.r, root.vibrantColor.g, root.vibrantColor.b, 0.25)

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // Left active indicator pip
            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: lineDelegate.isActive ? 16 : 0
                radius: 1.5
                color: root.vibrantColor
                opacity: lineDelegate.isActive ? 1.0 : 0.0

                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }

            // Lyric line text
            Text {
                id: lineText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: lineDelegate.isActive ? 15 : 12
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.text || "♪"
                wrapMode: Text.Wrap
                font.family: lineDelegate.isActive ? root.fontDisplay : root.fontSans
                font.pixelSize: lineDelegate.isActive ? 15 : (lineDelegate.dist === 1 ? 13 : 12)
                font.weight: lineDelegate.isActive ? Font.DemiBold : Font.Normal

                color: {
                    if (lineDelegate.isActive)
                        return root.textColor
                    if (lineDelegate.isHovered)
                        return root.textColor
                    if (lineDelegate.dist === 1)
                        return root.subTextColor
                    return root.dimTextColor
                }

                opacity: {
                    if (lineDelegate.isActive || lineDelegate.isHovered)
                        return 1.0
                    if (lineDelegate.dist === 1)
                        return 0.75
                    if (lineDelegate.dist === 2)
                        return 0.50
                    return 0.32
                }

                Behavior on font.pixelSize { NumberAnimation { duration: 160 } }
                Behavior on opacity { NumberAnimation { duration: 160 } }
                Behavior on color { ColorAnimation { duration: 160 } }
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.synced && modelData.time >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (root.synced && modelData.time >= 0) {
                        root.userIsScrolling = false
                        root.seekRequested(modelData.time)
                    }
                }
            }
        }
    }

    // Status overlay for Instrumental, Not Found, Loading, Offline
    Item {
        anchors.fill: parent
        visible: root.status !== "ok" && root.status !== "plain_only"

        Column {
            anchors.centerIn: parent
            spacing: 10
            width: parent.width - 40

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    switch (root.status) {
                        case "loading": return "◌"
                        case "instrumental": return "♪"
                        case "offline": return "⚡"
                        default: return "—"
                    }
                }
                color: root.vibrantColor
                font.pixelSize: 26
                font.family: root.fontSans
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    switch (root.status) {
                        case "loading": return "SEARCHING LRCLIB"
                        case "instrumental": return "INSTRUMENTAL TRACK"
                        case "offline": return "LYRICS OFFLINE"
                        case "not_found": return "NO SYNCHRONIZED LYRICS"
                        default: return "NO LYRICS AVAILABLE"
                    }
                }
                color: root.textColor
                font.family: root.fontMono
                font.pixelSize: 11
                font.letterSpacing: 1.5
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: {
                    switch (root.status) {
                        case "loading": return "Fetching synchronized lyrics from database..."
                        case "instrumental": return "Enjoy the instrumental composition."
                        case "offline": return "Network unavailable. Will retry when connected."
                        case "not_found": return "LRCLIB has no synchronized lyrics for this track."
                        default: return "Start Spotify playback to view synchronized lyrics."
                    }
                }
                color: root.dimTextColor
                font.family: root.fontSans
                font.pixelSize: 11
                wrapMode: Text.Wrap
                width: parent.width
            }
        }
    }

    // Top soft vignette mask
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.panelColor }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // Bottom soft vignette mask
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: root.panelColor }
        }
    }

    // Quick sync resume button (shows if user scrolled away)
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 10
        width: 72
        height: 22
        radius: 11
        color: "#24302C"
        border.color: root.vibrantColor
        border.width: 1
        opacity: root.userIsScrolling && root.synced && root.activeIndex >= 0 ? 0.9 : 0.0
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: 150 } }

        Row {
            anchors.centerIn: parent
            spacing: 4
            Text { text: "⟲"; color: root.vibrantColor; font.pixelSize: 11 }
            Text { text: "SYNC"; color: root.textColor; font.family: root.fontMono; font.pixelSize: 9; font.letterSpacing: 1 }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.userIsScrolling = false
                if (root.activeIndex >= 0) {
                    listView.positionViewAtIndex(root.activeIndex, ListView.Center)
                }
            }
        }
    }
}
