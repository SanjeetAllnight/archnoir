import QtQuick

Item {
    id: root

    property var values: []
    property bool miniMode: false
    property color activeColor: "#A9BC91"
    property color accentColor: "#769E95"
    property color inactiveColor: "#1D2623"
    property int barCount: miniMode ? 8 : 28

    implicitHeight: miniMode ? 14 : 36
    implicitWidth: miniMode ? (8 * 4 - 2) : 320

    // Downsample or map values based on mode
    function getBarValue(idx) {
        if (!values || values.length === 0)
            return 0
        if (miniMode) {
            // Select 8 representative frequency bands from the 28 bands
            const sampleMap = [1, 3, 6, 9, 13, 17, 21, 25]
            const mapIdx = sampleMap[idx] || 0
            const val = values[mapIdx] !== undefined ? values[mapIdx] : 0
            return Math.max(0, Math.min(100, val))
        } else {
            const val = values[idx] !== undefined ? values[idx] : 0
            return Math.max(0, Math.min(100, val))
        }
    }

    Row {
        anchors.fill: parent
        spacing: root.miniMode ? 2 : Math.max(2, (parent.width - (root.barCount * (root.miniMode ? 2 : 7))) / (root.barCount - 1))

        Repeater {
            model: root.barCount

            Item {
                id: barItem
                width: root.miniMode ? 2 : 7
                height: parent.height

                readonly property real rawVal: root.getBarValue(index)
                readonly property real barHeight: Math.max(2, (rawVal / 100) * height)

                // Inactive track / background silhouette
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.inactiveColor
                    opacity: root.miniMode ? 0.4 : 0.6
                }

                // Active animated bar
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    height: barItem.barHeight
                    radius: width / 2

                    // Color gradient feel across spectrum: lower frequencies sage, higher frequencies teal
                    color: {
                        if (root.miniMode)
                            return root.activeColor
                        const ratio = index / Math.max(1, root.barCount - 1)
                        return Qt.tint(root.activeColor, Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, ratio * 0.7))
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 50
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }
        }
    }
}
