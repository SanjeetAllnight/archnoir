import QtQuick

Item {
    id: fly
    required property int index
    required property color accent
    property real phase: index * 2.1
    readonly property real px: parent.width * (0.52 + 0.16 * index + 0.095 * Math.sin(phase))
    readonly property real py: parent.height * (0.31 + 0.18 * index + 0.12 * Math.sin(phase * 1.6))
    x: Math.round(px) - 10
    y: Math.round(py) - 10
    width: 20; height: 20
    opacity: 0.65 + 0.32 * Math.sin(phase * 6)
    Timer {
        interval: 50; repeat: true; running: fly.visible
        onTriggered: fly.phase += 0.011 + fly.index * 0.002
    }
    Rectangle { anchors.fill: parent; radius: 10; color: Qt.alpha(fly.accent, 0.10) }
    Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: Qt.alpha(fly.accent, 0.32) }
    Rectangle { anchors.centerIn: parent; width: 4; height: 4; color: "#fff6a2" }
}
