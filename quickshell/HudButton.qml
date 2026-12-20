import QtQuick

Item {
    id: root

    property string glyph: ""
    property color accentColor: "#A9BC91"
    property color glyphColor: "#E9E6DD"
    property bool accent: false
    property bool controlEnabled: true
    signal triggered()

    implicitWidth: 34
    implicitHeight: 34
    opacity: controlEnabled ? 1 : 0.34

    Rectangle {
        anchors.centerIn: parent
        width: root.accent ? 34 : 28
        height: width
        radius: width / 2
        color: root.accent ? root.accentColor : (mouseArea.containsMouse ? "#26312D" : "transparent")
        border.width: root.accent ? 0 : 1
        border.color: "#31403A"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: root.accent ? "#101513" : root.glyphColor
            font.family: "Noto Sans"
            font.pixelSize: root.accent ? 14 : 13
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.controlEnabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }
}
