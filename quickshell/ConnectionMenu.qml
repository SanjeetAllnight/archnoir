pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth

PanelWindow {
    id: menu
    required property WallpaperPalette theme
    required property ControlState controls
    property bool wifiMode: true
    property int leftEdge: 0
    property int topEdge: 0
    property string message: ""
    property WifiNetwork selected: null
    property WifiNetwork joining: null
    property BluetoothDevice pairing: null
    property BluetoothDevice connecting: null
    readonly property BluetoothAdapter adapter: controls.adapter
    readonly property bool available: wifiMode ? !!controls.wifi && Networking.wifiHardwareEnabled
                                               : !!adapter && adapter.state !== BluetoothAdapterState.Blocked
    readonly property bool powered: available && (wifiMode ? Networking.wifiEnabled : adapter.enabled)
    readonly property color ink: "#E9E6DD"
    readonly property string mono: "Noto Sans Mono"
    readonly property string icons: "FiraCode Nerd Font"

    visible: false
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "archnoir-connections"
    WlrLayershell.layer: WlrLayer.Overlay
    // Allow Blueman to receive PIN entry and confirmation clicks while pairing.
    readonly property bool agentActive: !wifiMode && !!pairing
    WlrLayershell.keyboardFocus: agentActive ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: Region {
        x: menu.agentActive ? drawer.x : 0
        y: menu.agentActive ? drawer.y : 0
        width: menu.agentActive ? drawer.width : menu.width
        height: menu.agentActive ? drawer.height : menu.height
    }

    function openAt(panel, wifi) {
        screen = panel.screen
        leftEdge = panel.margins.left
        topEdge = panel.margins.top + panel.height + 10
        wifiMode = wifi
        message = ""
        visible = true
        drawer.forceActiveFocus()
        list.positionViewAtBeginning()
    }
    function advanced(create) {
        visible = false
        if (!wifiMode) Quickshell.execDetached(["blueman-manager"])
        else if (create) Quickshell.execDetached(["nm-connection-editor", "--create", "--type=802-11-wireless"])
        else Quickshell.execDetached(["nm-connection-editor"])
    }
    function personal(network) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(network.security)
    }
    function customSetup(network) {
        return !network.known && !personal(network) && network.security !== WifiSecurityType.Open
               && network.security !== WifiSecurityType.Owe
    }
    function chooseNetwork(network) {
        joining = null
        message = ""
        if (network.connected) {
            network.disconnect()
        } else if (customSetup(network)) {
            advanced(true)
        } else if (!network.known && personal(network)) {
            selected = network
        } else {
            joining = network
            network.connect()
        }
    }
    function submitPassword() {
        if (!selected || !password.length) return
        message = ""
        const secret = password.text
        joining = selected
        selected = null
        joining.connectWithPsk(secret)
    }
    onSelectedChanged: {
        password.clear()
        if (selected) password.forceActiveFocus()
        else drawer.forceActiveFocus()
    }
    Connections {
        target: menu.joining
        function onConnectedChanged() {
            if (menu.joining?.connected) {
                menu.message = ""
                menu.joining = null
            }
        }
        function onConnectionFailed(reason) {
            const network = menu.joining
            menu.joining = null
            if (!menu.visible || !menu.wifiMode || !network) return
            if (menu.personal(network) && [ConnectionFailReason.NoSecrets, ConnectionFailReason.WifiAuthTimeout].includes(reason)) {
                menu.message = "Check the password and try again."
                menu.selected = network
            } else {
                menu.message = "Connection failed. Retry or check Profiles."
            }
        }
    }
    Binding {
        target: menu.controls.wifi
        property: "scannerEnabled"
        when: !!menu.controls.wifi && menu.visible && menu.wifiMode && menu.powered
        value: true
        restoreMode: Binding.RestoreBindingOrValue
    }
    Process {
        id: rescan
        onExited: code => {
            if (code !== 0 && menu.visible && menu.wifiMode && menu.powered)
                menu.message = "Scan unavailable. Try again in a moment."
        }
    }
    Timer { id: scanDelay; interval: 3500 }
    Timer {
        id: discovery
        interval: 25000
        property BluetoothAdapter owner: null
        function finish() {
            stop()
            if (owner) owner.discovering = false
            owner = null
        }
        onTriggered: finish()
    }
    function scan() {
        message = ""
        if (wifiMode) {
            rescan.exec(["nmcli", "device", "wifi", "rescan", "ifname", controls.wifi.name])
            scanDelay.restart()
        } else if (discovery.running) {
            discovery.finish()
        } else if (!adapter.discovering) {
            discovery.owner = adapter
            adapter.discovering = true
            discovery.start()
        }
    }
    function connectDevice(device) {
        connecting = device
        device.connect()
    }
    Connections {
        target: menu.connecting
        function onStateChanged() {
            if (!menu.connecting || menu.connecting.state === BluetoothDeviceState.Connecting) return
            if (menu.connecting.state === BluetoothDeviceState.Disconnected && menu.visible && !menu.wifiMode)
                menu.message = "Couldn’t connect. Check the device and retry."
            menu.connecting = null
        }
    }
    function chooseDevice(device) {
        message = ""
        if (device.pairing) {
            device.cancelPair()
            pairing = null
        } else if (device.connected) {
            device.disconnect()
        } else if (device.paired) {
            connectDevice(device)
        } else {
            pairing = device
            device.pair()
        }
    }
    Connections {
        target: menu.pairing
        function onPairedChanged() {
            const device = menu.pairing
            if (!device?.paired) return
            menu.pairing = null
            if (device.state === BluetoothDeviceState.Disconnected) menu.connectDevice(device)
        }
        function onPairingChanged() {
            if (menu.pairing && !menu.pairing.pairing) pairResult.restart()
        }
    }
    Timer {
        id: pairResult
        interval: 500
        onTriggered: {
            if (!menu.pairing || menu.pairing.pairing) return
            menu.pairing = null
            if (menu.visible && !menu.wifiMode) menu.message = "Pairing failed. Retry or open Blueman."
        }
    }
    function resetView() {
        discovery.finish()
        selected = null
        joining = null
        message = ""
    }
    onVisibleChanged: if (!visible) resetView()
    onPoweredChanged: if (!powered) resetView()
    Component.onDestruction: discovery.finish()

    component Action: AbstractButton {
        id: action
        property bool highlighted: false
        implicitWidth: caption.implicitWidth + 22; implicitHeight: 30
        hoverEnabled: true
        opacity: enabled ? 1 : 0.55
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 7
            color: Qt.alpha(menu.theme.accent, action.hovered || action.visualFocus ? 0.23 : action.highlighted ? 0.15 : 0.05)
            border.color: action.highlighted || action.visualFocus ? menu.theme.accent : menu.theme.border
        }
        contentItem: Text {
            id: caption
            text: action.text; color: action.highlighted ? menu.theme.accent : menu.ink
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: menu.mono; font.pixelSize: 11
        }
    }
    MouseArea { anchors.fill: parent; onClicked: menu.visible = false }
    GlassPanel {
        id: drawer
        x: menu.leftEdge; y: Math.max(8, Math.min(menu.topEdge, menu.height - height - 12))
        width: 400
        height: 108 + body.height + (notice.visible ? notice.implicitHeight + 10 : 0)
        panelColor: Qt.alpha(menu.theme.surface, 0.97); panelBorder: menu.theme.border; frosted: true
        focus: true
        Keys.onEscapePressed: {
            if (menu.selected) menu.resetView()
            else menu.visible = false
        }
        MouseArea { anchors.fill: parent }
        Row {
            x: 20; y: 15; spacing: 8
            Text {
                width: 356 - power.width - closeButton.width - 16
                anchors.verticalCenter: parent.verticalCenter
                text: menu.wifiMode ? "WI-FI NETWORKS" : "BLUETOOTH"
                color: menu.ink; font.family: menu.mono; font.pixelSize: 12; font.letterSpacing: 1.4
            }
            Action {
                id: power
                enabled: menu.available
                highlighted: menu.powered
                text: menu.powered ? "Turn off" : "Turn on"
                onClicked: {
                    if (menu.wifiMode) Networking.wifiEnabled = !Networking.wifiEnabled
                    else menu.adapter.enabled = !menu.adapter.enabled
                }
            }
            Action { id: closeButton; text: "×"; Accessible.name: "Close"; onClicked: menu.visible = false }
        }
        Item {
            id: body
            x: 16; y: 54; width: parent.width - 32
            height: menu.selected ? 84 : list.visible ? Math.min(list.count * 54, 270, Math.max(54, menu.height - menu.topEdge - 160)) : 54
            Text {
                visible: !list.visible && !menu.selected
                anchors.centerIn: parent
                text: !menu.available ? "Adapter unavailable or blocked" : !menu.powered ? "Turn on the radio to connect"
                    : menu.wifiMode ? "No networks in range yet" : menu.adapter?.discovering ? "Looking for devices…" : "Scan to find nearby devices"
                color: menu.theme.muted; font.family: menu.mono; font.pixelSize: 12
            }
            ListView {
                id: list
                anchors.fill: parent; clip: true
                visible: menu.powered && !menu.selected && count > 0
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                model: {
                    if (!menu.visible || !menu.powered) return []
                    const items = menu.wifiMode ? menu.controls.networks.filter(n => n.name) : menu.controls.devices.slice()
                    return items.sort((a, b) => b.connected - a.connected || (menu.wifiMode
                        ? b.known - a.known || b.signalStrength - a.signalStrength
                        : b.paired - a.paired || a.name.localeCompare(b.name)))
                }
                delegate: Item {
                    id: entry
                    required property var modelData
                    readonly property var item: modelData
                    readonly property bool busy: menu.wifiMode ? item.stateChanging
                        : item.state === BluetoothDeviceState.Connecting || item.state === BluetoothDeviceState.Disconnecting
                    width: list.width; height: 54
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 1; radius: 8
                        color: Qt.alpha(menu.theme.accent, entry.item.connected ? 0.10 : 0)
                    }
                    Text {
                        x: 6; width: 32; anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter; font.family: menu.icons; font.pixelSize: 16
                        color: entry.item.connected ? menu.theme.accent : menu.theme.muted
                        text: entry.item.connected ? "\uf00c" : !menu.wifiMode ? "\uf293"
                            : entry.item.security === WifiSecurityType.Open ? "\uf1eb" : "\uf023"
                    }
                    Column {
                        x: 44; width: operation.x - x - 8; spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            width: parent.width; textFormat: Text.PlainText; elide: Text.ElideRight
                            text: entry.item.name || entry.item.address; color: menu.ink
                            font.family: "Noto Sans"; font.pixelSize: 13; font.weight: Font.Medium
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                            font.family: menu.mono; font.pixelSize: 10; color: menu.theme.muted
                            text: {
                                const d = entry.item
                                if (menu.wifiMode) return (d.connected ? "Connected" : d.known ? "Saved" : WifiSecurityType.toString(d.security))
                                    + "  ·  " + Math.round(d.signalStrength * 100) + "%"
                                if (d.connected) return "Connected" + (d.batteryAvailable ? "  ·  " + Math.round(d.battery * 100) + "% battery" : "")
                                return d.pairing ? "Pairing…" : d.paired ? "Paired" : d.address
                            }
                        }
                    }
                    Action {
                        id: operation
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        enabled: !entry.busy && (menu.wifiMode || (!entry.item.blocked && (!menu.pairing || entry.item.paired || entry.item.pairing)))
                        text: {
                            const d = entry.item
                            if (!menu.wifiMode && d.pairing) return "Cancel"
                            if (entry.busy) return d.connected ? "Leaving…" : "Connecting…"
                            if (d.connected) return "Disconnect"
                            if (menu.wifiMode) return menu.customSetup(d) ? "Set up" : "Connect"
                            return d.blocked ? "Blocked" : d.paired ? "Connect" : "Pair"
                        }
                        Accessible.name: text + " " + entry.item.name
                        onClicked: menu.wifiMode ? menu.chooseNetwork(entry.item) : menu.chooseDevice(entry.item)
                    }
                }
            }
            Column {
                visible: !!menu.selected; x: 6; width: parent.width - 12; spacing: 9
                Text {
                    width: parent.width; textFormat: Text.PlainText; elide: Text.ElideRight
                    text: menu.selected?.name ?? ""; color: menu.ink; font.family: "Noto Sans"; font.pixelSize: 14
                }
                TextField {
                    id: password
                    width: parent.width; height: 39; leftPadding: 12
                    font.family: menu.mono; font.pixelSize: 13; color: menu.ink
                    placeholderText: "Wi-Fi password"; placeholderTextColor: menu.theme.muted
                    echoMode: TextInput.Password; selectByMouse: true
                    background: Rectangle { radius: 7; color: "#30000000"; border.color: password.activeFocus ? menu.theme.accent : menu.theme.border }
                    onAccepted: menu.submitPassword()
                }
            }
        }
        Text {
            id: notice
            x: 22; y: body.y + body.height + 4; width: 356
            text: menu.message; visible: !!text; wrapMode: Text.WordWrap
            color: menu.theme.accent; font.family: menu.mono; font.pixelSize: 11
        }
        Row {
            x: 22; spacing: 8
            anchors { bottom: parent.bottom; bottomMargin: 15 }
            Action {
                text: menu.selected ? "Back" : menu.wifiMode ? "Profiles" : "Blueman"
                onClicked: menu.selected ? menu.resetView() : menu.advanced(false)
            }
            Action { visible: menu.wifiMode && !menu.selected; text: "Add network"; onClicked: menu.advanced(true) }
        }
        Action {
            anchors { right: parent.right; rightMargin: 22; bottom: parent.bottom; bottomMargin: 15 }
            visible: menu.powered
            text: menu.selected ? "Connect" : menu.wifiMode ? (scanDelay.running ? "Scanning…" : "Rescan")
                : discovery.running ? "Stop scan" : menu.adapter?.discovering ? "Scanning…" : "Scan"
            enabled: menu.selected ? password.length > 0 : menu.wifiMode ? !scanDelay.running && !rescan.running
                : discovery.running || !menu.adapter?.discovering
            highlighted: true
            onClicked: menu.selected ? menu.submitPassword() : menu.scan()
        }
    }
}
