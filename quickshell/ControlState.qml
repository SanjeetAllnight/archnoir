import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

Scope {
    id: state

    readonly property WifiDevice wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: wifi?.networks.values ?? []
    readonly property WifiNetwork activeNetwork: networks.find(n => n.connected) ?? null
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter?.devices.values ?? []
    readonly property var connectedDevices: devices.filter(d => d.connected)

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null
    PwObjectTracker { objects: state.sink ? [state.sink] : [] }

    // Keep the last drag position while brightnessctl finishes an earlier write.
    property int brightness: -1
    property int pending: -1
    function setBrightness(percent) {
        brightness = Math.max(1, Math.min(100, Math.round(percent)))
        pending = brightness
        if (!flush.running) flush.start()
    }
    function refreshBrightness() {
        if (!backlight.running && pending < 0)
            backlight.exec(["brightnessctl", "--class=backlight", "-m"])
    }
    Component.onCompleted: refreshBrightness()
    Timer {
        id: flush
        interval: 45
        onTriggered: {
            if (backlight.running || state.pending < 0) return
            const target = state.pending
            state.pending = -1
            backlight.exec(["brightnessctl", "--class=backlight", "-m", "set", target + "%"])
        }
    }
    Process {
        id: backlight
        stdout: StdioCollector { id: result }
        onExited: code => {
            if (state.pending >= 0) {
                flush.restart()
                return
            }
            const percent = parseInt(result.text.split(",")[3], 10)
            state.brightness = code === 0 && Number.isFinite(percent) ? percent : -1
        }
    }
}
