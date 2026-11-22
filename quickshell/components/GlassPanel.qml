import QtQuick

Rectangle {
    id: panel

    property color panelColor: "#D9111514"
    property color panelBorder: "#4DC9C4B7"

    radius: 15
    color: panelColor
    border.width: 1
    border.color: panelBorder
    antialiasing: true
}
