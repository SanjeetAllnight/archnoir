import QtQuick

Item {
    id: root

    property real value: 0
    property color activeColor: "#A9BC91"
    property color inactiveColor: "#32403B"

    implicitWidth: 118
    implicitHeight: 5

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.inactiveColor
    }

    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, root.value))
        height: parent.height
        radius: height / 2
        color: root.activeColor

        Behavior on width {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }
}
