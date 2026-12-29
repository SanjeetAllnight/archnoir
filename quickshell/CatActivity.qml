import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

Scope {
    id: activity
    readonly property bool idle: inactivity.isIdle
    readonly property bool playing: Mpris.players.values.some(player => player.isPlaying)
    property bool busy: false
    property real previousTotal: 0
    property real previousIdle: 0
    IdleMonitor { id: inactivity; timeout: 60; respectInhibitors: false }

    // Aggregate CPU time across cores. Guest time is already counted in user time.
    function sample(line) {
        const ticks = line.trim().split(/\s+/).slice(1, 9).map(Number)
        if (ticks.length !== 8 || !ticks.every(Number.isFinite)) return
        const total = ticks.reduce((sum, value) => sum + value, 0)
        const free = ticks[3] + ticks[4]
        if (previousTotal && total > previousTotal) {
            const load = 1 - (free - previousIdle) / (total - previousTotal)
            busy = load >= (busy ? 0.45 : 0.70)
        }
        previousTotal = total
        previousIdle = free
    }
    FileView {
        id: cpu
        path: "/proc/stat"
        preload: true
        onLoaded: activity.sample(text().split("\n", 1)[0])
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: cpu.reload() }
}
