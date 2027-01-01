pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: root
 
    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
    }

    WallpaperPalette { id: wallpaperTheme }
    WallpaperGallery { id: gallery; theme: wallpaperTheme }
    IpcHandler {
        target: "archnoir-wallpapers"
        function toggle(directory: string): void {
            root.pickerScreen = null
            gallery.toggle(directory)
        }
        function count(): int { return gallery.visible ? gallery.files.length : -1 }
    }
    ControlState { id: controlState }
    ConnectionMenu { id: connections; controls: controlState; theme: wallpaperTheme }
    readonly property int clockTop: 64
    readonly property int clockHeight: 216
    property var pickerScreen: null
    WallpaperTray {
        theme: wallpaperTheme
        visible: root.pickerScreen !== null
        screen: root.pickerScreen
        onDismissed: root.pickerScreen = null
    }

    // ARCHNOIR MONOLITH tokens. Niri supplies blur through a layer rule; the
    // surfaces remain legible if a compositor cannot blur their background.
    readonly property color ivory: "#E9E6DD"
    readonly property color fog: "#D6D6CF"
    readonly property color ash: wallpaperTheme.muted
    readonly property color sage: wallpaperTheme.accent
    readonly property string mono: "Noto Sans Mono"
    readonly property string sans: "Noto Sans"
    readonly property string display: "Noto Serif"

    property string clockTime: ""
    property string clockDate: ""
    property bool colonVisible: true
    property int deckPhase: 0

    property bool osdVisible: false
    property real osdOpacity: 0
    property real osdSlide: -8
    property string osdType: "volume"
    property int osdLevel: 0
    property bool osdMuted: false


    function clamp(value, low, high) {
        return Math.max(low, Math.min(high, value))
    }

    function formatClock() {
        const now = new Date()
        clockTime = Qt.formatTime(now, "HH:mm")
        clockDate = Qt.formatDate(now, "dddd, MMMM d").toUpperCase()
        colonVisible = !colonVisible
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
        deckPhase = 1
        deckClockTimer.start()
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.formatClock() }
    Timer { id: deckClockTimer; interval: 50; onTriggered: root.deckPhase = 2 }
    Timer {
        id: osdHideTimer; interval: 1600
        onTriggered: { root.osdOpacity = 0; root.osdSlide = -8; osdFinishTimer.start() }
    }
    Timer { id: osdFinishTimer; interval: 180; onTriggered: root.osdVisible = false }

    IpcHandler {
        target: "archnoir-osd"
        function showVolume(value: int, muted: bool): void { root.showOsd("volume", value, muted) }
        function showBrightness(value: int): void {
            controlState.brightness = value
            root.showOsd("brightness", value, false)
        }
    }

    // Persistent cards live below application windows and opt out of Niri's
    // exclusive zone, so they cannot create tiled-workspace gaps or take focus.
    Variants {
        id: clocks
        model: Quickshell.screens
        PanelWindow {
            id: clockWindow
            required property var modelData
            screen: modelData
            color: "transparent"; implicitWidth: 400; implicitHeight: root.clockHeight
            anchors { top: true; left: true }
            margins { top: root.clockTop; left: 56 }
            exclusiveZone: 0; exclusionMode: ExclusionMode.Ignore; aboveWindows: false; focusable: false
            WlrLayershell.namespace: "archnoir-hud-clock"
            CatProximity {
                parent: clockWindow.contentItem
                onMoved: (px, py) => catWindow.observe(px, py)
                panelBounds: catWindow.bounds(clockWindow)
            }

            GlassPanel {
                frosted: true
                panelColor: wallpaperTheme.panel
                panelBorder: wallpaperTheme.border
                anchors.fill: parent; opacity: root.deckPhase >= 1 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Column {
                    anchors.fill: parent; anchors.margins: 22; spacing: 8
                    Row {
                        height: 18; spacing: 11
                        Item {
                            width: 7; height: 18
                            Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 4; color: root.sage }
                            MouseArea {
                                anchors.centerIn: parent; width: 32; height: 32
                                cursorShape: Qt.PointingHandCursor
                                Accessible.name: "Recent wallpapers"
                                Accessible.role: Accessible.Button
                                Accessible.onPressAction: root.pickerScreen = clockWindow.screen
                                onClicked: root.pickerScreen = clockWindow.screen
                            }
                        }
                        Text { text: "ARCHNOIR"; color: root.ivory; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.5 }
                        Text { text: "//"; color: root.ash; font.family: root.mono; font.pixelSize: 11 }
                        Text { text: "MONOLITH"; color: root.fog; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.5 }
                    }
                    Rectangle { width: parent.width; height: 1; color: Qt.alpha(root.sage, 0.21) }
                    Row {
                        spacing: 2
                        Text { text: root.clockTime.slice(0, 2); color: root.ivory; font.family: root.display; font.pixelSize: 68; font.weight: Font.Light }
                        Text { text: root.colonVisible ? ":" : "·"; color: root.sage; font.family: root.display; font.pixelSize: 62; font.weight: Font.Light }
                        Text { text: root.clockTime.slice(3); color: root.ivory; font.family: root.display; font.pixelSize: 68; font.weight: Font.Light }
                    }
                    Text { text: root.clockDate; color: root.fog; font.family: root.mono; font.pixelSize: 12; font.letterSpacing: 1.5 }
                    Rectangle { width: parent.width; height: 1; color: Qt.alpha(root.sage, 0.21) }
                    Row {
                        spacing: 10
                        Text { text: "LOCAL TIME"; color: root.ash; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1.1 }
                        Rectangle { width: 1; height: 13; color: wallpaperTheme.border }
                        Text { text: "IST  ·  UTC +5:30"; color: root.sage; font.family: root.mono; font.pixelSize: 10; font.letterSpacing: 1.1 }
                    }
                }
            }
        }
    }

    Variants {
        id: controlWindows
        model: Quickshell.screens
        PanelWindow {
            id: controlWindow
            required property var modelData
            screen: modelData
            color: "transparent"
            implicitWidth: 400; implicitHeight: quickCard.implicitHeight
            anchors { top: true; left: true }
            margins { top: root.clockTop + root.clockHeight + 16; left: 56 }
            exclusionMode: ExclusionMode.Ignore; aboveWindows: false; focusable: false
            WlrLayershell.namespace: "archnoir-hud-controls"
            CatProximity {
                parent: controlWindow.contentItem
                panelBounds: catWindow.bounds(controlWindow)
                onMoved: (px, py) => catWindow.observe(px, py)
            }
            QuickControls {
                id: quickCard
                anchors.fill: parent
                controls: controlState
                theme: wallpaperTheme
                onOpenMenu: wifi => connections.openAt(controlWindow, wifi)
            }
        }
    }

    CatActivity { id: catActivity }
    IpcHandler {
        target: "archnoir-cats"
        function notify(): void { companionB.notify() }
    }
    PanelWindow {
        id: catWindow
        readonly property rect controlsRect: bounds(controlWindows.instances.find(w => w.screen === screen))
        // Map after the cards so the cat is the foremost bottom-layer surface.
        visible: root.deckPhase >= 2
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "archnoir-cat"
        focusable: false
        // Only exposed wallpaper near the cat delivers pointer events here.
        mask: Region {
            Region {
                x: Math.floor(tabby.centerX - tabby.awarenessRadius)
                y: Math.floor(tabby.centerY - tabby.awarenessRadius)
                width: Math.ceil(2 * tabby.awarenessRadius); height: width
            }
            Region {
                x: Math.floor(companionA.centerX - companionA.awarenessRadius)
                y: Math.floor(companionA.centerY - companionA.awarenessRadius)
                width: Math.ceil(2 * companionA.awarenessRadius); height: width
            }
            Region {
                x: Math.floor(companionB.centerX - companionB.awarenessRadius)
                y: Math.floor(companionB.centerY - companionB.awarenessRadius)
                width: Math.ceil(2 * companionB.awarenessRadius); height: width
            }
            Region {
                intersection: Intersection.Subtract
                x: tabby.clockRect.x; y: tabby.clockRect.y
                width: tabby.clockRect.width; height: tabby.clockRect.height
            }
            Region {
                intersection: Intersection.Subtract
                x: catWindow.controlsRect.x; y: catWindow.controlsRect.y
                width: catWindow.controlsRect.width; height: catWindow.controlsRect.height
            }
        }
        color: "transparent"

        function bounds(panel) {
            if (!panel || panel.screen !== screen) return Qt.rect(0, 0, 0, 0)
            return Qt.rect(panel.margins.left, panel.margins.top, panel.width, panel.height)
        }
        Repeater {
            id: flies
            model: 3
            Firefly { accent: wallpaperTheme.accent; visible: !catActivity.idle }
        }
        DesktopCat {
            id: tabby
            activity: catActivity
            firefly: flies.count > 0 ? flies.itemAt(0) : null
            nextChase: Date.now() + 6000
            companions: [companionA, companionB]
            anchors.fill: parent
            clockRect: catWindow.bounds(clocks.instances.find(w => w.screen === catWindow.screen))
        }
        DesktopCat {
            id: companionA
            activity: catActivity
            firefly: flies.count > 1 ? flies.itemAt(1) : null
            nextChase: Date.now() + 11000
            companions: [tabby, companionB]
            coat: "silver"
            anchors.fill: parent
            cx: width * 0.48
            cy: height * 0.32
            clockRect: tabby.clockRect
        }
        DesktopCat {
            id: companionB
            activity: catActivity
            firefly: flies.count > 2 ? flies.itemAt(2) : null
            nextChase: Date.now() + 16000
            companions: [tabby, companionA]
            coat: "tuxedo"
            anchors.fill: parent
            cx: width * 0.82
            cy: height * 0.74
            clockRect: tabby.clockRect
        }
        function observe(px, py) {
            tabby.observe(px, py)
            companionA.observe(px, py)
            companionB.observe(px, py)
        }
        CatProximity {
            parent: catWindow.contentItem
            panelBounds: Qt.rect(0, 0, catWindow.width, catWindow.height)
            onMoved: (px, py) => catWindow.observe(px, py)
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
            panelColor: Qt.alpha(wallpaperTheme.surface, 0.90); panelBorder: wallpaperTheme.border
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Row {
                anchors.fill: parent; anchors.margins: 15; spacing: 13
                Text { width: 20; text: root.osdType === "brightness" ? "☼" : (root.osdMuted ? "×" : "◖"); color: root.sage; font.family: root.sans; font.pixelSize: 20; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                Text { text: root.osdType === "brightness" ? "BRIGHTNESS" : (root.osdMuted ? "MUTED" : "VOLUME"); color: root.fog; font.family: root.mono; font.pixelSize: 11; font.letterSpacing: 1.3; anchors.verticalCenter: parent.verticalCenter }
                MetricBar { activeColor: root.sage; inactiveColor: Qt.alpha(root.ash, 0.24); width: 124; height: 6; value: root.osdMuted ? 0 : root.osdLevel / 100; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.osdLevel + "%"; color: root.ivory; font.family: root.mono; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
